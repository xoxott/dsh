# SWAS source deploy (personal fork)

Build the Linux x64 tree on GitHub Actions, then sync it to the Alibaba Cloud SWAS host and run it behind the image Caddy.

## One-time GitHub secrets

Repository → Settings → Secrets and variables → Actions:

| Secret | Example |
|---|---|
| `SWAS_HOST` | your server public IP or hostname |
| `SWAS_USER` | `root` |
| `SWAS_SSH_KEY` | contents of the local private key that can SSH as that user |

Do not commit real hostnames, IPs, tokens, or private keys to the repository. Keep them in GitHub Actions secrets only.

The matching public key must already be in the server `authorized_keys`.

## What the workflow does

1. Checks out this repo on `ubuntu-latest`
2. Installs Node `24.22.3` and pnpm
3. Runs `pnpm install --frozen-lockfile` and `pnpm run build:artifacts`
4. `rsync`s the built tree to `/home/admin/src/deepseek-harness`
5. Runs `deploy/swas/remote-activate.sh` to switch systemd from image `dsh-web` to `dsh-web-src`

Caddy keeps serving `http://<public-ip>/`. Session data stays in `/opt/swas/dsh/data`.

After a deploy, fetch the launch URL only over SSH on your machine (`/opt/swas/swas.sh get-url`). Do not print it from Actions logs.

## Triggers

- Push to `master`
- Manual `workflow_dispatch`

## Rollback to the image CLI

```sh
ssh dsh-cloud 'systemctl disable --now dsh-web-src; systemctl enable --now dsh-web; systemctl restart caddy; /opt/swas/swas.sh get-url'
```
