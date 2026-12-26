#!/usr/bin/env bash
# tests/system-layer.test.sh: exercise system/apply.sh end to end in a disposable container (run as root).
# Commands a container lacks (systemctl, ufw, sysctl, udevadm, limine-update, systemd-analyze)
# are replaced by stubs that log their calls. Never run this on a real machine.
set -euo pipefail
[[ -f /.dockerenv || -n "${CI:-}" ]] || { echo "refusing to run outside a container/CI" >&2; exit 1; }
(( EUID == 0 )) || { echo "must run as root" >&2; exit 1; }

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
stubs=$work/stubs log=$work/calls.log
mkdir -p "$stubs"
fails=0
check() { local name=$1; shift; if "$@"; then echo "ok    $name"; else echo "FAIL  $name"; fails=$((fails + 1)); fi; }

# --- stubs ----------------------------------------------------------------------
stub() { printf '#!/usr/bin/env bash\necho "%s $*" >>%s\n%s\n' "$1" "$log" "$2" >"$stubs/$1"; chmod +x "$stubs/$1"; }
# shellcheck disable=SC2016 # stub bodies are expanded when the stubs run
stub systemctl 'case "$1" in is-active) exit 1 ;; is-enabled) [[ "$*" == *early-boot* ]] && exit 1; exit 0 ;; esac; exit 0'
# shellcheck disable=SC2016
stub ufw 'if [[ "$1" == status ]]; then printf "Status: active\nDefault: deny (incoming), allow (outgoing), disabled (routed)\n"; fi'
# shellcheck disable=SC2016
stub sysctl '[[ "$1" == -n ]] && echo 0; exit 0'
stub udevadm 'exit 0'
stub limine-update 'exit 0'
stub systemd-analyze 'printf "[Resolve]\nLLMNR=no\nMulticastDNS=no\n"'
export PATH="$stubs:$PATH"

# --- fixtures: an earlier, different version of one file, a file from an old release, OpenSnitch config
mkdir -p /etc/sysctl.d /etc/udev/rules.d /etc/opensnitchd/rules /boot
echo "# pre-existing content" >/etc/sysctl.d/99-ghostshell.conf
echo "# old name" >/etc/udev/rules.d/99-ghostshell-energia.rules
echo '{"DefaultAction": "deny"}' >/etc/opensnitchd/default-config.json
printf '/+Test\n  //linux\n  cmdline: quiet rw\n' >/boot/limine.conf     # no AppArmor yet

# --- render like bootstrap.sh does -------------------------------------------------
stage=$work/stage
cp -a "$repo/system/files/." "$stage/"
grep -rlF '@HOME@' "$stage" | while IFS= read -r f; do sed -i "s|@HOME@|/home/tester|g" "$f"; done
cfg=$work/bootstrap.conf
printf 'LAN_SUBNET=192.0.2.0/24\n' >"$cfg"
# A copy of system/ with small package lists: one installed, one to install, one fake AUR name
sysdir=$work/system
cp -a "$repo/system" "$sysdir"
rm -rf "$sysdir/packages" && mkdir "$sysdir/packages"
printf 'diffutils\ntree   # installed by the test\n' >"$sysdir/packages/base.list"
printf 'ghostshell-test-not-a-package\n' >"$sysdir/packages/base.aur.list"
printf 'cowsay\n' >"$sysdir/packages/extra.list"        # a profile that is not active
pacman -Q cowsay >/dev/null 2>&1 && pacman -Rns --noconfirm cowsay >/dev/null
pacman -Q tree >/dev/null 2>&1 && pacman -Rns --noconfirm tree >/dev/null
run() { "$sysdir/apply.sh" "$1" "$stage" "$sysdir" "$cfg"; }
run_apply() { "$sysdir/apply.sh" apply "$stage" "$sysdir" "$cfg"; }
export -f run_apply
export stage sysdir cfg
expected=$(find "$stage" -type f | wc -l)

echo "== dry-run"
out=$(run dry-run)
check "dry-run lists every file" test "$(grep -c '  would install /' <<<"$out")" -eq "$expected"
check "dry-run changes nothing" grep -qx '# pre-existing content' /etc/sysctl.d/99-ghostshell.conf
check "dry-run keeps the old file" test -e /etc/udev/rules.d/99-ghostshell-energia.rules
check "dry-run writes no manifest" test ! -e /var/lib/ghostshell/manifest
check "dry-run lists the missing package" grep -q 'would install (pacman): tree' <<<"$out"
check "dry-run lists the missing AUR package" grep -q 'paru, as your user): ghostshell-test-not-a-package' <<<"$out"
check "dry-run installs nothing" bash -c '! pacman -Q tree >/dev/null 2>&1'

