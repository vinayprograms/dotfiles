#!/bin/bash
set -euo pipefail
umask 077
source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
stock=/usr/share/omarchy
config=$HOME/.config
state=$HOME/.local/state/dotfiles-omarchy
runtime=$config/omarchy/dotfiles-shell
main=hypr/hyprland.lua
begin='-- BEGIN dotfiles Omarchy overlay'
end='-- END dotfiles Omarchy overlay'
action= profile= migration=0 rollback= live=0 transaction= stage= pending=0
written=()

fail() { printf 'Overlay: %s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'Usage: install.sh (--dry-run | --apply) [--profile macbook-air] [--migrate-legacy]' '       install.sh --rollback BACKUP'; }
while (($#)); do
  case $1 in
    --help|-h) usage; exit ;;
    --apply|--dry-run|--rollback)
      [[ -z $action ]] || fail 'Choose one action'
      action=$1
      if [[ $action == --rollback ]]; then shift; rollback=${1:?Missing backup path}; fi ;;
    --profile) shift; profile=${1:?Missing profile}; [[ $profile == macbook-air ]] || fail 'Unknown profile' ;;
    --migrate-legacy) migration=1 ;;
    *) usage >&2; fail "Unknown argument: $1" ;;
  esac
  shift
done
[[ -n $action ]] || { usage >&2; exit 1; }
[[ $action != --rollback || ( -z $profile && $migration == 0 ) ]] || fail 'Rollback takes only a backup path'
[[ $migration == 0 || $profile == macbook-air ]] || fail 'Legacy migration requires --profile macbook-air'
[[ -f $stock/shell/shell.qml ]] || fail 'Install stock Omarchy first'
command -v jq >/dev/null || fail 'Missing jq (normally provided by Omarchy)'

