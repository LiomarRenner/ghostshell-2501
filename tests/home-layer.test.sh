#!/usr/bin/env bash
# tests/home-layer.test.sh: apply the chezmoi source to a fresh user in a disposable container.
set -euo pipefail
[[ -f /.dockerenv || -n "${CI:-}" ]] || { echo "refusing to run outside a container/CI" >&2; exit 1; }
(( EUID == 0 )) || { echo "must run as root" >&2; exit 1; }

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
id tester >/dev/null 2>&1 || useradd -m tester
src=/home/tester/setup
rm -rf "$src" && cp -a "$repo" "$src" && chown -R tester: "$src"

as_tester() { runuser -u tester -- env HOME=/home/tester "$@"; }
as_tester chezmoi init --source "$src" --apply --no-tty
as_tester chezmoi verify
test "$(as_tester chezmoi managed --include=files | wc -l)" -gt 20
grep -q 'secrets = "error"' /home/tester/.config/chezmoi/chezmoi.toml
test -f /home/tester/.config/git/config
test ! -e /home/tester/.gitconfig
echo "home layer: all checks passed"
