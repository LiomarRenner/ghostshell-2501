#!/usr/bin/env bash
# system/apply.sh: root part of bootstrap.sh. Do not run directly.
#   apply.sh <apply|dry-run|verify|revert> <staged files dir> <system dir> <local config>
#
# Idempotent: every step checks the current state first and changes only what differs.
# State: /var/lib/ghostshell/manifest (owned files + sha256), /var/lib/ghostshell/backup/
# (the version of a file that existed before this setup first replaced it).
set -euo pipefail
umask 022

mode=$1 stage=$2 sysdir=$3 local_cfg=$4
STATE=/var/lib/ghostshell
MANIFEST=$STATE/manifest
BACKUP=$STATE/backup

(( EUID == 0 )) || { echo "apply.sh: must run as root (use bootstrap.sh)" >&2; exit 1; }
# shellcheck source=system/lib.sh
source "$sysdir/lib.sh"

# --- configuration: KEY=value lines only, never executed (load_conf in lib.sh) --
OPENSNITCH_DEFAULT_ACTION=allow LAN_SUBNET="" SERVICES_ENABLE="" SERVICES_DISABLE="" PROFILES=""
load_conf "$sysdir/settings.conf"
load_conf "$local_cfg"
[[ "$OPENSNITCH_DEFAULT_ACTION" =~ ^(allow|deny)$ ]] || { echo "OPENSNITCH_DEFAULT_ACTION must be allow or deny" >&2; exit 2; }
pkgdir=$sysdir/packages
official_lists=() aur_lists=() profiles_ok=1
if active_profiles "$pkgdir" >/dev/null; then
  mapfile -t official_lists < <(profile_lists "$pkgdir" official)
  mapfile -t aur_lists < <(profile_lists "$pkgdir" aur)
else
  profiles_ok=0
  # installing needs valid profiles; verify reports the problem; revert does not depend on them
  [[ "$mode" == apply || "$mode" == dry-run ]] && exit 2
fi
[[ -z "$LAN_SUBNET" || "$LAN_SUBNET" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}/[0-9]{1,2}$ ]] || { echo "LAN_SUBNET must look like 192.0.2.0/24" >&2; exit 2; }

