#!/usr/bin/env bash
set -euo pipefail

name="Espanso Toggle"
cmd="$HOME/.local/bin/espanso-toggle"
binding="<Control><Alt>e"

schema="org.gnome.settings-daemon.plugins.media-keys"
base="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings"

slot_get() { gsettings get "${schema}.custom-keybinding:$1" "$2"; }
slot_set() { gsettings set "${schema}.custom-keybinding:$1" "$2" "$3"; }

append_to_list() {
    local new_list
    case "$existing_list" in
        "@as []"|"[]") new_list="['$1']" ;;
        *) new_list="${existing_list%]}, '$1']" ;;
    esac
    gsettings set "$schema" custom-keybindings "$new_list"
}

# No fallback to an empty list: a failed read would then drop every other shortcut.
existing_list="$(gsettings get "$schema" custom-keybindings)"

# Check every listed slot, because slot numbers may have gaps (custom0, custom100).
while IFS= read -r path; do
    [ -n "$path" ] || continue
    slot_cmd="$(slot_get "$path" command)"
    if [[ "$slot_cmd" == *espanso-toggle* ]]; then
        slot_binding="$(slot_get "$path" binding)"
        echo "Already registered: $name ($slot_binding) at $path. Skipped."
        exit 0
    fi
done < <(grep -o "/[^']*" <<< "$existing_list" || true)

# The toggle may be in a slot that dropped out of the list. Search up to custom100, the
# slot earlier versions used, before taking the first empty one, so that its key is kept.
free=""
idx=0
while [ "$idx" -le 100 ] || [ -z "$free" ]; do
    path="$base/custom${idx}/"
    idx=$((idx + 1))
    [[ "$existing_list" != *"'$path'"* ]] || continue

    slot_cmd="$(slot_get "$path" command)"
    if [[ "$slot_cmd" == *espanso-toggle* ]]; then
        append_to_list "$path"
        echo "Relisted: $name at $path"
        exit 0
    fi
    # An unlisted slot can still hold another shortcut's settings.
    if [ -z "$free" ] && [ "$slot_cmd" = "''" ]; then
        slot_binding="$(slot_get "$path" binding)"
        [ "$slot_binding" != "''" ] || free="$path"
    fi
done
path="$free"

slot_set "$path" name "$name"
slot_set "$path" binding "$binding"
slot_set "$path" command "$cmd"
append_to_list "$path"

echo "Added: $name -> $cmd ($binding) at $path"
