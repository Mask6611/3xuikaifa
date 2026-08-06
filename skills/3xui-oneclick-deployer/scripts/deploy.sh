#!/usr/bin/env bash
set -euo pipefail
umask 077

PUBLIC_PORT=${PUBLIC_PORT:-2053}
PANEL_PORT=${PANEL_PORT:-2054}
SUB_PORT=${SUB_PORT:-2096}
VLESS_PORT=${VLESS_PORT:-8443}
SS_PORT=${SS_PORT:-8388}
PANEL_USER=${PANEL_USER:-admin}
PANEL_PASSWORD=${PANEL_PASSWORD:-$(openssl rand -base64 18 | tr -d '/+=' | head -c 18)}
ADMIN_PASSWORD=${ADMIN_PASSWORD:-123321}
ENV_FILE=/etc/x-ui/custom/deployment.env
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/../../.." && pwd)
FIXED_UPSTREAM="$REPO_ROOT/upstream/3x-ui-v3.6.0"

[[ $EUID -eq 0 ]] || { echo "Run as root."; exit 1; }

rand_hex() { openssl rand -hex "$1"; }
rand_alnum() { openssl rand -base64 32 | tr -dc 'A-Za-z0-9' | head -c "$1"; }
install_packages() {
  if command -v dnf >/dev/null; then
    dnf install -y curl nginx sqlite openssl python3 docker git tar unzip iproute
    systemctl enable --now docker nginx
  elif command -v apt-get >/dev/null; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y curl nginx sqlite3 openssl python3 docker.io git tar unzip iproute2
    systemctl enable --now docker nginx
  else
    echo "Unsupported package manager"; exit 1
  fi
}

install_packages
mkdir -p /etc/x-ui/custom /www/wwwroot/subcenter
if [[ -f "$ENV_FILE" ]]; then
  # Preserve all generated values during repair runs.
  # shellcheck disable=SC1090
  source "$ENV_FILE"
else
  PANEL_PATH=$(rand_alnum 18)
  SUBCENTER_PATH=$(rand_alnum 10)
  SUB_ID=$(rand_alnum 16 | tr '[:upper:]' '[:lower:]')
  CLIENT_EMAIL=$(rand_alnum 10 | tr '[:upper:]' '[:lower:]')
  CLIENT_UUID=$(cat /proc/sys/kernel/random/uuid)
  SS_PASSWORD=$(rand_alnum 24)
  SHORT_ID=$(rand_hex 8)
fi

if ! command -v x-ui >/dev/null && [[ ! -x /usr/local/x-ui/x-ui ]]; then
  [[ -f "$FIXED_UPSTREAM/install.sh" ]] || { echo "Fixed 3x-ui v3.6.0 source snapshot is missing."; exit 1; }
  XUI_NONINTERACTIVE=1 XUI_USERNAME="$PANEL_USER" XUI_PASSWORD="$PANEL_PASSWORD" \
    XUI_PANEL_PORT="$PANEL_PORT" XUI_WEB_BASE_PATH="$PANEL_PATH" XUI_SSL_MODE=none \
    bash "$FIXED_UPSTREAM/install.sh" v3.6.0
fi
XUI_BIN=$(command -v x-ui || echo /usr/local/x-ui/x-ui)
XRAY_BIN=$(find /usr/local/x-ui -type f -name xray -perm -111 | head -1)
[[ -x "$XRAY_BIN" ]] || { echo "xray binary not found"; exit 1; }

KEYS=$($XRAY_BIN x25519)
REALITY_PRIVATE=$(awk -F': ' '/Private key/{print $2}' <<<"$KEYS")
REALITY_PUBLIC=$(awk -F': ' '/Public key/{print $2}' <<<"$KEYS")

$XUI_BIN setting -port "$PANEL_PORT" -username "$PANEL_USER" -password "$PANEL_PASSWORD" -webBasePath "$PANEL_PATH" -listenIP 127.0.0.1
systemctl restart x-ui
sleep 3

