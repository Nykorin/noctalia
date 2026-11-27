#!/usr/bin/env bash
# Copy Noctalia's colors (wayfire/noctalia-pixdecor.ini, rendered from pixdecor.ini)
# into the [pixdecor] section of Wayfire's config file. A color wayfire.ini already
# sets keeps its own alpha; only its RGB follows the theme.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=pixdecor-lib.sh
. "$(dirname -- "${BASH_SOURCE[0]}")/pixdecor-lib.sh"

theme_file="${XDG_CONFIG_HOME:-$HOME/.config}/wayfire/noctalia-pixdecor.ini"
config_file="$(wayfire_config_file)"
state_file="$(pixdecor_state_file)"

if [ ! -f "$theme_file" ]; then
    echo "Wayfire pixdecor: $theme_file is missing; nothing to apply" >&2
    exit 1
fi
if [ ! -f "$config_file" ]; then
    echo "Wayfire pixdecor: $config_file is missing; start Wayfire once (or create it) first" >&2
    exit 1
fi

work_dir="$(mktemp -d)"
trap 'rm -rf -- "$work_dir"' EXIT

pixdecor_read_section "$config_file" >"$work_dir/current"

# The theme's keys, as "key<TAB>#rrggbbaa"
awk '
    /^[ \t]*[A-Za-z0-9_]+[ \t]*=[ \t]*#[0-9A-Fa-f]{8}[ \t]*$/ {
        key = $0; sub(/^[ \t]*/, "", key); sub(/[ \t]*=.*/, "", key)
        value = $0; sub(/^[^=]*=[ \t]*/, "", value); sub(/[ \t]+$/, "", value)
        print key "\t" value
    }
' "$theme_file" >"$work_dir/theme"

if [ ! -s "$work_dir/theme" ]; then
    echo "Wayfire pixdecor: no colors in $theme_file" >&2
    exit 1
fi

# Remember what the theme replaces, once, so undo.sh can put it back.
if [ ! -f "$state_file" ]; then
    mkdir -p "$(dirname -- "$state_file")"
    awk -F '\t' '
        FILENAME == ARGV[1] { current[$1] = $2; have[$1] = 1; next }
        { print $1 "\t" ($1 in have ? current[$1] : "<unset>") }
    ' "$work_dir/current" "$work_dir/theme" >"$state_file"
fi

# New values: the theme's RGB, with the alpha wayfire.ini already has (as \#RRGGBBAA,
# or as Wayfire's "r g b a" floats), else the theme's own alpha.
awk -F '\t' '
    function hexbyte(n) { return sprintf("%02X", n) }
    FILENAME == ARGV[1] {
        v = $2; sub(/^\\/, "", v)
        if (v ~ /^#[0-9A-Fa-f]{8}$/) alpha[$1] = toupper(substr(v, 8, 2))
        else if (v ~ /^#[0-9A-Fa-f]{6}$/) alpha[$1] = "FF"
        else if (split(v, f, /[ \t]+/) == 4 && f[4] ~ /^[0-9.]+$/) {
            a = f[4] + 0; if (a > 1) a = 1
            alpha[$1] = hexbyte(int(a * 255 + 0.5))
        }
        next
    }
    {
        rgb = toupper(substr($2, 2, 6))
        a = ($1 in alpha) ? alpha[$1] : toupper(substr($2, 8, 2))
        print $1 "\t\\#" rgb a
    }
' "$work_dir/current" "$work_dir/theme" >"$work_dir/new"

pixdecor_write_section "$config_file" "$work_dir/new"

if ! grep -Eq '^[[:space:]]*plugins[[:space:]]*=.*(^|[[:space:]=])pixdecor([[:space:]]|$)' "$config_file"; then
    echo "Wayfire pixdecor: colors written, but pixdecor isn't in [core] plugins of $config_file" >&2
fi
