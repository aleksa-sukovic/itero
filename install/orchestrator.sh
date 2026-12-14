if ! is_linux || [ "$(uname -m)" != "x86_64" ]; then
    log_warn "Orchestrator requires Linux x86_64 in Itero"
    return 0
fi

local version="$ITERO_APP_VERSION_ORCHESTRATOR"

if [ "$(rpm -q --qf "%{VERSION}" agent-orchestrator)" != "$version" ]; then
    log_info "Installing Agent Orchestrator $version..."
    local url="https://github.com/OrchestratorInc/agent-orchestrator/releases/download/v$version/agent-orchestrator-linux-x64.rpm"
    sudo dnf install -y "$url" || return 1
fi

link_file "/usr/lib/agent-orchestrator/resources/daemon/ao" "$HOME/.local/bin/ao" || return 1
link_file "/usr/share/applications/agent-orchestrator.desktop" "$HOME/.config/autostart/agent-orchestrator.desktop" || return 1