DB=/etc/x-ui/x-ui.db
cp -a "$DB" "$DB.before-packaged-$(date +%s)"
sqlite3 "$DB" <<SQL
INSERT INTO settings(key,value) VALUES('subEnable','true') ON CONFLICT(key) DO UPDATE SET value='true';
INSERT INTO settings(key,value) VALUES('subPort','$SUB_PORT') ON CONFLICT(key) DO UPDATE SET value='$SUB_PORT';
INSERT INTO settings(key,value) VALUES('subPath','/sub/') ON CONFLICT(key) DO UPDATE SET value='/sub/';
INSERT INTO settings(key,value) VALUES('subTitle','3X Subscription') ON CONFLICT(key) DO UPDATE SET value='3X Subscription';
SQL

COOKIE=$(mktemp)
CSRF=$(curl -fsS -c "$COOKIE" "http://127.0.0.1:${PANEL_PORT}/${PANEL_PATH}/csrf-token" | python3 -c 'import json,sys;print(json.load(sys.stdin)["obj"])')
curl -fsS -b "$COOKIE" -c "$COOKIE" -H "X-CSRF-Token: $CSRF" -H 'Content-Type: application/x-www-form-urlencoded' \
  --data-urlencode "username=$PANEL_USER" --data-urlencode "password=$PANEL_PASSWORD" \
  "http://127.0.0.1:${PANEL_PORT}/${PANEL_PATH}/login" >/dev/null
CSRF=$(curl -fsS -b "$COOKIE" -c "$COOKIE" "http://127.0.0.1:${PANEL_PORT}/${PANEL_PATH}/csrf-token" | python3 -c 'import json,sys;print(json.load(sys.stdin)["obj"])')

add_inbound() {
  curl -fsS -b "$COOKIE" -H "X-CSRF-Token: $CSRF" -H 'Content-Type: application/json' -d "$1" \
    "http://127.0.0.1:${PANEL_PORT}/${PANEL_PATH}/panel/api/inbounds/add" >/dev/null
}
if ! sqlite3 "$DB" 'select port from inbounds;' | grep -qx "$VLESS_PORT"; then
  add_inbound "$(python3 - "$VLESS_PORT" "$CLIENT_UUID" "$CLIENT_EMAIL" "$SUB_ID" "$REALITY_PRIVATE" "$SHORT_ID" <<'PY'
import json,sys
p,uuid,email,subid,priv,short=sys.argv[1:]
settings={"clients":[{"id":uuid,"flow":"xtls-rprx-vision","email":email,"limitIp":0,"totalGB":0,"expiryTime":0,"enable":True,"tgId":"","subId":subid,"reset":0}],"decryption":"none","fallbacks":[]}
stream={"network":"tcp","security":"reality","externalProxy":[],"realitySettings":{"show":False,"xver":0,"dest":"www.cloudflare.com:443","serverNames":["www.cloudflare.com"],"privateKey":priv,"minClient":"","maxClient":"","maxTimediff":0,"shortIds":[short],"settings":{"publicKey":"","fingerprint":"chrome","serverName":"","spiderX":"/"}},"tcpSettings":{"acceptProxyProtocol":False,"header":{"type":"none"}}}
print(json.dumps({"up":0,"down":0,"total":0,"remark":"VLESS Reality","enable":True,"expiryTime":0,"listen":"","port":int(p),"protocol":"vless","settings":json.dumps(settings,separators=(',',':')),"streamSettings":json.dumps(stream,separators=(',',':')),"sniffing":json.dumps({"enabled":True,"destOverride":["http","tls","quic","fakedns"],"metadataOnly":False,"routeOnly":False},separators=(',',':'))}))
PY
)"
fi
if ! sqlite3 "$DB" 'select port from inbounds;' | grep -qx "$SS_PORT"; then
  add_inbound "$(python3 - "$SS_PORT" "$SS_PASSWORD" <<'PY'
import json,sys
p,pwd=sys.argv[1:]
settings={"method":"aes-256-gcm","password":pwd,"network":"tcp,udp","clients":[]}
print(json.dumps({"up":0,"down":0,"total":0,"remark":"Universal Shadowsocks","enable":True,"expiryTime":0,"listen":"","port":int(p),"protocol":"shadowsocks","settings":json.dumps(settings,separators=(',',':')),"streamSettings":json.dumps({"network":"tcp","security":"none","tcpSettings":{"acceptProxyProtocol":False,"header":{"type":"none"}}},separators=(',',':')),"sniffing":json.dumps({"enabled":True,"destOverride":["http","tls","quic","fakedns"],"metadataOnly":False,"routeOnly":False},separators=(',',':'))}))
PY
)"
fi
rm -f "$COOKIE"
systemctl restart x-ui

