# Contributing

## Ground rules

- **No secrets.** Keys, tokens and passwords never enter the repository, not even encrypted. Keep them in a password manager or `~/.ssh`.
- **No personal content.** Only configuration that is useful to anyone applying the setup. Personal files (images, documents, account details) stay out.
- **Personal settings belong in local files**, never in the managed ones: `~/.gitconfig`, `~/.config/fish/local.fish`, `~/.config/ghostty/config.local.ghostty`. A new tool that needs one gets an optional include and an entry in `home/.chezmoiignore`.
- **English** for everything in the repository: documentation, code comments, script names and messages, commit messages.

## Guards

Enable the pre-commit hook once per clone:

```fish
git config core.hooksPath .githooks
```

It blocks a commit when the staged changes contain:
- a secret (gitleaks default rules), a private IPv4 address (RFC 1918) or a MAC address (`.gitleaks.toml`);
- an author or committer e-mail that matches `~/.config/ghostshell/forbidden-patterns` (use your GitHub noreply address, `<id>+<login>@users.noreply.github.com`);
- any fixed string listed in `~/.config/ghostshell/forbidden-patterns` (optional, never committed: put your e-mail, account names and home paths there, one per line);
- a shell script that fails shellcheck.

Install `gitleaks` and `shellcheck` for the full check; missing tools are skipped with a warning. CI (`.github/workflows/checks.yml`) runs gitleaks and shellcheck on every push and pull request, plus the container tests: `tests/system-layer.test.sh` (dry-run, apply, backups, migrations, idempotence, verify, revert, with stubbed system tools) and `tests/home-layer.test.sh` (`chezmoi init --apply` and `chezmoi verify` on a fresh user), in an `archlinux:base` image pinned by digest. The tests refuse to run outside a container or CI. `python3 -I tests/check-links.py .` checks every relative link and section anchor (also in CI). Use documentation ranges (`192.0.2.0/24`, `2001:db8::/32`, `example.com`) in examples.

## Changing the setup

1. Edit the file in `home/` (chezmoi source), or run `chezmoi add` for a new one.
2. Preview with `chezmoi diff`, then `chezmoi apply`.
3. Update [`docs/inventory.md`](docs/inventory.md) **in the same commit**: the inventory is the specification `bootstrap.sh` will reproduce.
4. Shell scripts must pass `bash -n` and shellcheck; prefer idempotent steps.
5. System files: edit them under `system/files/` (paths mirror `/`; use `@HOME@` for the user's home), run `./bootstrap.sh --dry-run`, then `./bootstrap.sh` and `./verify.sh`. When a file is renamed or dropped, add its old path to `system/migrations.list`. Personal values go in `~/.config/ghostshell/bootstrap.conf`, never in `system/settings.conf`.
6. Packages: add the name to the profile it belongs to, `system/packages/<profile>.list` (official repositories) or `<profile>.aur.list` (AUR, after reading its PKGBUILD), and to the inventory with its version. A new profile is just a new list file; `base` holds only what the configuration itself needs.

## Commits

- Signed (SSH signing).
- Subject in the imperative, prefixed by area when useful: `docs:`, `shell:`, `editor:`, `maintenance:`.

## Documentation

The format and writing rules are described in [`docs/README.md`](docs/README.md#documentation-standard).
