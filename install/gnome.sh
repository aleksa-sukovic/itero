if ! is_linux; then
    return 0
fi

log_info "Setting up GNOME..."

GNOME_DISABLED_USER_SERVICES=(
    "evolution-addressbook-factory.service" # Evolution address book backend
    "evolution-alarm-notify.service" # Evolution calendar and task reminders
    "evolution-calendar-factory.service" # Evolution calendar backend
    "evolution-source-registry.service" # Evolution account and source registry
    "evolution-user-prompter.service" # Evolution account authentication prompts
    "gnome-software.service" # GNOME Software background update service
    "gvfs-goa-volume-monitor.service" # GNOME Online Accounts virtual filesystem mounts
)

GNOME_EXTENSIONS=(
    "auto-accent-colour@Wartybix"
    "gsconnect@andyholmes.github.io"
    "night-light-slider-updated@vilsbeg.codeberg.org"
    "vicinae@dagimg-dot"
)

GNOME_GTK_FLATPAKS=(
    "ca.desrt.dconf-editor"
    "com.mattjakeman.ExtensionManager"
    "io.dbeaver.DBeaverCommunity"
    "io.gitlab.news_flash.NewsFlash"
    "md.obsidian.Obsidian"
    "org.zotero.Zotero"
)

GNOME_XWAYLAND_FLATPAKS=(
    "com.calibre_ebook.calibre"
)

# Disable unused GNOME user services
for service in "${GNOME_DISABLED_USER_SERVICES[@]}"; do
    systemctl --user mask --now "$service" &>/dev/null || \
        log_warn "Failed to disable user service: $service"
done

# Set up tiling window management via Itero WM
local itero_wm_repo="git@github.com:aleksa-sukovic/itero-wm.git"
local itero_wm_dir="$HOME/.local/share/itero-sources/itero-wm"
local itero_wm_config_dir="$HOME/.config/itero-wm"
local itero_wm_schema="org.gnome.shell.extensions.itero-wm.gschema.xml"

if [[ ! -d "$itero_wm_dir" ]]; then
    git clone -b main "$itero_wm_repo" "$itero_wm_dir"
fi

cd "$itero_wm_dir"
git pull --ff-only
make
make install
rm -rf "$HOME/.local/share/itero-wm"
cd "$ITERO_PATH"
log_ok "Installed Itero WM from fork"

# Install system-wide schemas for dconf settings to work
sudo cp "$itero_wm_dir/schemas/$itero_wm_schema" \
    /usr/share/glib-2.0/schemas/
sudo glib-compile-schemas /usr/share/glib-2.0/schemas/

rm -f "$itero_wm_config_dir/config.json"
link_file "$ITERO_CONFIG/gnome/itero-wm.json" "$itero_wm_config_dir/config.json"

# Install an extension without invoking GNOME Shell's confirmation dialog
install_gnome_extension() {
    local uuid="$1"
    local shell_version
    local archive
    local status
    local download_url

    shell_version="$(gnome-shell --version 2>/dev/null | awk '{print $NF}')"
    [[ -n "$shell_version" ]] || return 1

    archive="$(mktemp --suffix=.shell-extension.zip)" || return 1
    download_url="https://extensions.gnome.org/download-extension/${uuid}.shell-extension.zip?shell_version=${shell_version}"

    curl --fail --silent --show-error --location \
        "$download_url" \
        -o "$archive" || {
        rm -f "$archive"
        return 1
    }

    gnome-extensions install --force "$archive"
    status=$?

    rm -f "$archive"
    return "$status"
}

# Install extensions that are not yet installed
for ext in "${GNOME_EXTENSIONS[@]}"; do
    if ! gnome-extensions info "$ext" &>/dev/null; then
        if install_gnome_extension "$ext"; then
            log_ok "Installed extension: $ext"
        else
            log_warn "Failed to install $ext (install manually via Extension Manager)"
        fi
    fi
done

# Setup autostart
mkdir -p "$HOME/.config/autostart"
link_file "/usr/share/applications/vicinae.desktop" "$HOME/.config/autostart/vicinae.desktop"

# Load dconf settings
local dconf_file="$ITERO_CONFIG/gnome/dconf.ini"
if [[ -f "$dconf_file" ]]; then
    if file_has_changed "$dconf_file" || should_update; then
        dconf load / < "$dconf_file"
        log_ok "Loaded GNOME dconf settings"
    fi
fi

# Recompile templates now that GNOME settings are available
compile_theme_templates "$ITERO_PATH/themes/$current" "$accent_name" "$ITERO_CONFIG" || return 1

# Apply GTK styles
local gtk_css="$ITERO_CONFIG/gnome/gtk.css"
link_file "$gtk_css" "$HOME/.config/gtk-3.0/gtk.css"
link_file "$gtk_css" "$HOME/.config/gtk-4.0/gtk.css"

if command_exists flatpak; then
    for app in "${GNOME_GTK_FLATPAKS[@]}"; do
        flatpak info "$app" &>/dev/null || continue

        # N.B. Expose the shared stylesheet to the Flatpak sandbox
        flatpak override --user --filesystem="$gtk_css:ro" "$app"
        link_file "$gtk_css" "$HOME/.var/app/$app/config/gtk-3.0/gtk.css"
        link_file "$gtk_css" "$HOME/.var/app/$app/config/gtk-4.0/gtk.css"
    done

    for app in "${GNOME_XWAYLAND_FLATPAKS[@]}"; do
        flatpak info "$app" &>/dev/null || continue

        # N.B. Use XWayland because Qt's Wayland decorations have a fixed corner radius
        flatpak override --user --socket=x11 --env=QT_QPA_PLATFORM=xcb "$app"
    done
fi

log_ok "GNOME setup complete"
