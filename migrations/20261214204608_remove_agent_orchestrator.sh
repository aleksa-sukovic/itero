#!/bin/bash
set -e

ITERO_PATH="${ITERO_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
source "$ITERO_PATH/lib/helpers.sh"

if ! is_linux; then
    exit 0
fi

if package_exists agent-orchestrator; then
    log_info "Removing Agent Orchestrator..."
    sudo dnf remove -y --no-autoremove agent-orchestrator
    log_ok "Removed Agent Orchestrator"
fi

ao_link="$HOME/.local/bin/ao"
if [ -L "$ao_link" ] && [ "$(readlink "$ao_link")" = "/usr/lib/agent-orchestrator/resources/daemon/ao" ]; then
    rm "$ao_link"
fi

autostart_link="$HOME/.config/autostart/agent-orchestrator.desktop"
if [ -L "$autostart_link" ] && [ "$(readlink "$autostart_link")" = "/usr/share/applications/agent-orchestrator.desktop" ]; then
    rm "$autostart_link"
fi
