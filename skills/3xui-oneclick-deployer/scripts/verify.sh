#!/usr/bin/env bash
set -euo pipefail

ENV_FILE=${ENV_FILE:-/etc/x-ui/custom/deployment.env}
[[ -r "$ENV_FILE" ]] || { echo "FAIL: missing $ENV_FILE"; exit 1; }
# shellcheck disable=SC1090
source "$ENV_FILE"

failed=0
check_service() {
  if systemctl is-active --quiet "$1"; then
    echo "PASS service $1"
  else
    echo "FAIL service $1"
    failed=1
  fi
}
check_http() {
  local name=$1 url=$2 expected=${3:-200} code
  code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "$url" || true)
  if [[ "$code" == "$expected" ]]; then
    echo "PASS $name ($code)"
  else
    echo "FAIL $name (got $code, expected $expected)"
    failed=1
  fi
}

check_service x-ui
check_service nginx
check_service subcenter-gate
check_service monthly-traffic
docker inspect -f '{{.State.Running}}' subconverter 2>/dev/null | grep -qx true \
  && echo "PASS container subconverter" || { echo "FAIL container subconverter"; failed=1; }

BASE="http://127.0.0.1:${PUBLIC_PORT}"
check_http panel "$BASE/${PANEL_PATH}/"
check_http subscription-center "$BASE/s/${SUBCENTER_PATH}/"
check_http stash "$BASE/s/${SUBCENTER_PATH}/stash"
check_http clash "$BASE/s/${SUBCENTER_PATH}/clash"
check_http quanx "$BASE/s/${SUBCENTER_PATH}/quanx"
check_http shadowrocket "$BASE/s/${SUBCENTER_PATH}/shadowrocket"
check_http monthly-traffic "$BASE/s/${SUBCENTER_PATH}/traffic/status"

ss -lnt | grep -q ":${VLESS_PORT} " || { echo "FAIL VLESS port"; failed=1; }
ss -lnt | grep -q ":${SS_PORT} " || { echo "FAIL Shadowsocks TCP port"; failed=1; }
ss -lnu | grep -q ":${SS_PORT} " || { echo "FAIL Shadowsocks UDP port"; failed=1; }

(( failed == 0 )) || exit 1
echo "All deployment checks passed."
