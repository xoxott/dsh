#!/usr/bin/env bash
# Activate a source tree uploaded to /home/admin/src/deepseek-harness on a SWAS image host.
set -euo pipefail

SRC_ROOT="${SRC_ROOT:-/home/admin/src/deepseek-harness}"
NODE_PREFIX="${NODE_PREFIX:-/usr/local/node-source}"
NODE_VERSION="${NODE_VERSION:-24.22.3}"
UNIT_SRC="${SRC_ROOT}/deploy/swas/dsh-web-src.service"
UNIT_DST=/etc/systemd/system/dsh-web-src.service

if [[ ! -d "$SRC_ROOT" ]]; then
  echo "missing source tree: $SRC_ROOT" >&2
  exit 1
fi

if [[ ! -x "$NODE_PREFIX/bin/node" ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" -o "$tmp/node.tar.xz"
  mkdir -p "$NODE_PREFIX"
  tar -xJf "$tmp/node.tar.xz" -C "$NODE_PREFIX" --strip-components=1
fi

"$NODE_PREFIX/bin/node" -v
install -m 644 "$UNIT_SRC" "$UNIT_DST"
chown -R admin:admin /home/admin/src

# Keep Caddy; swap the backend from the image CLI to the source tree.
systemctl disable --now dsh-web.service || true
systemctl daemon-reload
systemctl enable dsh-web-src.service
# Restart so a new tree and unit file take effect even when the service is already running.
systemctl restart dsh-web-src.service
systemctl restart caddy.service || true

sleep 2
systemctl is-active dsh-web-src caddy
ss -lnt | grep -E ':3080|:80' || true
# Status only — never print get-url here (launch tokens must stay off shared logs).
/opt/swas/swas.sh get-status || true