# --- helpers ------------------------------------------------------------------
changed=()     # target paths changed (or that would change) in this run
fails=0
say()  { printf '%s\n' "$*"; }
act()  { if [[ "$mode" == dry-run ]]; then say "  would run: $*"; else "$@"; fi; }
pass() { say "  ok    $*"; }
fail() { say "  FAIL  $*"; fails=$((fails + 1)); }
warn() { say "  warn  $*"; }
check() { local ok=$1 bad=$2; shift 2; if "$@"; then pass "$ok"; else fail "$bad"; fi; }
not() { ! "$@"; }
file_mode() { [[ "$1" == /etc/opensnitchd/rules/* ]] && echo 0600 || echo 0644; }
in_manifest() { [[ -f "$MANIFEST" ]] && awk -v p="$1" '$2 == p { f = 1 } END { exit !f }' "$MANIFEST"; }
opensnitch_action() { python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("DefaultAction",""))' /etc/opensnitchd/default-config.json 2>/dev/null || true; }
# AppArmor is already on the generated boot command line (e.g. set in /etc/default/limine)
apparmor_in_boot_cmdline() {
  local conf
  for conf in /boot/limine.conf /efi/limine.conf /boot/efi/limine.conf; do
    [[ -f "$conf" ]] && grep -qE '^[[:space:]]*cmdline:.*lsm=[^ ]*apparmor' "$conf" && return 0
  done
  return 1
}
staged_files() { (cd "$stage" && find . -type f | sed 's|^\.||' | sort); }

# OpenSnitch watches its rules directory and deletes rules whose files it sees removed or
# replaced, so the daemon is stopped while its files change and started again afterwards.
snitch_stopped=0
opensnitch_needs_change() {
  local rel path
  while IFS= read -r rel; do
    [[ "$rel" == /etc/opensnitchd/* ]] || continue
    [[ -f "$rel" ]] && cmp -s "$stage$rel" "$rel" || return 0
  done < <(staged_files)
  while IFS= read -r path; do
    [[ "$path" == /etc/opensnitchd/* && -e "$path" ]] && return 0
  done <"$sysdir/migrations.list"
  [[ -f /etc/opensnitchd/default-config.json && "$(opensnitch_action)" != "$OPENSNITCH_DEFAULT_ACTION" ]]
}
opensnitch_pause() {
  [[ "$mode" == apply ]] && systemctl is-active --quiet opensnitchd.service && opensnitch_needs_change || return 0
  systemctl stop opensnitchd.service
  snitch_stopped=1
  say "OpenSnitch stopped while its files change."
}
opensnitch_resume() {
  (( snitch_stopped )) || return 0
  systemctl start opensnitchd.service
  say "OpenSnitch started again."
}

# --- steps --------------------------------------------------------------------
packages() {
  local missing=()
  say "Packages (profiles: $(active_profiles "$pkgdir" | paste -sd ' ')):"
  mapfile -t missing < <(missing_packages "${official_lists[@]}")
  if (( ${#missing[@]} == 0 )); then
    pass "all $(read_list "${official_lists[@]}" | wc -l) official packages installed"
  elif [[ "$mode" == dry-run ]]; then
    say "  would install (pacman): ${missing[*]}"
  else
    if ! pacman -S --needed --noconfirm "${missing[@]}"; then
      echo "apply.sh: pacman failed; if the package database is old, update the system first (pacman -Syu, or cachy-update) and run again" >&2
      return 1
    fi
    pass "installed ${#missing[@]} official package(s)"
  fi
  if [[ "$mode" == dry-run ]] && (( ${#aur_lists[@]} )); then
    mapfile -t missing < <(missing_packages "${aur_lists[@]}")
    if (( ${#missing[@]} )); then say "  would build from the AUR (paru, as your user): ${missing[*]}"; else pass "all AUR packages installed"; fi
  fi
}

install_files() {
  local rel src new_manifest
  new_manifest=$(mktemp)
  say "Files:"
  while IFS= read -r rel; do
    src="$stage$rel"
    if [[ "$rel" == /etc/limine-entry-tool.d/* ]] && ! in_manifest "$rel" && apparmor_in_boot_cmdline; then
      pass "$rel not needed (AppArmor already on the boot command line)"
      continue
    fi
    printf '%s  %s\n' "$(sha256sum <"$src" | cut -d' ' -f1)" "$rel" >>"$new_manifest"
    if [[ -f "$rel" ]] && cmp -s "$src" "$rel" && [[ "$(stat -c %a "$rel")" == "$(file_mode "$rel" | sed 's/^0//')" ]]; then
      pass "$rel"
      continue
    fi
    changed+=("$rel")
    if [[ "$mode" == dry-run ]]; then
      say "  would install $rel"
      [[ -f "$rel" ]] && diff -u --label "current $rel" --label "setup $rel" "$rel" "$src" | sed 's/^/      /' || true
      continue
    fi
    if [[ -f "$rel" ]] && ! in_manifest "$rel" && [[ ! -e "$BACKUP$rel" ]]; then
      install -D -m 0600 "$rel" "$BACKUP$rel"
      say "  backup $rel -> $BACKUP$rel"
    fi
    # atomic: write next to the target, then rename over it
    install -D -m "$(file_mode "$rel")" -o root -g root "$src" "$rel.ghostshell-new"
    mv -f -- "$rel.ghostshell-new" "$rel"
    say "  installed $rel"
  done < <(staged_files)
  if [[ "$mode" == apply ]]; then
    install -d -m 0755 "$STATE"
    install -m 0644 "$new_manifest" "$MANIFEST"
  fi
  rm -f "$new_manifest"
}

remove_migrated() {
  local path removed=0
  say "Migrations:"
  while IFS= read -r path; do
    [[ -z "$path" || "$path" == \#* ]] && continue
    if [[ -e "$path" ]]; then
      changed+=("$path")
      removed=$((removed + 1))
      act rm -f -- "$path"
      [[ "$mode" == apply ]] && say "  removed $path"
    fi
  done <"$sysdir/migrations.list"
  (( removed )) || pass "nothing left from earlier versions"
  return 0
}

opensnitch_default() {
  say "OpenSnitch default action:"
  [[ -f /etc/opensnitchd/default-config.json ]] || { warn "OpenSnitch not installed; skipped"; return 0; }
  if [[ "$(opensnitch_action)" == "$OPENSNITCH_DEFAULT_ACTION" ]]; then
    pass "$OPENSNITCH_DEFAULT_ACTION"
    return 0
  fi
  changed+=(/etc/opensnitchd/default-config.json)
  act python3 -I -c 'import json,sys
p,v=sys.argv[1:]; d=json.load(open(p)); d["DefaultAction"]=v
open(p,"w").write(json.dumps(d,indent=4)+"\n")' /etc/opensnitchd/default-config.json "$OPENSNITCH_DEFAULT_ACTION"
  say "  set to $OPENSNITCH_DEFAULT_ACTION"
}

reload_changed() {
  local p sysctl=0 resolved=0 udev=0 snitch=0 limine=0
  for p in "${changed[@]}"; do
    case "$p" in
      /etc/sysctl.d/*) sysctl=1 ;;
      /etc/systemd/resolved.conf.d/*) resolved=1 ;;
      /etc/udev/rules.d/*) udev=1 ;;
      /etc/opensnitchd/*) snitch=1 ;;
      /etc/limine-entry-tool.d/*) limine=1 ;;
    esac
  done
  (( sysctl + resolved + udev + snitch + limine )) || return 0
  say "Reload:"
  (( sysctl )) && act sysctl --quiet --system
  (( resolved )) && act systemctl restart systemd-resolved.service
  (( udev )) && act udevadm control --reload
  if (( snitch )) && (( ! snitch_stopped )) && systemctl is-active --quiet opensnitchd.service; then act systemctl restart opensnitchd.service; fi
  (( limine )) && act limine-update
  [[ "$mode" == apply ]] && pass "reloaded what changed"
  return 0
}

firewall() {
  say "Firewall (ufw):"
  command -v ufw >/dev/null || { warn "ufw not installed; skipped"; return 0; }
  local status proto
  status=$(ufw status verbose)
  if grep -q '^Status: active' <<<"$status" && grep -q 'Default: deny (incoming), allow (outgoing)' <<<"$status"; then
    pass "active, deny incoming, allow outgoing"
  else
    act ufw default deny incoming
    act ufw default allow outgoing
    act ufw --force enable
  fi
  [[ -n "$LAN_SUBNET" ]] || { pass "no LAN rule (LAN_SUBNET empty)"; return 0; }
  for proto in tcp udp; do
    if grep -qE "^53317/$proto +ALLOW IN +${LAN_SUBNET//./\\.}( |$)" <<<"$status"; then
      pass "LocalSend $proto from LAN_SUBNET"
    else
      act ufw allow proto "$proto" from "$LAN_SUBNET" to any port 53317 comment LocalSend
    fi
  done
}

services() {
  local u
  say "Services:"
  for u in $SERVICES_ENABLE; do
    systemctl cat "$u" >/dev/null 2>&1 || { warn "$u not installed; skipped"; continue; }
    if systemctl is-enabled --quiet "$u"; then pass "$u enabled"; else act systemctl enable --now "$u"; fi
  done
  for u in $SERVICES_DISABLE; do
    systemctl cat "$u" >/dev/null 2>&1 || continue
    if systemctl is-enabled --quiet "$u"; then act systemctl disable --now "$u"; else pass "$u disabled"; fi
  done
}

verify() {
  local u
  say "Files:"
  if [[ -f "$MANIFEST" ]]; then
    while IFS= read -r line; do
      local sum=${line%%  *} path=${line#*  }
      if [[ -f "$path" && "$(sha256sum <"$path" | cut -d' ' -f1)" == "$sum" ]]; then pass "$path"; else fail "$path differs from the setup or is missing"; fi
    done <"$MANIFEST"
  else
    fail "no manifest: run ./bootstrap.sh first"
  fi
  local resolved ufw_status list missing=()
  if (( profiles_ok )); then say "Packages (profiles: $(active_profiles "$pkgdir" | paste -sd ' ')):"; else say "Packages:"; fail "PROFILES names an unknown profile (see above)"; fi
  for list in "${official_lists[@]}" "${aur_lists[@]}"; do
    mapfile -t missing < <(missing_packages "$list")
    if (( ${#missing[@]} )); then fail "$(basename "$list"): missing ${missing[*]}"; else pass "$(basename "$list"): all $(read_list "$list" | wc -l) installed"; fi
  done
  resolved=$(systemd-analyze cat-config systemd/resolved.conf)
  say "Kernel and network:"
  check "send_redirects = 0" "send_redirects is not 0" test "$(sysctl -n net.ipv4.conf.all.send_redirects)" = 0
  check "LLMNR off" "LLMNR not off" grep -qE '^LLMNR=no' <<<"$resolved"
  check "mDNS off in resolved" "mDNS not off in resolved" grep -qE '^MulticastDNS=no' <<<"$resolved"
  say "AppArmor:"
  check "on the boot command line" "missing from the boot command line" apparmor_in_boot_cmdline
  if grep -q apparmor /sys/kernel/security/lsm; then pass "active in the running kernel"; else warn "not active yet: reboot"; fi
  say "Firewall:"
  if command -v ufw >/dev/null; then
    ufw_status=$(ufw status verbose)
    check "ufw active" "ufw inactive" grep -q '^Status: active' <<<"$ufw_status"
    check "deny incoming" "incoming not denied" grep -q 'Default: deny (incoming)' <<<"$ufw_status"
  else
    fail "ufw not installed"
  fi
  say "OpenSnitch:"
  check "default action $OPENSNITCH_DEFAULT_ACTION" "default action is not $OPENSNITCH_DEFAULT_ACTION" test "$(opensnitch_action)" = "$OPENSNITCH_DEFAULT_ACTION"
  say "Services:"
  for u in $SERVICES_ENABLE; do
    systemctl cat "$u" >/dev/null 2>&1 || { say "  skip  $u not installed"; continue; }
    check "$u enabled" "$u not enabled" systemctl is-enabled --quiet "$u"
  done
  for u in $SERVICES_DISABLE; do
    systemctl cat "$u" >/dev/null 2>&1 || { say "  skip  $u not installed"; continue; }
    check "$u disabled" "$u enabled" not systemctl is-enabled --quiet "$u"
  done
  say ""
  if (( fails )); then say "verify: $fails check(s) failed"; return 1; fi
  say "verify: all checks passed"
}

revert() {
  local line path
  [[ -f "$MANIFEST" ]] || { say "Nothing to revert (no manifest)."; return 0; }
  say "Revert:"
  while IFS= read -r line; do
    path=${line#*  }
    if [[ -e "$BACKUP$path" ]]; then
      install -m "$(file_mode "$path")" "$BACKUP$path" "$path" && rm -f "$BACKUP$path"
      say "  restored $path"
    else
      rm -f -- "$path"
      say "  removed $path"
    fi
    changed+=("$path")
  done <"$MANIFEST"
  rm -f "$MANIFEST"
  reload_changed
  say "Left as they are (revert them by hand if wanted): ufw state and rules, enabled services, OpenSnitch default action."
}

case "$mode" in
  apply | dry-run)
    [[ "$mode" == dry-run ]] && say "Dry run: nothing will be changed."
    packages
    opensnitch_pause
    trap opensnitch_resume EXIT
    install_files
    remove_migrated
    opensnitch_default
    opensnitch_resume
    trap - EXIT
    reload_changed
    firewall
    services
    say ""
    if [[ "$mode" == dry-run ]]; then say "dry-run: ${#changed[@]} file change(s) pending"; else say "apply: done (${#changed[@]} file change(s)); run ./verify.sh"; fi
    ;;
  verify) verify ;;
  revert) revert ;;
  *) echo "apply.sh: unknown mode $mode" >&2; exit 2 ;;
esac
