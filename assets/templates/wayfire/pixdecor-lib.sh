#!/usr/bin/env bash
# Shared by apply.sh and undo.sh: read and rewrite keys of the [pixdecor] section of
# Wayfire's config file. Wayfire reloads the file by itself when it changes.

# The file Wayfire reads, in Wayfire's own order of preference.
wayfire_config_file() {
    local config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    if [ -n "${WAYFIRE_CONFIG_FILE:-}" ]; then
        printf '%s\n' "$WAYFIRE_CONFIG_FILE"
    elif [ -f "$config_home/wayfire/wayfire.ini" ]; then
        printf '%s\n' "$config_home/wayfire/wayfire.ini"
    else
        printf '%s\n' "$config_home/wayfire.ini"
    fi
}

# Where apply.sh keeps the values it replaced, for undo.sh.
pixdecor_state_file() {
    printf '%s\n' "${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/wayfire-pixdecor-original.tsv"
}

# Print "key<TAB>value" for every key of [pixdecor] in the file $1.
pixdecor_read_section() {
    awk '
        /^[ \t]*\[/ { insec = ($0 ~ /^[ \t]*\[pixdecor\][ \t]*$/); next }
        insec && /^[ \t]*[A-Za-z0-9_]+[ \t]*=/ {
            line = $0
            key = line; sub(/^[ \t]*/, "", key); sub(/[ \t]*=.*/, "", key)
            value = line; sub(/^[^=]*=[ \t]*/, "", value); sub(/[ \t]+$/, "", value)
            print key "\t" value
        }
    ' "$1"
}

# Set the keys of [pixdecor] in the file $1 to the "key<TAB>value" lines of the file $2.
# A value of <unset> removes the key. Keys the section lacks are added at its end, and
# the section is added at the end of the file if it is missing. The file is replaced
# atomically, and only when something changed.
pixdecor_write_section() {
    local config="$1" values="$2" target dir tmp
    target="$(realpath -- "$config")"
    dir="$(dirname -- "$target")"
    tmp="$(mktemp "$dir/.$(basename -- "$target").noctalia.XXXXXX")"

    if ! awk -v values="$values" '
        BEGIN {
            while ((getline line < values) > 0) {
                tab = index(line, "\t")
                if (tab == 0) continue
                k = substr(line, 1, tab - 1)
                want[k] = substr(line, tab + 1)
                order[++count] = k
            }
        }
        function add_missing(   i, k) {
            for (i = 1; i <= count; i++) {
                k = order[i]
                if (!(k in done) && want[k] != "<unset>") print k " = " want[k]
                done[k] = 1
            }
        }
        function flush_blank() { while (blank > 0) { print ""; blank-- } }
        /^[ \t]*\[/ {
            if (insec) add_missing()
            flush_blank()
            insec = ($0 ~ /^[ \t]*\[pixdecor\][ \t]*$/)
            if (insec) found = 1
            print
            next
        }
        insec && /^[ \t]*$/ { blank++; next }
        insec && /^[ \t]*[A-Za-z0-9_]+[ \t]*=/ {
            key = $0; sub(/^[ \t]*/, "", key); sub(/[ \t]*=.*/, "", key)
            flush_blank()
            if (key in want) {
                done[key] = 1
                if (want[key] != "<unset>") print key " = " want[key]
                next
            }
            print
            next
        }
        { flush_blank(); print }
        END {
            if (insec) add_missing()
            flush_blank()
            if (!found) { print ""; print "[pixdecor]"; add_missing() }
        }
    ' "$target" >"$tmp"; then
        rm -f -- "$tmp"
        return 1
    fi

    if cmp -s "$target" "$tmp"; then
        rm -f -- "$tmp"
        return 0
    fi
    chmod --reference="$target" -- "$tmp" 2>/dev/null || true
    mv -f -- "$tmp" "$target"
}
