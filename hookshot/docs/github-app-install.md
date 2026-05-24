# GitHub App Installation — Steps for the Org Owner

The GitHub App for the Hookshot bridge has already been created by Jahangir,
but it needs to be **installed** on the `Next-Layer-Technology` GitHub organization.
Only an organization owner can do this.

This document is written for **Chris (Christopher Jennings)** as the org owner.

## What You're Doing

You're granting our pre-built GitHub App permission to read events from
selected repositories in the `Next-Layer-Technology` org. Those events
(issue updates, PR activity, Project card moves) will then flow into your
Matrix chat rooms.

**Permissions requested are read-only.** No write access.

## Steps

### 1. Open the App's install page

Jahangir will send you a link that looks like:

```
https://github.com/apps/<app-name>/installations/new
```

Click it.

### 2. Choose the organization

You'll see a list of accounts you can install on. Click **`Next-Layer-Technology`**.

### 3. Choose repositories

Two options:

- **All repositories** — every current and future repo is bridgeable.
- **Only select repositories** — pick specific repos.

Recommended for Milestone 1: **Only select repositories**, then pick the
repos whose Projects you want bridged. You can add more later.

### 4. Review permissions

You should see read-only requests for:

- Issues
- Pull requests
- Projects
- Metadata
- Contents

If you see any **write** permissions, **stop and ping Numan** — Milestone 1
is inbound-only.

### 5. Click **Install**

### 6. Capture the Installation ID

After install, GitHub takes you to the installation settings page. The URL
in your browser will look like:

```
https://github.com/organizations/Next-Layer-Technology/settings/installations/12345678
```

The number at the end (`12345678` in the example) is the **Installation ID**.

**Please send this number to Numan on Matrix.** It goes into the
Hookshot config (`GITHUB_INSTALLATION_ID`).

## That's it

Takes about two minutes. If anything looks different from these steps, screenshot
and ping Numan before proceeding.
