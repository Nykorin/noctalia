#!/usr/bin/env bash

# The Wayfire pixdecor template's hooks: apply.sh sets the theme's RGB in [pixdecor]
# while keeping each key's alpha, leaves everything else alone, and undo.sh puts back
# exactly what was there.

set -euo pipefail

templates_dir=${1:?templates directory}
apply="$templates_dir/wayfire/apply.sh"
undo="$templates_dir/wayfire/undo.sh"

fail() {
  printf '%s\n' "wayfire_pixdecor_apply_test: FAIL: $*" >&2
  exit 1
}

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

# Never let a hook reach the real session's config.
unset WAYFIRE_CONFIG_FILE

setup_case() {
  case_dir="$work_dir/$1"
  export HOME="$case_dir/home"
  export XDG_CONFIG_HOME="$case_dir/config"
  export XDG_STATE_HOME="$case_dir/state"
  mkdir -p "$XDG_CONFIG_HOME/wayfire" "$HOME"
  config="$XDG_CONFIG_HOME/wayfire.ini"
  cat >"$XDG_CONFIG_HOME/wayfire/noctalia-pixdecor.ini" <<'EOF'
# comment
fg_color = #112233ff
bg_color = #445566d9
fg_text_color = #778899ff
EOF
}

expect_line() {
  grep -qxF -- "$1" "$config" || fail "$2: expected line '$1' in:"$'\n'"$(cat "$config")"
}

# 1. Existing section: RGB replaced, alpha kept (hex and float forms), other keys and
#    sections untouched, missing keys added at the end of the section.
setup_case existing
cat >"$config" <<'EOF'
[core]
plugins = pixdecor

[pixdecor]
bg_color = 0.07 0.27 0.5 0.5
fg_color = \#06070A40
titlebar = always

[place]
mode = center
EOF
cp "$config" "$case_dir/original"
bash "$apply"
expect_line 'fg_color = \#11223340' 'hex alpha kept'
expect_line 'bg_color = \#44556680' 'float alpha kept'
expect_line 'fg_text_color = \#778899FF' 'missing key added with the theme alpha'
expect_line 'titlebar = always' 'other keys kept'
expect_line 'mode = center' 'other sections kept'
[ "$(grep -n 'fg_text_color' "$config" | cut -d: -f1)" -lt "$(grep -n '^\[place\]' "$config" | cut -d: -f1)" ] ||
  fail 'added key landed outside [pixdecor]'

# 2. Applying again changes nothing (and keeps the first originals).
cp "$config" "$case_dir/once"
bash "$apply"
cmp -s "$config" "$case_dir/once" || fail 'second apply changed the file'

# 3. Undo restores the file byte for byte.
bash "$undo"
cmp -s "$config" "$case_dir/original" || fail "undo didn't restore the original:"$'\n'"$(diff "$case_dir/original" "$config")"
[ ! -e "$XDG_CONFIG_HOME/wayfire/noctalia-pixdecor.ini" ] || fail 'undo left the rendered theme'

# 4. No [pixdecor] section: one is added; undo removes the keys again.
setup_case nosection
printf '[core]\nplugins = pixdecor\n' >"$config"
bash "$apply"
expect_line '[pixdecor]' 'section added'
expect_line 'fg_color = \#112233FF' 'theme alpha used for a new key'
bash "$undo"
! grep -q '_color' "$config" || fail 'undo left added keys'

# 5. WAYFIRE_CONFIG_FILE and a symlinked config are followed, and the link survives.
setup_case symlink
mkdir -p "$case_dir/dotfiles"
printf '[pixdecor]\nfg_color = \\#000000FF\n' >"$case_dir/dotfiles/wayfire.ini"
ln -s "$case_dir/dotfiles/wayfire.ini" "$case_dir/link.ini"
WAYFIRE_CONFIG_FILE="$case_dir/link.ini" bash "$apply"
[ -L "$case_dir/link.ini" ] || fail 'symlink replaced by a file'
grep -qxF 'fg_color = \#112233FF' "$case_dir/dotfiles/wayfire.ini" || fail 'symlink target not updated'

# 6. A missing wayfire.ini is an error, not a new file.
setup_case missing
if bash "$apply" 2>/dev/null; then fail 'apply succeeded without a wayfire.ini'; fi
[ ! -e "$config" ] || fail 'apply created a wayfire.ini'

echo 'wayfire_pixdecor_apply_test: ok'
