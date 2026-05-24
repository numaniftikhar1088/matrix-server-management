# Deployment Runbook

End-to-end steps to deploy Hookshot on `chat.nextlayer.work`. Everything is
driven from this repo — no manual edits on the host outside `/etc/matrix-hookshot/.env`.

## Prerequisites

- [ ] GitHub App installed on `Next-Layer-Technology` org (see [github-app-install.md](github-app-install.md))
- [ ] GitHub App **Installation ID** captured (numeric, from the install URL)
- [ ] GitHub App private key `.pem` file downloaded
- [ ] SSH access to the Synapse host
- [ ] Sudo on the host

## 1. Clone the repo on the host

```bash
sudo mkdir -p /opt/iac
sudo chown $USER:$USER /opt/iac
cd /opt/iac
git clone git@github.com:Next-Layer-Technology/matrix-server-management.git
cd matrix-server-management
```

## 2. Run the installer

```bash
sudo bash hookshot/scripts/install.sh
```

Installs Node 22, creates the `hookshot` system user, fetches and builds
matrix-hookshot v7.0.2 into `/opt/matrix-hookshot`, installs the systemd unit.

## 3. Place the GitHub App private key

```bash
sudo install -m 600 -o hookshot -g hookshot \
    /path/to/downloaded-app-key.pem \
    /etc/matrix-hookshot/github-private-key.pem
```

## 4. Create the `.env` file

```bash
sudo cp /opt/iac/matrix-server-management/.env.example /etc/matrix-hookshot/.env
sudo chown hookshot:hookshot /etc/matrix-hookshot/.env
sudo chmod 600 /etc/matrix-hookshot/.env
sudo nano /etc/matrix-hookshot/.env
```

Fill in: `GITHUB_APP_ID`, `GITHUB_INSTALLATION_ID`, `GITHUB_CLIENT_ID`,
`GITHUB_CLIENT_SECRET`, `GITHUB_WEBHOOK_SECRET`.

## 5. Generate secrets

```bash
sudo bash hookshot/scripts/generate-secrets.sh
```

Produces `/etc/matrix-hookshot/passkey.pem` and `/etc/matrix-hookshot/tokens.env`.

## 6. Render config and registration

```bash
sudo bash hookshot/scripts/deploy.sh
```

Produces `/etc/matrix-hookshot/config.yml` and `/etc/matrix-hookshot/registration.yml`.

## 7. Wire registration into Synapse

```bash
sudo cp /etc/matrix-hookshot/registration.yml /etc/matrix-synapse/hookshot-registration.yml
sudo chown matrix-synapse:matrix-synapse /etc/matrix-synapse/hookshot-registration.yml
sudo chmod 640 /etc/matrix-synapse/hookshot-registration.yml
```

Edit `/etc/matrix-synapse/homeserver.yaml` and add:

```yaml
app_service_config_files:
  - /etc/matrix-synapse/hookshot-registration.yml
```

Then restart Synapse:

```bash
sudo systemctl restart matrix-synapse
sudo systemctl status matrix-synapse
```

## 8. Wire nginx

```bash
sudo cp /opt/iac/matrix-server-management/hookshot/nginx/hookshot.conf \
    /etc/nginx/snippets/hookshot.conf
```

Edit the existing `chat.nextlayer.work` server block in nginx and add:

```nginx
include /etc/nginx/snippets/hookshot.conf;
```

Test and reload:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

## 9. Start Hookshot

```bash
sudo systemctl enable --now matrix-hookshot
sudo journalctl -u matrix-hookshot -f
```

Look for `Bridge started` and no error stacks.

## 10. Smoke test from Matrix

In Element, in a test room:

1. Invite `@hookshot:chat.nextlayer.work`
2. Make sure your account has admin rights in the room
3. Run: `!hookshot github project <org>/<repo>/<project-number>`
4. In GitHub, move a card on that Project → should appear in the Matrix room within seconds

## 11. Verify webhook reachability

From any external host:

```bash
curl -i https://chat.nextlayer.work/webhooks/github
```

Should return `404` from Hookshot (not 502 from nginx). 404 here means routing works.

## Rollback

```bash
sudo systemctl disable --now matrix-hookshot
# Remove app_service_config_files line from homeserver.yaml
sudo systemctl restart matrix-synapse
# Remove `include` line from nginx vhost
sudo systemctl reload nginx
```

The `hookshot` user, `/opt/matrix-hookshot`, and `/etc/matrix-hookshot` can be
left in place for re-enable, or purged if uninstalling permanently.
