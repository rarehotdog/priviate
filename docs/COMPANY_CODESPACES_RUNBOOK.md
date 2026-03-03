# Company PC (No Install) Runbook

## Goal
- Develop code from a company laptop without local installs.
- Use GitHub private repository + Codespaces as the default path.

## Daily Flow
1. Open GitHub in browser.
2. Open repository, click `Code` -> `Codespaces` -> `Create codespace on main`.
3. Create a branch:
   - `feat/<topic>`
   - `fix/<topic>`
   - `chore/<topic>`
4. Commit changes in the branch.
5. Push and open a PR.
6. Squash merge after review.

## Sync Back on Personal PC
1. `git fetch --all`
2. `git checkout main`
3. `git pull`

## Fallback Paths
1. If Codespaces is not available: use `github.dev` (`.` key on repo page).
2. If GitHub access is blocked: use `git bundle` transfer.
   - Create bundle: `bash scripts/git/export-bundle.sh`

## Security Rules
1. Never commit `.env` or API keys.
2. Logout from GitHub after each company-laptop session.
3. Keep company and personal repositories separated.

## Pre-push Checks (Local)
1. Run secret scan:
   - `bash scripts/security/scan-secrets.sh`
2. Review pending changes:
   - `git status`
3. Push only intended files.