exists() { [[ -e $1 || -L $1 ]]; }
same() {
  if [[ -L $1 || -L $2 ]]; then
    [[ -L $1 && -L $2 && $(readlink -- "$1") == "$(readlink -- "$2")" ]]
  elif [[ -f $1 && -f $2 ]]; then
    cmp -s -- "$1" "$2" && [[ $(stat -c %a -- "$1") == "$(stat -c %a -- "$2")" ]]
  else
    ! exists "$1" && ! exists "$2"
  fi
}
safe() {
  local parent
  [[ $1 != /* && /$1/ != */../* && /$1/ != */./* ]] || fail "Unsafe path: $1"
  parent=$(realpath -m -- "$config/${1%/*}")
  [[ $parent == "$config" || $parent == "$config/"* ]] || fail "Path escapes configuration: $1"
}
snapshot() {
  if exists "$1"; then
    [[ -f $1 || -L $1 ]] || fail "Not a regular file: $1"
    mkdir -p -- "${2%/*}"
    cp -a -- "$1" "$2"
  fi
}
replace() {
  local temporary
  if ! exists "$1"; then rm -f -- "$2"; return; fi
  mkdir -p -- "${2%/*}" || return
  temporary=$(mktemp -d -- "${2%/*}/.overlay.XXXXXX") || return
  if cp -a -- "$1" "$temporary/new" && mv -Tf -- "$temporary/new" "$2"; then
    rmdir -- "$temporary"
  else
    rm -rf -- "$temporary"
    return 1
  fi
}
session() {
  live=0
  if hyprctl monitors >/dev/null 2>&1; then
    local locked=0
    "$stock/bin/omarchy-hyprland-session-locked" >/dev/null || locked=$?
    [[ $locked == 1 ]] || return 1
    live=1
  fi
}
activate() (
  export OMARCHY_PATH=$stock
  local shim=$runtime errors listing candidates pid
  [[ -r $shim/current/shell/shell.qml ]] || shim=$config/omarchy/qt612-compat
  export PATH="$shim/bin:$stock/bin:$PATH"
  hyprctl reload || return
  errors=$(hyprctl configerrors) || return
  if [[ -n ${errors//[[:space:]]/} ]]; then printf '%s\n' "$errors" >&2; return 1; fi
  session && ((live)) || return 1
  listing=$(/usr/bin/quickshell list --all --json) || return
  candidates=$(jq -r --arg runtime "$runtime/" --arg legacy "$config/omarchy/qt612-compat/" --arg stock "$stock/shell/" '
    .[] | select(.config_path | startswith($runtime) or startswith($legacy) or startswith($stock)) | .pid
  ' <<<"$listing") || return
  while IFS= read -r pid; do
    [[ -z $pid ]] || timeout 8 /usr/bin/quickshell kill --pid "$pid" || return
  done <<<"$candidates"
  timeout 45 omarchy restart shell && timeout 5 omarchy shell notifications ping
)
cleanup() {
  local status=$? index path
  trap - EXIT
  if ((pending)); then
    for ((index=${#written[@]}-1; index>=0; index--)); do
      path=${written[index]}
      replace "$transaction/$restore/$path" "$config/$path" || printf 'Could not restore %s\n' "$path" >&2
    done
    if ((live && ${#written[@]})); then activate || printf 'Could not restart the previous shell\n' >&2; fi
  fi
  [[ -z $stage ]] || rm -rf -- "$stage"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
stage=$(mktemp -d)

if [[ $action != --dry-run ]]; then
  mkdir -p -- "$state"
  exec 9>"$state/install.lock"
  flock -n 9 || fail 'Another overlay operation is running'
fi

if [[ $action == --rollback ]]; then
  original=$(realpath -e -- "$rollback")
  [[ ${original%/*} == "$(realpath -- "$state")" && ${original##*/} == transaction-* ]] || fail 'Choose a backup from the overlay state directory'
  if [[ -f $original/paths ]]; then
    transaction=$original
  else
    transaction=$stage/legacy
    mkdir -p -- "$transaction"
    jq -er 'keys[]' "$original/manifest.json" > "$stage/keys"
    while IFS= read -r destination; do
      [[ $destination == "$config/"* ]] || fail 'Invalid legacy backup path'
      path=${destination#"$config/"}
      safe "$path"
      printf '%s\n' "$path" >> "$transaction/paths"
      for side in before after; do
        entry=$(jq -c --arg dest "$destination" --arg side "$side" '.[$dest][$side]' "$original/manifest.json")
        [[ $entry != null ]] || continue
        target=$transaction/$side/$path
        mkdir -p -- "${target%/*}"
        if link=$(jq -er '.link' <<<"$entry"); then
          ln -s -- "$link" "$target"
        else
          name=$(jq -er '.file | select(test("^[0-9]+-(before|after)$"))' <<<"$entry")
          mode=$(jq -er '.mode | select(type == "number")' <<<"$entry")
          install -m "$(printf '%o' "$mode")" -- "$original/$name" "$target"
        fi
      done
    done < "$stage/keys"
  fi
  mapfile -t paths < "$transaction/paths"
  for path in "${paths[@]}"; do
    safe "$path"
    same "$config/$path" "$transaction/after/$path" || fail "Rollback would overwrite later changes: $path"
  done
  session || fail 'Unlock the desktop before rolling back'
  restore=after
  pending=1
  for ((index=${#paths[@]}-1; index>=0; index--)); do
    path=${paths[index]}
    replace "$transaction/before/$path" "$config/$path"
    written+=("$path")
  done
  if ((live)); then activate; fi
  pending=0
  printf '%s\n' 'Overlay configuration rolled back.'
  exit
fi

[[ -f $config/$main && ! -L $config/$main ]] || fail "Missing or linked $main"
if [[ -z $profile ]] && grep -Fxq 'dofile(dotfiles_hypr .. "macbook-air.lua")' "$config/$main"; then profile=macbook-air; fi
mkdir -p -- "$stage/build" "$stage/after"
cp -a -- "$stock/shell" "$stage/build/shell"
for patch in "$source_dir"/patches/*.patch; do
  git -C "$stage/build" apply --check --whitespace=error "$patch" &&
    git -C "$stage/build" apply --whitespace=error "$patch" || fail "Stock shell is incompatible with ${patch##*/}; nothing installed"
done
qt_types=/usr/lib/qt6/qml/QtQuick/plugins.qmltypes
shopt -s globstar nullglob
qml=("$stage/build/shell"/**/*.qml)
if [[ -r $qt_types ]] && grep -Eq '"QtQuick/Color 6\.(1[2-9]|[2-9][0-9])"' "$qt_types"; then
  sed -i 's/^import QtQuick$/import QtQuick 6.11/' "${qml[@]}"
fi
if [[ -x /usr/lib/qt6/bin/qmlformat ]]; then
  /usr/lib/qt6/bin/qmlformat --ignore-settings "${qml[@]}" "$source_dir"/plugins/**/*.qml >/dev/null
fi

for asset in "$source_dir"/hypr/*; do
  [[ ${asset##*/} != macbook-air.lua || $profile == macbook-air ]] || continue
  install -Dm644 -- "$asset" "$stage/after/hypr/dotfiles/${asset##*/}"
