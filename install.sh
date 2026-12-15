#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="${1:---all}"

install_terminal() {
    echo "==> Installing .bashrc (backing up existing to ~/.bashrc.bak)..."
    [ -f "$HOME/.bashrc" ] && cp "$HOME/.bashrc" "$HOME/.bashrc.bak"
    cp "$SCRIPT_DIR/.bashrc" "$HOME/.bashrc"

    echo "==> Installing fastfetch presets & logos..."
    mkdir -p "$HOME/.config/fastfetch/logos" "$HOME/.config/fastfetch/presets"
    cp "$SCRIPT_DIR/fastfetch/logos/"*.txt "$HOME/.config/fastfetch/logos/"
    cp "$SCRIPT_DIR/fastfetch/presets/"*.jsonc "$HOME/.config/fastfetch/presets/"
    cp "$SCRIPT_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
    sed -i "s|~/|$HOME/|g" "$HOME/.config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/presets/"*.jsonc

    echo "==> Installing .inputrc, .gitconfig, bat & starship configs..."
    cp "$SCRIPT_DIR/.inputrc" "$HOME/.inputrc"
    [ -f "$HOME/.gitconfig" ] && cp "$HOME/.gitconfig" "$HOME/.gitconfig.bak"
    cp "$SCRIPT_DIR/.gitconfig" "$HOME/.gitconfig"
    mkdir -p "$HOME/.config/bat"
    cp "$SCRIPT_DIR/bat/config" "$HOME/.config/bat/config"
    cp "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml"

    echo "==> Installing micro & yazi configs..."
    mkdir -p "$HOME/.config/micro/colorschemes" "$HOME/.config/yazi"
    cp "$SCRIPT_DIR/micro/settings.json" "$HOME/.config/micro/settings.json"
    cp "$SCRIPT_DIR/micro/colorschemes/transparent.micro" "$HOME/.config/micro/colorschemes/transparent.micro"
    cp "$SCRIPT_DIR/yazi/yazi.toml" "$HOME/.config/yazi/yazi.toml"
    cp "$SCRIPT_DIR/yazi/keymap.toml" "$HOME/.config/yazi/keymap.toml"

    echo "==> Installing Konsole pure-black profile..."
    mkdir -p "$HOME/.local/share/konsole"
    cp "$SCRIPT_DIR/konsole/Black.profile" "$HOME/.local/share/konsole/Black.profile"
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "Black.profile"
    fi
}

install_plasma() {
    echo "==> Installing Plasma 6 widgets & power breakdown helper..."
    mkdir -p "$HOME/.local/bin" "$HOME/.local/share/plasma/plasmoids"
    cp "$SCRIPT_DIR/bin/power-breakdown.py" "$HOME/.local/bin/power-breakdown.py"
    chmod +x "$HOME/.local/bin/power-breakdown.py"

    for p in org.local.cpufanmonitor org.local.netspeed org.local.powermonitor; do
        rm -rf "$HOME/.local/share/plasma/plasmoids/$p"
        cp -a "$SCRIPT_DIR/plasma/plasmoids/$p" "$HOME/.local/share/plasma/plasmoids/$p"
    done
    sed -i "s|__HOME__|$HOME|g" "$HOME/.local/share/plasma/plasmoids/org.local.powermonitor/contents/ui/main.qml"

    # Apply frosted-glass top bar override if WhiteSurLiquid-dark is installed
    if [ -d "$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-dark" ]; then
        echo "==> Creating WhiteSurLiquid-Aero theme from WhiteSurLiquid-dark..."
        rm -rf "$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-Aero"
        cp -a "$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-dark" "$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-Aero"
        cp "$SCRIPT_DIR/plasma/theme-override/panel-background.svgz" "$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-Aero/widgets/panel-background.svgz"
        command -v plasma-apply-desktoptheme >/dev/null 2>&1 && plasma-apply-desktoptheme WhiteSurLiquid-Aero || true
    fi

    if command -v kwriteconfig6 >/dev/null 2>&1; then
        echo "==> Applying KWin smoothness & Spotlight KRunner settings..."
        kwriteconfig6 --file kwinrc --group Plugins --key glideEnabled true
        kwriteconfig6 --file kwinrc --group Effect-glide --key Duration 180
        kwriteconfig6 --file kwinrc --group Effect-translucency --key MoveResize 85
        kwriteconfig6 --file kwinrc --group Effect-magiclamp --key AnimationDuration 220
        kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 0.8

        kwriteconfig6 --file krunnerrc --group General --key FreeFloating true
        kwriteconfig6 --file krunnerrc --group General --key RetainPriorSearch false
        kwriteconfig6 --file krunnerrc --group General --key historyBehavior CompletionSuggestion
        for plug in calculator unitconverter krunner_dictionary krunner_services krunner_recentdocuments krunner_placesrunner krunner_systemsettings krunner_shell krunner_powerdevil krunner_sessions; do
            kwriteconfig6 --file krunnerrc --group Plugins --key "${plug}Enabled" true
        done
    fi
}

case "$MODE" in
    --terminal) install_terminal ;;
    --plasma)   install_plasma ;;
    --all)      install_terminal; install_plasma ;;
    *)
        echo "Usage: $0 [--all | --terminal | --plasma]"
        exit 1
        ;;
esac

echo "Done! Run 'source ~/.bashrc' and restart plasmashell (or re-login) to apply Plasma changes."
