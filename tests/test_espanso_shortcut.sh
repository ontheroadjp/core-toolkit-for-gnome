#!/bin/bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_DIR/applications/espanso/set-gnome-shortcut-for-expanso.sh"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT

export HOME="$TEST_DIR/home"
BASE="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings"
TOGGLE="$HOME/.local/bin/espanso-toggle"
mkdir -p "$HOME" "$TEST_DIR/bin"

# Stub: keeps values in $STORE, so the real GNOME settings are never touched.
cat > "$TEST_DIR/bin/gsettings" <<'STUB'
#!/bin/bash
set -eu
op="$1" schema="$2" key="$3"
# GSETTINGS_FAIL: "all", or the one key whose access fails.
[[ "${GSETTINGS_FAIL:-}" != all && "${GSETTINGS_FAIL:-}" != "$key" ]] || { echo "stub: failure" >&2; exit 1; }
if [ "$key" = custom-keybindings ]; then
    file="$STORE/list" default="@as []"
else
    path="${schema#*:}"
    file="$STORE/$(basename "$path").$key" default="''"
fi
case "$op" in
    get) if [ -f "$file" ]; then cat "$file"; else echo "$default"; fi ;;
    set)
        echo "$key" >> "$STORE/writes"
        if [ "$key" = custom-keybindings ]; then echo "$4" > "$file"; else echo "'$4'" > "$file"; fi ;;
    *) exit 2 ;;
esac
STUB
chmod +x "$TEST_DIR/bin/gsettings"
export PATH="$TEST_DIR/bin:/usr/bin:/bin"

fail() { echo "FAIL  $case_name: $1" >&2; exit 1; }
pass() { echo "PASS  $case_name"; }
start() {
    case_name="$1"
    STORE="$(mktemp -d "$TEST_DIR/store.XXXX")"
    export STORE
}
slot() { # <n> <name> <command> <binding>
    echo "'$2'" > "$STORE/custom$1.name"
    echo "'$3'" > "$STORE/custom$1.command"
    echo "'$4'" > "$STORE/custom$1.binding"
}
list() { # <n>...  writes the registered list in the given order
    local out="" n
    for n in "$@"; do out="${out:+$out, }'$BASE/custom$n/'"; done
    echo "[$out]" > "$STORE/list"
}
listed() { sed "s#$BASE/custom##g; s#/'##g; s#'##g" "$STORE/list"; }
expect_list() { [ "$(listed)" = "$1" ] || fail "list is $(listed), expected $1"; }
expect_slot() { # <n> <command> <binding>
    [ "$(cat "$STORE/custom$1.command")" = "'$2'" ] || fail "custom$1 command changed"
    [ "$(cat "$STORE/custom$1.binding")" = "'$3'" ] || fail "custom$1 binding changed"
}
no_writes() { [ ! -e "$STORE/writes" ] || fail "settings were written"; }
run() { "$SCRIPT" > "$STORE/out" 2>&1 || fail "script failed: $(cat "$STORE/out")"; }
others() {
    slot 0 fep-toggle /usr/local/bin/fep-toggle Scroll_Lock
    slot 1 "Voice Input" "/opt/voice-input.sh toggle" "<Control><Shift>equal"
}
expect_others() {
    expect_slot 0 /usr/local/bin/fep-toggle Scroll_Lock
    expect_slot 1 "/opt/voice-input.sh toggle" "<Control><Shift>equal"
}

start "empty list: registers with the default key"
run
expect_list "[0]"
expect_slot 0 "$TOGGLE" "<Control><Alt>e"
pass

start "rerun after a new registration writes nothing"
run
rm "$STORE/writes"
run
no_writes
expect_list "[0]"
pass

start "occupied slots: appends without changing the others"
others
list 1 0
run
expect_list "[1, 0, 2]"
expect_others
expect_slot 2 "$TOGGLE" "<Control><Alt>e"
pass

start "already registered in a non-contiguous slot: keeps its key"
others
slot 100 "Espanso Toggle" "$TOGGLE" F9
list 100 1 0
run
no_writes
expect_list "[100, 1, 0]"
expect_others
expect_slot 100 "$TOGGLE" F9
pass

start "unlisted espanso slot: listed again with its key"
others
slot 100 "Espanso Toggle" "$TOGGLE" F9
list 1 0
run
expect_list "[1, 0, 100]"
expect_others
expect_slot 100 "$TOGGLE" F9
pass

start "unlisted espanso slot above an empty slot: listed again with its key"
slot 2 "Espanso Toggle" "$TOGGLE" F9
run
expect_list "[2]"
expect_slot 2 "$TOGGLE" F9
[ ! -e "$STORE/custom0.command" ] || fail "a second slot was registered"
pass

start "unlisted slot of another shortcut: not reused"
others
list 1
run
expect_list "[1, 2]"
expect_others
expect_slot 2 "$TOGGLE" "<Control><Alt>e"
pass

start "slots 0 to 100 all used: registers in the next one"
for n in $(seq 0 100); do slot "$n" other /opt/other F1; done
run
expect_list "[101]"
expect_slot 101 "$TOGGLE" "<Control><Alt>e"
pass

for failing in all command binding; do
    start "unreadable settings ($failing): fails without writing"
    others
    list 1 0
    if GSETTINGS_FAIL="$failing" "$SCRIPT" > "$STORE/out" 2>&1; then fail "script succeeded"; fi
    no_writes
    expect_list "[1, 0]"
    pass
done

echo "Espanso shortcut tests passed"
