#!/usr/bin/env bash
# Put back the [pixdecor] colors apply.sh replaced, and remove the rendered theme.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=pixdecor-lib.sh
. "$(dirname -- "${BASH_SOURCE[0]}")/pixdecor-lib.sh"

theme_file="${XDG_CONFIG_HOME:-$HOME/.config}/wayfire/noctalia-pixdecor.ini"
config_file="$(wayfire_config_file)"
state_file="$(pixdecor_state_file)"

if [ -f "$state_file" ] && [ -f "$config_file" ]; then
    pixdecor_write_section "$config_file" "$state_file"
fi

rm -f -- "$state_file" "$theme_file"
