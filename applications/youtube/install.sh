#!/bin/bash
set -Ceu

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"

mkdir -p "$BIN_DIR" "$APP_DIR" "$ICON_DIR"

chmod +x "${SCRIPT_DIR}/youtube"
ln -sf "${SCRIPT_DIR}/youtube" "${BIN_DIR}/youtube"
ln -sf "${SCRIPT_DIR}/youtube.desktop" "${APP_DIR}/youtube.desktop"
# Installed as a themed icon because Icon= cannot expand ~ or the clone path.
ln -sf "${SCRIPT_DIR}/../icons/youtube.svg" "${ICON_DIR}/youtube-cdp.svg"

update-desktop-database "$APP_DIR"

echo "Done: youtube installed"
exit 0
