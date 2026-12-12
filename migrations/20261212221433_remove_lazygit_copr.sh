#!/bin/bash
set -e

ITERO_PATH="${ITERO_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
source "$ITERO_PATH/lib/helpers.sh"

if is_linux && [ -f "/etc/yum.repos.d/_copr:copr.fedorainfracloud.org:dejan:lazygit.repo" ]; then
    sudo dnf copr remove -y dejan/lazygit
    log_ok "Removed dejan/lazygit repository"
fi
