#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="--all"
INSTALL_DEPS=true
AUTO_YES=false

for arg in "$@"; do
    case "$arg" in
        --all|--terminal|--plasma) MODE="$arg" ;;
        --no-deps) INSTALL_DEPS=false ;;
        -y|--yes) AUTO_YES=true ;;
        -h|--help)
            echo "Usage: $0 [--all | --terminal | --plasma] [--no-deps] [-y|--yes]"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Usage: $0 [--all | --terminal | --plasma] [--no-deps] [-y|--yes]"
            exit 1
            ;;
    esac
done

install_deps() {
    if ! command -v apt-get >/dev/null 2>&1; then
        echo "==> Non-apt system detected; skipping automatic package check."
        return
    fi

    local pkgs=(fastfetch micro fzf zoxide eza bat git-delta starship unrar 7zip zstd unzip zip curl dos2unix)
    local installed=()
    local missing=()
    local need_yazi=false

    for pkg in "${pkgs[@]}"; do
        if dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
            installed+=("$pkg")
        else
            missing+=("$pkg")
        fi
    done

    if command -v yazi >/dev/null 2>&1 || [ -x "$HOME/.local/bin/yazi" ]; then
        installed+=("yazi")
    else
        need_yazi=true
    fi

    echo "==> Dependency check:"
    if [ "${#installed[@]}" -gt 0 ]; then
        echo "  Already installed: ${installed[*]}"
    fi

    local all_missing=("${missing[@]}")
    $need_yazi && all_missing+=("yazi")

    if [ "${#all_missing[@]}" -eq 0 ]; then
        echo "  All dependencies are already installed!"
    else
        echo "  Missing packages : ${all_missing[*]}"
        local proceed=true
        if ! $AUTO_YES; then
            read -r -p "Install missing packages? [Y/n] " reply
            case "${reply:-Y}" in
                [Yy]|[Yy][Ee][Ss]) proceed=true ;;
                *) proceed=false ;;
            esac
        fi

        if $proceed; then
            if [ "${#missing[@]}" -gt 0 ]; then
                echo "==> Installing via apt: ${missing[*]}"
                sudo apt-get update -qq
                sudo apt-get install -y -qq "${missing[@]}"
            fi

            if $need_yazi; then
                echo "==> Installing yazi from GitHub releases..."
                mkdir -p "$HOME/.local/bin"
                local tmpdir
                tmpdir="$(mktemp -d)"
                if command -v gh >/dev/null 2>&1; then
                    gh release download --repo sxyazi/yazi -p 'yazi-x86_64-unknown-linux-gnu.zip' -D "$tmpdir"
                else
                    local url
                    url="$(curl -fsSL https://api.github.com/repos/sxyazi/yazi/releases/latest | grep -oE 'https://[^"]+yazi-x86_64-unknown-linux-gnu\.zip' | head -n1)"
                    curl -fsSL "$url" -o "$tmpdir/yazi-x86_64-unknown-linux-gnu.zip"
                fi
                unzip -q "$tmpdir/yazi-x86_64-unknown-linux-gnu.zip" -d "$tmpdir"
                install -m 755 "$tmpdir"/yazi-x86_64-unknown-linux-gnu/yazi "$HOME/.local/bin/yazi"
                install -m 755 "$tmpdir"/yazi-x86_64-unknown-linux-gnu/ya "$HOME/.local/bin/ya"
                rm -rf "$tmpdir"
            fi
        else
            echo "==> Skipping missing package installation."
        fi
    fi

    mkdir -p "$HOME/.local/bin"
    if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
        ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
    fi
}

install_terminal() {
    $INSTALL_DEPS && install_deps

    echo "==> Installing .bashrc (backing up existing to ~/.bashrc.bak)..."
    [ -f "$HOME/.bashrc" ] && cp "$HOME/.bashrc" "$HOME/.bashrc.bak"
    cp "$SCRIPT_DIR/.bashrc" "$HOME/.bashrc"

    echo "==> Installing .inputrc, .gitconfig, bat & starship configs..."
    cp "$SCRIPT_DIR/.inputrc" "$HOME/.inputrc"
    # Preserve existing git identity into ~/.gitconfig.local before installing shared .gitconfig
    if [ ! -f "$HOME/.gitconfig.local" ]; then
        local existing_name="" existing_email=""
        if command -v git >/dev/null 2>&1; then
            existing_name="$(git config --global user.name 2>/dev/null || true)"
            existing_email="$(git config --global user.email 2>/dev/null || true)"
        fi
        if [ -n "$existing_name" ] || [ -n "$existing_email" ]; then
            {
                echo "[user]"
                [ -n "$existing_name" ] && echo "	name = $existing_name"
                [ -n "$existing_email" ] && echo "	email = $existing_email"
            } > "$HOME/.gitconfig.local"
            echo "  [!] Note: Migrated your existing git identity into ~/.gitconfig.local"
        else
            cat << "GITLOCAL" > "$HOME/.gitconfig.local"
# Local git identity & credentials (included by ~/.gitconfig, not tracked in dotfiles)
[user]
	# name = Your Name
	# email = you@example.com
GITLOCAL
            echo "  [!] Alert: Created ~/.gitconfig.local — edit it to set your git user.name and user.email!"
        fi
    else
        echo "  Keeping existing ~/.gitconfig.local"
    fi

    [ -f "$HOME/.gitconfig" ] && cp "$HOME/.gitconfig" "$HOME/.gitconfig.bak"
    cp "$SCRIPT_DIR/.gitconfig" "$HOME/.gitconfig"
    cp "$SCRIPT_DIR/.gitattributes" "$HOME/.gitattributes"
    cp "$SCRIPT_DIR/.editorconfig" "$HOME/.editorconfig"
    mkdir -p "$HOME/.config/bat"
    cp "$SCRIPT_DIR/bat/config" "$HOME/.config/bat/config"
    cp "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml"

    echo "==> Installing fastfetch presets & logos..."
    mkdir -p "$HOME/.config/fastfetch/logos" "$HOME/.config/fastfetch/presets"
    cp "$SCRIPT_DIR/fastfetch/logos/"*.txt "$HOME/.config/fastfetch/logos/"
    cp "$SCRIPT_DIR/fastfetch/presets/"*.jsonc "$HOME/.config/fastfetch/presets/"
    cp "$SCRIPT_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
    sed -i "s|~/|$HOME/|g" "$HOME/.config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/presets/"*.jsonc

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

    for p in dev.curxxed.cpufanmonitor dev.curxxed.netspeed dev.curxxed.powermonitor; do
        rm -rf "$HOME/.local/share/plasma/plasmoids/$p"
        cp -a "$SCRIPT_DIR/plasma/plasmoids/$p" "$HOME/.local/share/plasma/plasmoids/$p"
    done
    sed -i "s|__HOME__|$HOME|g" "$HOME/.local/share/plasma/plasmoids/dev.curxxed.powermonitor/contents/ui/main.qml"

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
esac

echo "Done! Run 'source ~/.bashrc' and restart plasmashell (or re-login) to apply Plasma changes."