docker rm -f subconverter >/dev/null 2>&1 || true
docker run -d --name subconverter --restart always -p 127.0.0.1:25500:25500 \
  tindy2013/subconverter@sha256:9fd004f00e90a7f67631f4d9a3f435c95b0fe58e7afdce8b8c6ca28c92826632 >/dev/null

python3 "$SCRIPT_DIR/render_assets.py" \
  --output /www/wwwroot/subcenter --host "$(curl -4fsS https://api.ipify.org || hostname -I | awk '{print $1}')" \
  --public-port "$PUBLIC_PORT" --sub-port "$SUB_PORT" --sub-id "$SUB_ID" \
  --subcenter-path "$SUBCENTER_PATH" --panel-path "$PANEL_PATH" --admin-password "$ADMIN_PASSWORD"

install -m 755 "$SCRIPT_DIR/services/subcenter_gate.py" /etc/x-ui/custom/subcenter-gate.py
install -m 755 "$SCRIPT_DIR/services/monthly_traffic.py" /etc/x-ui/custom/monthly-traffic.py
printf '%s' "$(printf %s "$ADMIN_PASSWORD" | sha256sum | awk '{print $1}')" > /etc/x-ui/custom/subcenter-password.sha256
install -m 644 "$SCRIPT_DIR/services/subcenter-gate.service" /etc/systemd/system/subcenter-gate.service
install -m 644 "$SCRIPT_DIR/services/monthly-traffic.service" /etc/systemd/system/monthly-traffic.service
systemctl daemon-reload
systemctl enable --now subcenter-gate monthly-traffic

python3 "$SCRIPT_DIR/render_nginx.py" --output /etc/nginx/conf.d/3xui-packaged.conf \
  --public-port "$PUBLIC_PORT" --panel-port "$PANEL_PORT" --sub-port "$SUB_PORT" \
  --sub-id "$SUB_ID" --subcenter-path "$SUBCENTER_PATH" --panel-path "$PANEL_PATH"
nginx -t
systemctl reload nginx

cat > "$ENV_FILE" <<EOF
PUBLIC_PORT=$PUBLIC_PORT
PANEL_PORT=$PANEL_PORT
SUB_PORT=$SUB_PORT
VLESS_PORT=$VLESS_PORT
SS_PORT=$SS_PORT
PANEL_USER='$PANEL_USER'
PANEL_PASSWORD='$PANEL_PASSWORD'
PANEL_PATH='$PANEL_PATH'
SUBCENTER_PATH='$SUBCENTER_PATH'
SUB_ID='$SUB_ID'
CLIENT_EMAIL='$CLIENT_EMAIL'
CLIENT_UUID='$CLIENT_UUID'
SS_PASSWORD='$SS_PASSWORD'
SHORT_ID='$SHORT_ID'
REALITY_PUBLIC='$REALITY_PUBLIC'
EOF

SERVER_IP=$(curl -4fsS https://api.ipify.org || hostname -I | awk '{print $1}')
cat > /root/3xui-deployment.txt <<EOF
3x-ui panel: http://${SERVER_IP}:${PUBLIC_PORT}/${PANEL_PATH}/
Panel login: ${PANEL_USER} / ${PANEL_PASSWORD}
Subscription center: http://${SERVER_IP}:${PUBLIC_PORT}/s/${SUBCENTER_PATH}/
Subscription management password: ${ADMIN_PASSWORD}
VLESS UUID: ${CLIENT_UUID}
VLESS Reality public key: ${REALITY_PUBLIC}
VLESS port: ${VLESS_PORT}
Shadowsocks password: ${SS_PASSWORD}
Shadowsocks port: ${SS_PORT}
Native subscription ID: ${SUB_ID}
EOF
chmod 600 /root/3xui-deployment.txt

bash "$SCRIPT_DIR/verify.sh"
cat /root/3xui-deployment.txt
