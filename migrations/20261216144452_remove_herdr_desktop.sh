#!/bin/bash
set -e

ITERO_PATH="${ITERO_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
source "$ITERO_PATH/lib/helpers.sh"

if ! is_linux; then
    exit 0
fi

app_dir="$HOME/.local/share/herdr-app"
app_link="$HOME/.local/bin/herdr-app"
if [ ! -L "$app_link" ] || [ "$(readlink "$app_link")" != "$app_dir/herdr-app" ]; then
    exit 0
fi

log_info "Removing Herdr Desktop..."
if [ -d "$app_dir" ] && [ ! -L "$app_dir" ]; then
    rm -f "$app_dir/herdr-app" "$app_dir/herdr-app.svg" "$app_dir/LICENSE" "$app_dir/THIRD-PARTY-NOTICES"
    rmdir --ignore-fail-on-non-empty "$app_dir"
fi
rm -f "$HOME/.local/share/applications/herdr-app.desktop" \
    "$HOME/.local/share/icons/hicolor/scalable/apps/herdr-app.svg" \
    "$app_link"
