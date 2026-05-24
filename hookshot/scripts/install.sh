#!/usr/bin/env bash
# Installer for matrix-hookshot on a native systemd host (Ubuntu/Debian).
# Idempotent — safe to re-run.
#
# Usage:  sudo bash install.sh
#
# Prereqs assumed:
#   - Synapse already running on this host
#   - nginx already terminating TLS for chat.nextlayer.work
#   - DNS for chat.nextlayer.work resolves to this host

set -euo pipefail

HOOKSHOT_VERSION="${HOOKSHOT_VERSION:-7.0.2}"   # pin a known-good release
HOOKSHOT_USER="hookshot"
HOOKSHOT_HOME="/opt/matrix-hookshot"
HOOKSHOT_ETC="/etc/matrix-hookshot"
HOOKSHOT_LOG="/var/log/matrix-hookshot"
NODE_MAJOR=22

echo "[1/6] Installing system packages..."
apt-get update
apt-get install -y curl ca-certificates gnupg build-essential python3 git

echo "[2/6] Installing Node.js ${NODE_MAJOR}..."
if ! command -v node >/dev/null 2>&1 || [ "$(node -v | cut -d. -f1 | tr -d v)" -lt "${NODE_MAJOR}" ]; then
    curl -fsSL https://deb.nodesource.com/setup_${NODE_MAJOR}.x | bash -
    apt-get install -y nodejs
fi
node --version

echo "[3/6] Creating hookshot user and directories..."
id -u "${HOOKSHOT_USER}" >/dev/null 2>&1 || useradd --system --home "${HOOKSHOT_HOME}" --shell /usr/sbin/nologin "${HOOKSHOT_USER}"
mkdir -p "${HOOKSHOT_HOME}" "${HOOKSHOT_ETC}" "${HOOKSHOT_LOG}"
chown -R "${HOOKSHOT_USER}:${HOOKSHOT_USER}" "${HOOKSHOT_HOME}" "${HOOKSHOT_ETC}" "${HOOKSHOT_LOG}"
chmod 750 "${HOOKSHOT_ETC}"

echo "[4/6] Fetching matrix-hookshot v${HOOKSHOT_VERSION}..."
cd "${HOOKSHOT_HOME}"
if [ ! -d ".git" ]; then
    sudo -u "${HOOKSHOT_USER}" git clone --depth 1 --branch "${HOOKSHOT_VERSION}" \
        https://github.com/matrix-org/matrix-hookshot.git .
else
    sudo -u "${HOOKSHOT_USER}" git fetch --depth 1 origin "${HOOKSHOT_VERSION}"
    sudo -u "${HOOKSHOT_USER}" git checkout "${HOOKSHOT_VERSION}"
fi

echo "[5/6] Building Hookshot (npm ci + build)..."
sudo -u "${HOOKSHOT_USER}" npm ci
sudo -u "${HOOKSHOT_USER}" npm run build

echo "[6/6] Installing systemd unit..."
install -m 644 "$(dirname "$0")/../systemd/matrix-hookshot.service" /etc/systemd/system/matrix-hookshot.service
systemctl daemon-reload

cat <<EOF

================================================================
Hookshot binaries are installed.

NEXT STEPS (manual, in order):
  1. Place real secrets in ${HOOKSHOT_ETC}/.env (see .env.example at repo root)
  2. Place GitHub App private key at ${HOOKSHOT_ETC}/github-private-key.pem (chmod 600)
  3. Run:  sudo bash scripts/generate-secrets.sh
  4. Run:  sudo bash scripts/deploy.sh         (renders config + registration)
  5. Copy ${HOOKSHOT_ETC}/registration.yml to Synapse and reference in homeserver.yaml
  6. Restart Synapse:  sudo systemctl restart matrix-synapse
  7. Include hookshot/nginx/hookshot.conf in the chat.nextlayer.work vhost, reload nginx
  8. Start Hookshot:  sudo systemctl enable --now matrix-hookshot
  9. Verify:  sudo journalctl -u matrix-hookshot -f
================================================================
EOF
