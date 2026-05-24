#!/usr/bin/env bash
# Renders config.yml and registration.yml from templates by substituting
# secrets from /etc/matrix-hookshot/.env and tokens.env. Then restarts the service.
#
# Run this:
#   - on first deploy after install.sh + generate-secrets.sh
#   - after pulling new config changes from the repo
#   - after rotating any secret

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
HOOKSHOT_ETC="/etc/matrix-hookshot"
ENV_FILE="${HOOKSHOT_ETC}/.env"
TOKENS_FILE="${HOOKSHOT_ETC}/tokens.env"

if [ ! -f "${ENV_FILE}" ]; then
    echo "ERROR: ${ENV_FILE} not found. Create it from .env.example at repo root." >&2
    exit 1
fi
if [ ! -f "${TOKENS_FILE}" ]; then
    echo "ERROR: ${TOKENS_FILE} not found. Run scripts/generate-secrets.sh first." >&2
    exit 1
fi

# shellcheck disable=SC1090
set -a
source "${ENV_FILE}"
source "${TOKENS_FILE}"
set +a

required_vars=(
    GITHUB_APP_ID
    GITHUB_CLIENT_ID
    GITHUB_CLIENT_SECRET
    GITHUB_WEBHOOK_SECRET
    AS_TOKEN
    HS_TOKEN
)
for v in "${required_vars[@]}"; do
    if [ -z "${!v:-}" ]; then
        echo "ERROR: required variable ${v} is empty." >&2
        exit 1
    fi
done

echo "Rendering config.yml..."
sed \
    -e "s|__GITHUB_APP_ID__|${GITHUB_APP_ID}|g" \
    -e "s|__GITHUB_CLIENT_ID__|${GITHUB_CLIENT_ID}|g" \
    -e "s|__GITHUB_CLIENT_SECRET__|${GITHUB_CLIENT_SECRET}|g" \
    -e "s|__GITHUB_WEBHOOK_SECRET__|${GITHUB_WEBHOOK_SECRET}|g" \
    "${REPO_DIR}/config/config.yml.example" \
    > "${HOOKSHOT_ETC}/config.yml"
chown hookshot:hookshot "${HOOKSHOT_ETC}/config.yml"
chmod 640 "${HOOKSHOT_ETC}/config.yml"

echo "Rendering registration.yml..."
sed \
    -e "s|__AS_TOKEN__|${AS_TOKEN}|g" \
    -e "s|__HS_TOKEN__|${HS_TOKEN}|g" \
    "${REPO_DIR}/config/registration.yml.example" \
    > "${HOOKSHOT_ETC}/registration.yml"
chown hookshot:hookshot "${HOOKSHOT_ETC}/registration.yml"
chmod 640 "${HOOKSHOT_ETC}/registration.yml"

echo "Validating Hookshot config..."
sudo -u hookshot /usr/bin/node /opt/matrix-hookshot/lib/App/BridgeApp.js \
    "${HOOKSHOT_ETC}/config.yml" \
    "${HOOKSHOT_ETC}/registration.yml" \
    --check || {
        echo "ERROR: config validation failed." >&2
        exit 1
    }

if systemctl is-active --quiet matrix-hookshot; then
    echo "Restarting matrix-hookshot..."
    systemctl restart matrix-hookshot
else
    echo "matrix-hookshot not yet enabled. Enable manually with:"
    echo "  sudo systemctl enable --now matrix-hookshot"
fi

echo "Done."
