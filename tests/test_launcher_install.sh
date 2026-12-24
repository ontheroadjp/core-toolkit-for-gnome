#!/bin/bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT

fail() { echo "FAIL  $1" >&2; exit 1; }

# A space in HOME checks that the launchers quote their paths.
export HOME="$TEST_DIR/home dir"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
ICON="$HOME/.local/share/icons/hicolor/scalable/apps/youtube-cdp.svg"
LAUNCH_LOG="$TEST_DIR/launch.log"
export LAUNCH_LOG
mkdir -p "$HOME" "$TEST_DIR/bin"

# Stubs: Chrome counts as installed, and CDP is unreachable unless CDP_UP is set.
for name in google-chrome update-desktop-database; do
    printf '#!/bin/bash\nexit 0\n' > "$TEST_DIR/bin/$name"
done
cat > "$TEST_DIR/bin/curl" <<'STUB'
#!/bin/bash
[ -n "${CDP_UP:-}" ] || exit 7
echo '[]'
STUB
for name in sudo wget; do
    printf '#!/bin/bash\necho "unexpected: %s" >&2\nexit 1\n' "$name" > "$TEST_DIR/bin/$name"
done
chmod +x "$TEST_DIR/bin/"*
# ~/.local/bin is deliberately absent, as in the GNOME session.
export PATH="$TEST_DIR/bin:/usr/bin:/bin"

if git -C "$REPO_DIR" grep -nE '/(home|Users)/[^/[:space:]"]+' -- applications/chrome applications/youtube; then
    fail "user-specific home path found"
fi

before="$(git -C "$REPO_DIR" status --porcelain)"
for _ in 1 2; do
    bash "$REPO_DIR/applications/chrome/install.sh" >/dev/null
    bash "$REPO_DIR/applications/youtube/install.sh" >/dev/null
done
[ "$before" = "$(git -C "$REPO_DIR" status --porcelain)" ] || fail "installers modified the repository"

for path in "$BIN_DIR/google-chrome-cdp" "$BIN_DIR/youtube" \
    "$APP_DIR/google-chrome-cdp.desktop" "$APP_DIR/youtube.desktop" "$ICON"; do
    [ -f "$path" ] || fail "does not resolve to a file: $path"
done
grep -qx "Icon=$(basename "$ICON" .svg)" "$APP_DIR/youtube.desktop" || fail "icon name mismatch"

# Replace the installed links with recorders so that no browser starts.
for name in google-chrome-cdp youtube; do
    rm "$BIN_DIR/$name"
    cat > "$BIN_DIR/$name" <<'STUB'
#!/bin/bash
{ printf '%s' "$(basename "$0")"; [ $# -eq 0 ] || printf '|%s' "$@"; echo; } > "$LAUNCH_LOG"
STUB
    chmod +x "$BIN_DIR/$name"
done

expect_launch() {
    local label="$1" expected="$2"
    for _ in {1..50}; do
        [ -s "$LAUNCH_LOG" ] && break
        sleep 0.1
    done
    [ "$(cat "$LAUNCH_LOG" 2>/dev/null)" = "$expected" ] || fail "$label"
    rm -f "$LAUNCH_LOG"
    echo "PASS  $label"
}

# Undo the desktop-entry string escaping (\\ -> \) and drop the field code, then
# let a shell apply the quoting, which follows the same rules for these entries.
run_exec() {
    local line="$1"
    shift
    line="${line#Exec=}"
    line="${line//\\\\/\\}"
    bash -c "${line/ %U/ \"\$@\"}" bash "$@"
}

mapfile -t chrome_execs < <(grep '^Exec=' "$APP_DIR/google-chrome-cdp.desktop")
[ "${#chrome_execs[@]}" -eq 3 ] || fail "unexpected number of Chrome Exec entries"
# shellcheck disable=SC2016  # the URL must keep a literal $
url='https://example.com/?a=1&b=$x'
run_exec "${chrome_execs[0]}" "$url" 'https://example.com/2'
expect_launch "Chrome entry passes URLs unchanged" "google-chrome-cdp|$url|https://example.com/2"
run_exec "${chrome_execs[0]}"
expect_launch "Chrome entry works without a URL" "google-chrome-cdp"
run_exec "${chrome_execs[1]}"
expect_launch "Chrome new window action" "google-chrome-cdp"
run_exec "${chrome_execs[2]}"
expect_launch "Chrome incognito action" "google-chrome-cdp|--incognito"
run_exec "$(grep '^Exec=' "$APP_DIR/youtube.desktop")"
expect_launch "YouTube entry" "youtube"

bash "$REPO_DIR/applications/youtube/youtube"
expect_launch "youtube starts Chrome when CDP is down" "google-chrome-cdp|https://www.youtube.com/"
CDP_UP=1 bash "$REPO_DIR/applications/youtube/youtube" lo-fi music
expect_launch "youtube starts Chrome when no tab is open" \
    "google-chrome-cdp|https://www.youtube.com/results?search_query=lo-fi%20music"

if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$APP_DIR/google-chrome-cdp.desktop" "$APP_DIR/youtube.desktop" \
        || fail "desktop-file-validate"
fi

echo "Launcher installer tests passed"
