#!/usr/bin/env bash
# Generates the secrets Hookshot needs:
#   - passkey.pem  (encrypts OAuth tokens at rest)
#   - as_token     (appservice -> Synapse auth)
#   - hs_token     (Synapse -> appservice auth)
#
# Idempotent: refuses to overwrite existing files. Delete them manually first
# if you really want to regenerate (which will invalidate existing bridge state).

set -euo pipefail

HOOKSHOT_ETC="/etc/matrix-hookshot"
PASSKEY="${HOOKSHOT_ETC}/passkey.pem"
TOKENS_ENV="${HOOKSHOT_ETC}/tokens.env"

if [ ! -d "${HOOKSHOT_ETC}" ]; then
    echo "ERROR: ${HOOKSHOT_ETC} does not exist. Run install.sh first." >&2
    exit 1
fi

if [ -f "${PASSKEY}" ]; then
    echo "passkey.pem already exists at ${PASSKEY} — skipping."
else
    echo "Generating RSA passkey (4096-bit)..."
    openssl genpkey -out "${PASSKEY}" -outform PEM -algorithm RSA -pkeyopt rsa_keygen_bits:4096
    chown hookshot:hookshot "${PASSKEY}"
    chmod 600 "${PASSKEY}"
    echo "Wrote ${PASSKEY}"
fi

if [ -f "${TOKENS_ENV}" ]; then
    echo "tokens.env already exists at ${TOKENS_ENV} — skipping."
else
    echo "Generating AS_TOKEN and HS_TOKEN..."
    AS_TOKEN="$(openssl rand -hex 32)"
    HS_TOKEN="$(openssl rand -hex 32)"
    cat > "${TOKENS_ENV}" <<EOF
# Generated $(date -Iseconds) by generate-secrets.sh — do not commit.
AS_TOKEN=${AS_TOKEN}
HS_TOKEN=${HS_TOKEN}
EOF
    chown hookshot:hookshot "${TOKENS_ENV}"
    chmod 600 "${TOKENS_ENV}"
    echo "Wrote ${TOKENS_ENV}"
fi

echo "Done. deploy.sh will read tokens.env when rendering registration.yml."