done
for asset in "$source_dir"/plugins/**/*; do
  [[ -f $asset ]] || continue
  install -Dm644 -- "$asset" "$stage/after/omarchy/${asset#"$source_dir/"}"
done
while read -r name digest; do
  target=$config/hypr/$name
  if ((migration)); then
    [[ -f $target && ! -L $target ]] || fail "Cannot adopt $target"
    actual=$(sha256sum -- "$target"); actual=${actual%% *}
    [[ $actual == "$digest" ]] || cmp -s -- "$target" "$stock/config/hypr/$name" || fail "Cannot safely adopt edited file: $target"
    install -D -m "$(stat -c %a -- "$target")" -- "$stock/config/hypr/$name" "$stage/after/hypr/$name"
  elif [[ -f $target ]]; then
    actual=$(sha256sum -- "$target"); actual=${actual%% *}
    if [[ $actual == "$digest" ]] || grep -Eq 'qt612-compat/bin|require\("hypr.tmux-workspaces"\)|omarchy-notification-ticker' "$target"; then
      fail 'Legacy customizations detected; use --profile macbook-air --migrate-legacy or reconcile manually'
    fi
  fi
done <<'LEGACY'
autostart.lua dfd34a3fb95ef438a5dd9a44579b9a4fe865904d795a8a03734a1eaa3cea988e
bindings.lua 9bcf27ad28231b46cfced4cef2853acecf122110a4ff774320636aa0f542d754
input.lua aff88adad239024434f03cb25ee2f73a11b787038ae08b60a8f50ce51a5a4229
looknfeel.lua 8a31412d3585bdd6f8d83bc027ac48abaf4a1a16d9f476e84c944cd07727dc9f
LEGACY

awk -v begin="$begin" -v end="$end" -v profile="$profile" '
  $0 == begin { if (inside || ++blocks > 1) exit 1; inside=1; next }
  $0 == end { if (!inside) exit 1; inside=0; next }
  inside { next }
  $0 == "require(\"default.hypr.toggles\")" {
    ++anchors
    print begin
    print "local dotfiles_hypr = os.getenv(\"HOME\") .. \"/.config/hypr/dotfiles/\""
    if (profile == "macbook-air") print "dofile(dotfiles_hypr .. \"macbook-air.lua\")"
    print "dofile(dotfiles_hypr .. \"overlay.lua\")"
    print end
  }
  { print }
  END { if (inside || anchors != 1) exit 1 }
' "$config/$main" > "$stage/after/$main" || fail 'Cannot locate a unique Hyprland loader position'
chmod --reference="$config/$main" "$stage/after/$main"

for name in shell.json shell.toml; do
  [[ ! -L $config/omarchy/$name ]] || fail "Refusing to replace linked $name"
  if exists "$config/omarchy/$name"; then
    [[ -f $config/omarchy/$name ]] || fail "Not a regular file: $name"
    cp -p -- "$config/omarchy/$name" "$stage/$name"
  else
    printf '%s\n' '{}' > "$stage/$name"
    [[ $name == shell.json ]] || : > "$stage/$name"
    chmod 644 "$stage/$name"
  fi
done
stock_layout=$(jq -ec '.bar.layout' "$stock/config/omarchy/shell.json")
jq -e --argjson default_layout "$stock_layout" '
  def entry_id: if type == "object" then .id else . end;
  def workspaces: entry_id | . == "omarchy.workspaces" or . == "vinay.workspaces";
  def power: entry_id | . == "omarchy.power" or . == "vinay.power";
  if type != "object" then error("shell.json must be an object") else . end
  | .bar.transparent = true
  | .bar.layout |= ((. // $default_layout) | with_entries(if (.value | type) == "array" then
    .value |= map(
      if workspaces then if type == "object" then .id = "vinay.workspaces" else "vinay.workspaces" end
      elif power then {showPercentage: true} + (if type == "object" then . else {} end) + {id: "vinay.power"}
      else . end) else . end)
    | if any(.[] | arrays[]; workspaces) then . else .left += [{id: "vinay.workspaces"}] end
    | if any(.[] | arrays[]; power) then . else .right += [{id: "vinay.power", showPercentage: true}] end)
