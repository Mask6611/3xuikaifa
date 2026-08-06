---
name: 3xui-oneclick-deployer
description: Deploy and verify a complete ready-to-use 3x-ui node system on a fresh Linux server, including 3x-ui, VLESS Reality, Shadowsocks, native subscriptions, subconverter, a Stash/Clash/Quantumult X/Shadowrocket subscription center, protected admission controls, monthly traffic statistics, and the custom 3x-ui menu entry. Use when Codex must install, migrate, repair, or reproduce this packaged 3x-ui system without manual panel configuration.
---

# 3x-ui One-click Deployer

Deploy the packaged system with `scripts/deploy.sh`. It uses the immutable `upstream/3x-ui-v3.6.0` source snapshot bundled in this repository instead of upstream `master`. The subscription center, client links, sidebar entry, gate controls, and traffic statistics are packaged features/assets; the script must enable, initialize, and wire those existing features, not build a separate replacement subscription system. Do not manually recreate panel settings unless the script reports a failed validation.

## Workflow

1. Confirm the target is a dedicated Linux server and obtain root shell access.
2. Copy this skill folder or clone its repository on the target.
3. Run:

```bash
sudo bash scripts/deploy.sh
```

4. To choose credentials or ports, set variables before the command. Never expose generated secrets in public logs.

```bash
sudo PANEL_USER=admin PANEL_PASSWORD='strong-password' \
  PUBLIC_PORT=2053 VLESS_PORT=8443 SS_PORT=8388 \
  bash scripts/deploy.sh
```

5. Read `/root/3xui-deployment.txt` for the generated panel URL, subscription-center URL, credentials, UUID, subscription ID, and Shadowsocks password.
6. Run `scripts/verify.sh` and fix every failed check before declaring completion.
7. Open the subscription center and verify its four client cards and four copy buttons.

## Guarantees

- Generate a new UUID, subscription ID, web paths, Reality key pair, short ID, and Shadowsocks password for every fresh deployment.
- Install only the bundled 3x-ui v3.6.0 snapshot at upstream commit `c377dca27c23549cdf84e0ffd2d287a16bee577c`.
- Bind subconverter to localhost only.
- Keep the public panel and subscription center on one Nginx port.
- Enable and initialize the packaged subscription-center feature and add its entry to the 3x-ui sidebar.
- Preserve existing installations by creating timestamped backups before changes.
- Never copy secrets from another server or commit `/root/3xui-deployment.txt`.

## Supported Systems

Use a clean root-capable x86_64 or arm64 server running AlmaLinux/Rocky/RHEL 9, Debian 11/12, or Ubuntu 20.04/22.04/24.04. Require systemd, Docker, Nginx, SQLite, curl, openssl, and Python 3. The deployer installs missing packages.

## Repair Mode

Re-run `scripts/deploy.sh`. It backs up the current database and Nginx files, preserves generated configuration from `/etc/x-ui/custom/deployment.env`, and repairs services and web assets idempotently.

Read `references/architecture.md` only when diagnosing or modifying the packaged topology.
