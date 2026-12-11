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
5. Runs `deploy/swas/remote-activate.sh` to switch systemd from image `dsh-web` to `dsh-web-src`, then restarts `dsh-web-src`

`dsh-web-src` runs the built CLI `apps/cli/lib/bin.js` under plain Node. The unit caps the service at `MemoryHigh=1100M`, `MemoryMax=1400M`, `TasksMax=512`, and a 768 MiB V8 heap so agent work on a 2 GiB host kills the service instead of making the host unreachable; systemd then restarts it.

Caddy keeps serving `http://<public-ip>/`. Session data stays in `/opt/swas/dsh/data`.

After a deploy, fetch the launch URL only over SSH on your machine (`/opt/swas/swas.sh get-url`). Do not print it from Actions logs.

## Triggers

- Push to `master`
- Manual `workflow_dispatch`

## Deploy an earlier version

Run Deploy SWAS manually from the Actions tab and put a commit SHA or tag in the `ref` input. The workflow builds that commit and deploys it the same way as a push. The next push to `master` deploys the branch head again. The deployed commit supplies `deploy/swas/`, so a commit older than the built-CLI unit installs its own unit file, which launches through tsx without memory limits, and a commit without `deploy/swas/` fails activation.
