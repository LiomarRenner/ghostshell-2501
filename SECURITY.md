# Security policy

This repository configures a machine: some of it runs as root (`bootstrap.sh` → `system/apply.sh`), writes firewall, application-firewall and AppArmor configuration, and installs packages. A flaw here can weaken the machines that use it, so reports are welcome.

## Supported versions

Only the `main` branch is maintained. There are no releases.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's private reporting instead: the repository's **Security** tab → **Report a vulnerability**. Include what is affected, how to reproduce it, and the impact you expect.

This is a personal project maintained in spare time: expect an answer within about a week, and a fix as soon as practical after the report is confirmed. There is no bounty.

## In scope

- `bootstrap.sh`, `verify.sh`, `system/` (scripts and every file installed into `/etc`)
- The chezmoi source in `home/` (shell, editor and browser configuration, maintenance scripts and timers)
- The pre-commit hook (`.githooks/`) and the CI workflow (`.github/workflows/`)

## Out of scope

Vulnerabilities in the upstream software this setup installs or configures (CachyOS, Arch packages, AUR packages, OpenSnitch, AppArmor, Brave and others): report those to their own projects.