echo "== apply"
: >"$log"
run apply >/dev/null
check "missing official package installed" pacman -Q tree
check "inactive profile not installed" bash -c '! pacman -Q cowsay >/dev/null 2>&1'
check "manifest lists every file" test "$(wc -l </var/lib/ghostshell/manifest)" -eq "$expected"
check "manifest checksums match" bash -c "while read -r s p; do [[ \$(sha256sum <\"\$p\" | cut -d' ' -f1) == \$s ]] || exit 1; done </var/lib/ghostshell/manifest"
check "replaced file was backed up" grep -qx '# pre-existing content' /var/lib/ghostshell/backup/etc/sysctl.d/99-ghostshell.conf
check "old file removed" test ! -e /etc/udev/rules.d/99-ghostshell-energia.rules
check "home placeholder filled in" bash -c "! grep -rqF '@HOME@' /etc/opensnitchd/rules && grep -rqF '/home/tester/' /etc/opensnitchd/rules"
check "OpenSnitch rules are 0600" test "$(stat -c %a /etc/opensnitchd/rules/10-pacman.json)" = 600
check "Limine drop-in installed when AppArmor is missing" test -f /etc/limine-entry-tool.d/50-ghostshell-apparmor.conf
check "limine-update called" grep -q '^limine-update' "$log"
check "OpenSnitch default action set" grep -q '"DefaultAction": "allow"' /etc/opensnitchd/default-config.json
check "LAN rule requested for tcp and udp" test "$(grep -c '^ufw allow proto .* from 192.0.2.0/24' "$log")" -eq 2
check "no temporary files left" bash -c "! find /etc -name '*.ghostshell-new' | grep -q ."

echo "== idempotence"
check "second dry-run finds nothing" grep -q 'dry-run: 0 file change' <<<"$(run dry-run)"

echo "== verify"
out=$(run verify || true)
check "verify passes every file" test "$(grep -c '^  ok    /etc/' <<<"$out")" -eq "$expected"
check "verify passes the official packages" grep -q 'ok    base.list: all 2 installed' <<<"$out"
check "verify reports the missing AUR package" grep -q 'FAIL  base.aur.list: missing ghostshell-test-not-a-package' <<<"$out"
check "verify ignores inactive profiles" bash -c "! grep -q 'extra.list' <<<\"\$1\"" _ "$out"
echo "# tampered" >>/etc/sysctl.d/99-ghostshell.conf
out=$(run verify || true)
check "verify catches a tampered file" grep -q 'FAIL  /etc/sysctl.d/99-ghostshell.conf differs' <<<"$out"

echo "== profiles"
printf 'LAN_SUBNET=192.0.2.0/24\nPROFILES="extra"\n' >"$cfg"
check "an active profile is listed by dry-run" grep -q 'would install (pacman): cowsay' <<<"$(run dry-run)"
printf 'PROFILES="base.aur"\n' >"$cfg"
check "a profile name that is not a plain word is refused" bash -c '! "$@" 2>/dev/null' _ run_apply
printf 'PROFILES="*"\n' >"$cfg"
check "a glob as profile is refused" bash -c '! "$@" 2>/dev/null' _ run_apply
printf 'PROFILES="no-such-profile"\n' >"$cfg"
check "an unknown profile is refused" bash -c '! "$@" 2>/dev/null' _ run_apply
check "verify reports the unknown profile" grep -q 'FAIL  PROFILES names an unknown profile' <<<"$(run verify 2>/dev/null || true)"
# the unknown profile stays configured: revert must not depend on profiles

echo "== revert"
run revert >/dev/null
check "backup restored" grep -qx '# pre-existing content' /etc/sysctl.d/99-ghostshell.conf
check "installed files removed" test ! -e /etc/opensnitchd/rules/10-pacman.json
check "manifest removed" test ! -e /var/lib/ghostshell/manifest
check "revert is safe to repeat" grep -q 'Nothing to revert' <<<"$(run revert)"

echo
if (( fails )); then echo "system layer: $fails check(s) failed"; exit 1; fi
echo "system layer: all checks passed"
