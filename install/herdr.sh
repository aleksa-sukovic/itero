# Download and run an official Herdr installer.
install_herdr() {
    local name="$1"
    local url="$2"
    local installer

    log_info "Installing $name..."

    installer="$(mktemp)" || return 1
    if ! curl -fsSL "$url" -o "$installer"; then
        rm -f "$installer"
        log_warn "Failed to download the $name installer"
        return 1
    fi

    if ! sh "$installer"; then
        rm -f "$installer"
        log_warn "Failed to install $name"
        return 1
    fi

    rm -f "$installer"
}

if ! command_exists herdr || should_update; then
    HERDR_INSTALL_DIR="$HOME/.local/bin" install_herdr "Herdr" "https://herdr.dev/install.sh" || return 1
fi

PATH="$HOME/.local/bin:$PATH"

link_file "$ITERO_CONFIG/herdr/config.toml" "$HOME/.config/herdr/config.toml" || return 1

mkdir -p "${CODEX_HOME:-$HOME/.codex}" "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}" || return 1

# Refresh the integrations bundled with the installed Herdr release
herdr integration install codex || return 1
herdr integration install pi || return 1

if is_linux && { ! command_exists herdr-app || should_update; }; then
    install_herdr "Herdr Desktop" "https://releases.herdr.dev/app/install.sh" || return 1
fi
