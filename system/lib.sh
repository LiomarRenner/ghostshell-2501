# system/lib.sh: helpers shared by bootstrap.sh (user) and system/apply.sh (root). Sourced, not run.
# shellcheck shell=bash

# Read KEY=value lines (optionally "quoted"); nothing in the file is executed.
load_conf() {
  local line
  [[ -f "$1" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ ^([A-Z_]+)=\"([^\"]*)\"[[:space:]]*$ ]] || [[ "$line" =~ ^([A-Z_]+)=([^[:space:]#\"]*)[[:space:]]*(#.*)?$ ]]; then
      printf -v "${BASH_REMATCH[1]}" '%s' "${BASH_REMATCH[2]}"
    fi
  done <"$1"
}

# Package names from list files: comments and blank lines dropped, sorted, unique.
read_list() { (( $# )) || return 0; sed -e 's/#.*//' -e 's/[[:space:]]//g' "$@" | grep -v '^$' | LC_ALL=C sort -u || true; }

# Names from the list files that are not installed.
missing_packages() { LC_ALL=C comm -23 <(read_list "$@") <(pacman -Qq | LC_ALL=C sort -u); }

# Active profiles: "base" always, then $PROFILES, without repeats. Fails on an unknown profile.
# Usage: active_profiles <packages dir>
active_profiles() {
  local dir=$1 p avail names=() out=()
  read -ra names <<<"base $PROFILES"   # read -a splits on spaces without glob expansion
  for p in "${names[@]}"; do
    [[ " ${out[*]} " == *" $p "* ]] && continue
    if [[ ! "$p" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || [[ ! -f "$dir/$p.list" && ! -f "$dir/$p.aur.list" ]]; then
      avail=$(find "$dir" -name '*.list' -printf '%f\n' | sed 's/\.aur\.list$//; s/\.list$//' | sort -u | tr '\n' ' ')
      echo "unknown profile: $p (available: $avail)" >&2
      return 1
    fi
    out+=("$p")
  done
  printf '%s\n' "${out[@]}"
}

# List files of the given kind ("official" or "aur") for the active profiles.
# Usage: profile_lists <packages dir> <official|aur>
profile_lists() {
  local dir=$1 suffix=.list p
  [[ "$2" == aur ]] && suffix=.aur.list
  while IFS= read -r p; do
    [[ -f "$dir/$p$suffix" ]] && printf '%s\n' "$dir/$p$suffix"
  done < <(active_profiles "$dir")
  return 0
}