' "$stage/shell.json" > "$stage/after/omarchy/shell.json"
awk -v profile="$profile" '
  function finish() {
    if (!height) print "size-horizontal = 38"
    if (profile == "macbook-air" && !notch) print "notch-height = 42"
  }
  /^[ \t]*\[/ {
    if (bar) finish()
    bar = /^[ \t]*\[bar\][ \t]*(#.*)?$/
    if (bar && ++count > 1) exit 1
  }
  bar && /^[ \t]*["\047]?size-horizontal["\047]?[ \t]*=/ {
    if (++height > 1) exit 1
    if (!/=[ \t]*[0-9]+[ \t]*(#.*)?$/) exit 1
    sub(/=[ \t]*[0-9]+/, "= 38")
  }
  bar && profile == "macbook-air" && /^[ \t]*["\047]?notch-height["\047]?[ \t]*=/ {
    if (++notch > 1) exit 1
    if (!/=[ \t]*[0-9]+[ \t]*(#.*)?$/) exit 1
    sub(/=[ \t]*[0-9]+/, "= 42")
  }
  { print }
  END {
    if (!count) { if (NR) print ""; print "[bar]"; finish() }
    else if (bar) finish()
  }
' "$stage/shell.toml" > "$stage/after/omarchy/shell.toml" || fail 'Cannot safely edit [bar] in shell.toml'
for name in shell.json shell.toml; do
  chmod --reference="$stage/$name" "$stage/after/omarchy/$name"
done
install -Dm755 -- "$source_dir/quickshell" "$stage/after/omarchy/dotfiles-shell/bin/quickshell"
ln -s quickshell "$stage/after/omarchy/dotfiles-shell/bin/qs"
if command -v luac >/dev/null; then
  for script in "$stage/after"/**/*.lua; do luac -p "$script"; done
fi

safe omarchy/dotfiles-shell/builds/placeholder
if [[ -L $runtime/current && -d $runtime/current/shell ]] && diff -qr "$stage/build/shell" "$runtime/current/shell" >/dev/null; then
  generation=$(readlink -- "$runtime/current")
else
  generation=builds/$(basename -- "$stage")
fi
ln -s -- "$generation" "$stage/after/omarchy/dotfiles-shell/current"
paths=()
for staged in "$stage/after"/**/*; do
  [[ -d $staged && ! -L $staged ]] && continue
  path=${staged#"$stage/after/"}
  [[ $path == "$main" ]] && continue
  safe "$path"
  if ! same "$staged" "$config/$path"; then paths+=("$path"); fi
done
safe "$main"
if ! same "$stage/after/$main" "$config/$main"; then paths+=("$main"); fi
printf 'Stock shell patches checked; profile: %s.\n' "${profile:-none}"
if ((${#paths[@]} == 0)); then printf '%s\n' 'No changes needed.'; exit; fi
printf '  .config/%s\n' "${paths[@]}"
if [[ $action == --dry-run ]]; then printf '%s\n' 'Dry run: no live files changed.'; exit; fi

session || fail 'Unlock the desktop before applying'
if [[ ! -d $runtime/$generation/shell ]]; then
  mkdir -p -- "$runtime/builds"
  build_stage=$(mktemp -d -- "$runtime/builds/.stage.XXXXXX")
  cp -a -- "$stage/build/shell" "$build_stage/shell"
  mv -T -- "$build_stage" "$runtime/$generation"
fi
transaction=$(mktemp -d -- "$state/transaction-XXXXXX")
printf '%s\n' "${paths[@]}" > "$transaction/paths"
for path in "${paths[@]}"; do
  snapshot "$config/$path" "$transaction/before/$path"
  snapshot "$stage/after/$path" "$transaction/after/$path"
done
printf 'Backup: %s\n' "$transaction"
restore=before
pending=1
for path in "${paths[@]}"; do
  same "$config/$path" "$transaction/before/$path" || fail "File changed during installation: $path"
  replace "$transaction/after/$path" "$config/$path"
  written+=("$path")
done
if ((live)); then activate; fi
pending=0
printf '%s\n' 'Overlay installed.'
