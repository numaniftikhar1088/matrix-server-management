# feat(hookshot): initial IaC scaffold for Matrix ↔ GitHub Projects bridge

Implements Milestone 1: bridge GitHub notifications into the Synapse homeserver
at `chat.nextlayer.work` via [matrix-hookshot](https://github.com/matrix-org/matrix-hookshot).

## Scope

- **Direction:** Inbound only (GitHub → Matrix)
- **Homeserver:** Synapse (native systemd)
- **Reverse proxy:** Nginx
- **GitHub:** github.com — `Next-Layer-Technology` org
- **Webhook:** `https://chat.nextlayer.work/webhooks/github`

Two-way is pre-wired in config (OAuth callback routed, GitHub App OAuth fields
present) so it can be enabled later by bumping App permissions and running
`!hookshot github login` — no redeploy.

## What's in this PR

```
hookshot/
├── README.md                       overview + repo layout
├── config/
│   ├── config.yml.example          Hookshot config (templated, no secrets)
│   └── registration.yml.example    Synapse appservice registration template
├── systemd/
│   └── matrix-hookshot.service     native systemd unit, hardened
├── nginx/
│   └── hookshot.conf               location blocks for /webhooks/github + /oauth
├── scripts/
│   ├── install.sh                  installs Node 22 + hookshot v7.0.2 + user
│   ├── generate-secrets.sh         generates passkey.pem + AS/HS tokens
│   └── deploy.sh                   renders config from templates, restarts service
└── docs/
    ├── deployment.md               end-to-end runbook
    └── github-app-install.md       steps for Chris (org owner) to install the App
.env.example                        documents required secrets
.gitignore                          keeps secrets/renders out of git
```

## Secrets handling

No secrets in this repo. Secrets live in `/etc/matrix-hookshot/.env` and
`/etc/matrix-hookshot/tokens.env` on the host (chmod 600, owned by `hookshot`
user). `deploy.sh` reads them at render time and substitutes into the rendered
`config.yml` / `registration.yml`.

`.gitignore` blocks `.env`, `*.pem`, `tokens.env`, and the rendered configs.

## Blockers / pending from others

- [ ] **Chris** to install the GitHub App on `Next-Layer-Technology` org and
      return the **Installation ID** (see `hookshot/docs/github-app-install.md`).
- [ ] Confirm Synapse config directory path on this host (assumed
      `/etc/matrix-synapse/`). Will adjust `docs/deployment.md` if different.

## How to review

Start with `hookshot/README.md`, then `hookshot/docs/deployment.md` to see the
full deploy flow, then individual scripts/configs. The scripts are short and
heavily commented.

## Deployment plan after merge

1. SSH to host, `git clone` this repo to `/opt/iac/matrix-server-management`
2. Run `hookshot/scripts/install.sh`
3. Fill `/etc/matrix-hookshot/.env` from `.env.example`
4. Drop GitHub App private key at `/etc/matrix-hookshot/github-private-key.pem`
5. Run `hookshot/scripts/generate-secrets.sh`
6. Run `hookshot/scripts/deploy.sh`
7. Wire registration into `homeserver.yaml`, restart Synapse
8. Include `hookshot/nginx/hookshot.conf` in the `chat.nextlayer.work` vhost, reload nginx
9. `systemctl enable --now matrix-hookshot`
10. Smoke test from a Matrix room

## Status

**Draft** — opening for early structural review while waiting on:
- GitHub App installation by Chris
- Confirmation of Synapse config path on the host

Once those are unblocked, I'll validate end-to-end on the host and mark
ready-for-review.

cc @jahangir
