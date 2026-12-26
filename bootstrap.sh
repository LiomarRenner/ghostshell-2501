#!/usr/bin/env bash
# bootstrap.sh: apply the system layer of the setup (packages, files in /etc, firewall, services).
#
#   ./bootstrap.sh            apply (idempotent: only what differs is changed)
#   ./bootstrap.sh --dry-run  show what would change, change nothing
#   ./bootstrap.sh --verify   check the machine against the setup (also: ./verify.sh)
#   ./bootstrap.sh --revert   remove the files this setup installed (restores backups)
#
# Runs as your user; the root part (system/apply.sh) runs once through pkexec.
# Personal values (e.g. LAN_SUBNET) go in ~/.config/ghostshell/bootstrap.conf.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
usage() { sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

mode=apply
case "${1:-}" in
  "" | --apply) ;;
  --dry-run) mode=dry-run ;;
  --verify) mode=verify ;;
  --revert) mode=revert ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
(( EUID != 0 )) || { echo "bootstrap.sh: run as your user; it asks for root through pkexec" >&2; exit 1; }
command -v pkexec >/dev/null || { echo "bootstrap.sh: pkexec (polkit) is required" >&2; exit 1; }

# Render the system files: @HOME@ becomes the invoking user's home directory.
stage=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/ghostshell-stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cp -a "$here/system/files/." "$stage/"
grep -rlF '@HOME@' "$stage" | while IFS= read -r f; do sed -i "s|@HOME@|$HOME|g" "$f"; done

local_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/ghostshell/bootstrap.conf"
# shellcheck source=system/lib.sh
source "$here/system/lib.sh"
PROFILES=""
load_conf "$here/system/settings.conf"
load_conf "$local_cfg"
pkexec "$here/system/apply.sh" "$mode" "$stage" "$here/system" "$local_cfg"

# AUR packages are built as your user: paru shows each PKGBUILD for review before building.
if [[ "$mode" == apply ]]; then
  active_profiles "$here/system/packages" >/dev/null || exit 2
  mapfile -t aur_lists < <(profile_lists "$here/system/packages" aur)
  mapfile -t aur < <(missing_packages "${aur_lists[@]}")
  if (( ${#aur[@]} )); then
    command -v paru >/dev/null || { echo "bootstrap.sh: AUR packages missing (${aur[*]}) and paru is not installed" >&2; exit 1; }
    echo "AUR packages to build (review each PKGBUILD when paru shows it): ${aur[*]}"
    paru -S --needed --sudo pkexec "${aur[@]}"
  fi
fi
