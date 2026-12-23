#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGETS=()
INSTALL_DEPS=true
AUTO_YES=false

usage() {
    cat <<EOF
Usage: $0 [TARGETS...] [--no-deps] [-y|--yes] [-h|--help]

Group targets (default: --all):
  --all        Install everything (terminal + plasma + vesktop + firefox)
  --terminal   Install all terminal & CLI dotfiles
  --plasma     Install Plasma 6 widgets, theme override, bin/ & KWin/KRunner tweaks

Directory / component targets (combinable):
  --bat        bat config (bat/)
  --bin        helper scripts (bin/)
  --fastfetch  fastfetch config, presets & logos (fastfetch/)
  --konsole    Konsole pure-black profile (konsole/)
  --micro      micro editor settings & colorscheme (micro/)
  --yazi       yazi config & keymap (yazi/)
  --bash       .bashrc, .inputrc & .editorconfig
  --git        .gitconfig, .gitconfig.local migration & .gitattributes
  --starship   starship.toml prompt config
  --vesktop    Dracula Black theme for Vesktop/Vencord (vesktop/)
  --firefox    startpage, new-tab CSS & homepage for the default Firefox profile (firefox/)

Options:
  --no-deps    Skip installing missing packages
  -y, --yes    Auto-confirm package installation
  -h, --help   Show this help message
EOF
}

add_target() {
    local t="$1"
    local existing
    for existing in "${TARGETS[@]}"; do
        [ "$existing" = "$t" ] && return 0
    done
    TARGETS+=("$t")
}

for raw_arg in "$@"; do
    arg="${raw_arg%/}"
    case "$arg" in
        --all)
            add_target bash
            add_target git
            add_target starship
            add_target bat
            add_target fastfetch
            add_target micro
            add_target yazi
            add_target konsole
            add_target plasma
            add_target vesktop
            add_target firefox
            ;;
        --terminal)
            add_target bash
            add_target git
            add_target starship
            add_target bat
            add_target fastfetch
            add_target micro
            add_target yazi
            add_target konsole
            ;;
        --plasma|--bat|--bin|--fastfetch|--konsole|--micro|--yazi|--bash|--git|--starship|--vesktop|--firefox)
            add_target "${arg#--}"
            ;;
        --no-deps) INSTALL_DEPS=false ;;
        -y|--yes) AUTO_YES=true ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $raw_arg"
            echo
            usage
            exit 1
            ;;
    esac
done

if [ "${#TARGETS[@]}" -eq 0 ]; then
    TARGETS=(bash git starship bat fastfetch micro yazi konsole plasma vesktop firefox)
fi

install_deps() {
    local pkgs=()
    local want_yazi=false
    local t

    add_pkg() {
        local p="$1"
        local existing
        for existing in "${pkgs[@]}"; do
            [ "$existing" = "$p" ] && return 0
        done
        pkgs+=("$p")
    }

    for t in "${TARGETS[@]}"; do
        case "$t" in
            bash)
                for p in fzf zoxide eza unrar 7zip zstd unzip zip curl dos2unix; do
                    add_pkg "$p"
                done
                ;;
            git)       add_pkg git-delta ;;
            starship)  add_pkg starship ;;
            bat)       add_pkg bat ;;
            fastfetch) add_pkg fastfetch ;;
            micro)     add_pkg micro ;;
            yazi)
                add_pkg unzip
                add_pkg curl
                want_yazi=true
                ;;
        esac
    done

    if [ "${#pkgs[@]}" -eq 0 ] && ! $want_yazi; then
        return
    fi

    if ! command -v apt-get >/dev/null 2>&1; then
        echo "==> Non-apt system detected; skipping automatic package check."
        return
    fi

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

    if $want_yazi; then
        if command -v yazi >/dev/null 2>&1 || [ -x "$HOME/.local/bin/yazi" ]; then
            installed+=("yazi")
        else
            need_yazi=true
        fi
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

install_bash() {
    echo "==> Installing .bashrc, .inputrc & .editorconfig (backing up existing .bashrc to ~/.bashrc.bak)..."
    [ -f "$HOME/.bashrc" ] && cp "$HOME/.bashrc" "$HOME/.bashrc.bak"
    cp "$SCRIPT_DIR/.bashrc" "$HOME/.bashrc"
    cp "$SCRIPT_DIR/.inputrc" "$HOME/.inputrc"
    cp "$SCRIPT_DIR/.editorconfig" "$HOME/.editorconfig"
}

install_git() {
    echo "==> Installing .gitconfig & .gitattributes..."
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
}

install_starship() {
    echo "==> Installing starship.toml..."
    mkdir -p "$HOME/.config"
    cp "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml"
}

install_bat() {
    echo "==> Installing bat config..."
    mkdir -p "$HOME/.config/bat" "$HOME/.local/bin"
    cp "$SCRIPT_DIR/bat/config" "$HOME/.config/bat/config"
    if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
        ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
    fi
}

install_fastfetch() {
    echo "==> Installing fastfetch presets & logos..."
    mkdir -p "$HOME/.config/fastfetch/logos" "$HOME/.config/fastfetch/presets"
    cp "$SCRIPT_DIR/fastfetch/logos/"*.txt "$HOME/.config/fastfetch/logos/"
    cp "$SCRIPT_DIR/fastfetch/presets/"*.jsonc "$HOME/.config/fastfetch/presets/"
    cp "$SCRIPT_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
    sed -i "s|~/|$HOME/|g" "$HOME/.config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/presets/"*.jsonc
}

install_micro() {
    echo "==> Installing micro config & colorscheme..."
    mkdir -p "$HOME/.config/micro/colorschemes"
    cp "$SCRIPT_DIR/micro/settings.json" "$HOME/.config/micro/settings.json"
    cp "$SCRIPT_DIR/micro/colorschemes/transparent.micro" "$HOME/.config/micro/colorschemes/transparent.micro"
}

install_yazi() {
    echo "==> Installing yazi config..."
    mkdir -p "$HOME/.config/yazi"
    cp "$SCRIPT_DIR/yazi/yazi.toml" "$HOME/.config/yazi/yazi.toml"
    cp "$SCRIPT_DIR/yazi/keymap.toml" "$HOME/.config/yazi/keymap.toml"
}

install_konsole() {
    echo "==> Installing Konsole pure-black profile..."
    mkdir -p "$HOME/.local/share/konsole"
    cp "$SCRIPT_DIR/konsole/Black.profile" "$HOME/.local/share/konsole/Black.profile"
    cp "$SCRIPT_DIR/konsole/PureBlackFrosted.colorscheme" "$HOME/.local/share/konsole/PureBlackFrosted.colorscheme"
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "Black.profile"
    fi
}

install_bin() {
    echo "==> Installing helper scripts into ~/.local/bin..."
    mkdir -p "$HOME/.local/bin"
    cp "$SCRIPT_DIR/bin/power-breakdown.py" "$HOME/.local/bin/power-breakdown.py"
    chmod +x "$HOME/.local/bin/power-breakdown.py"
}

install_plasma() {
    install_bin
    echo "==> Installing Plasma 6 widgets..."
    mkdir -p "$HOME/.local/share/plasma/plasmoids"

    for p in dev.curxxed.cpufanmonitor dev.curxxed.netspeed dev.curxxed.powermonitor dev.curxxed.monoclock; do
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

    mkdir -p "$HOME/.local/share/icons/custom"
    cp "$SCRIPT_DIR/plasma/icons/mono-launcher.svg" "$HOME/.local/share/icons/custom/mono-launcher.svg"
    command -v plasma-apply-colorscheme >/dev/null 2>&1 && plasma-apply-colorscheme --accent-color "#d6acff" || true

    echo "==> Installing Kate Dracula syntax theme..."
    mkdir -p "$HOME/.local/share/org.kde.syntax-highlighting/themes"
    cp "$SCRIPT_DIR/kate/Dracula Black.theme" "$HOME/.local/share/org.kde.syntax-highlighting/themes/Dracula Black.theme"

    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file katerc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" false
        kwriteconfig6 --file katerc --group "KTextEditor Renderer" --key "Color Theme" "Dracula Black"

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

install_vesktop() {
    echo "==> Installing Dracula Black theme for Vesktop/Vencord..."
    local dir found=false
    for dir in \
        "$HOME/.config/vesktop" \
        "$HOME/.var/app/dev.vencord.Vesktop/config/vesktop" \
        "$HOME/.config/Vencord"; do
        [ -d "$dir" ] || continue
        found=true
        mkdir -p "$dir/themes"
        cp "$SCRIPT_DIR/vesktop/dracula-black.theme.css" "$dir/themes/dracula-black.theme.css"
        echo "  Installed to $dir/themes"
    done
    if $found; then
        echo "  [!] Note: Enable it in Discord under Settings > Vencord > Themes"
    else
        echo "  Vesktop/Vencord not found (launch it once first); skipping."
    fi
}

# Print the default profile directory for a Firefox root containing profiles.ini.
# Prefers the per-install default ([Install...]), then Default=1, then the first profile.
firefox_default_profile() {
    local root="$1" path
    path="$(awk '
        { sub(/\r$/, "") }
        /^\[/ { sec = $0; next }
        { key = $0; sub(/=.*/, "", key); val = $0; sub(/^[^=]*=/, "", val) }
        sec ~ /^\[Install/ && key == "Default" && inst == "" { inst = val }
        sec ~ /^\[Profile/ && key == "Path" { path[sec] = val; if (first == "") first = val }
        sec ~ /^\[Profile/ && key == "Default" && val == "1" { def = sec }
        END { print (inst != "" ? inst : (def != "" ? path[def] : first)) }
    ' "$root/profiles.ini")"
    [ -n "$path" ] || return 0
    case "$path" in
        /*) echo "$path" ;;
        *)  echo "$root/$path" ;;
    esac
}

install_firefox_profile() {
    local profile="$1" chrome="$1/chrome"
    local f name first="" js="const walls = ["
    mkdir -p "$chrome/wallpapers"

    if [ -f "$chrome/userContent.css" ] && ! cmp -s "$SCRIPT_DIR/firefox/userContent.css" "$chrome/userContent.css"; then
        cp "$chrome/userContent.css" "$chrome/userContent.css.bak"
    fi
    cp "$SCRIPT_DIR/firefox/userContent.css" "$chrome/userContent.css"
    cp "$SCRIPT_DIR/firefox/startpage.html" "$chrome/startpage.html"

    # The startpage can't list a directory itself, so generate its wallpaper list
    for f in "$chrome/wallpapers/"*.{jpg,jpeg,png,webp}; do
        [ -f "$f" ] || continue
        name="$(basename "$f")"
        [ -n "$first" ] || first="$name"
        name="${name//\\/\\\\}"
        js+="\"${name//\"/\\\"}\", "
    done
    echo "${js%, }];" > "$chrome/wallpapers.js"
    # "active" is the new-tab wallpaper (rotated by ffwall)
    if [ -n "$first" ] && [ ! -e "$chrome/wallpapers/active" ]; then
        ln -sfn "$first" "$chrome/wallpapers/active"
    fi

    # Update only our two prefs, keeping anything else in user.js
    local prefs="" url="file://${chrome// /%20}/startpage.html"
    if [ -f "$profile/user.js" ]; then
        cp "$profile/user.js" "$profile/user.js.bak"
        prefs="$(grep -vE '^[[:space:]]*user_pref\("(toolkit\.legacyUserProfileCustomizations\.stylesheets|browser\.startup\.homepage)"' "$profile/user.js" || true)"
    fi
    {
        [ -z "$prefs" ] || printf '%s\n' "$prefs"
        echo 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
        echo "user_pref(\"browser.startup.homepage\", \"$url\");"
    } > "$profile/user.js"

    echo "  Installed to $profile"
    [ -n "$first" ] || echo "  [!] Note: No wallpapers found. Add images to $chrome/wallpapers and re-run --firefox"
}

install_firefox() {
    echo "==> Installing Firefox startpage & new-tab CSS..."
    local root profile found=false
    for root in \
        "$HOME/snap/firefox/common/.mozilla/firefox" \
        "$HOME/.var/app/org.mozilla.firefox/.mozilla/firefox" \
        "$HOME/.var/app/org.mozilla.firefox/config/mozilla/firefox" \
        "$HOME/.config/mozilla/firefox" \
        "$HOME/.mozilla/firefox"; do
        [ -f "$root/profiles.ini" ] || continue
        profile="$(firefox_default_profile "$root")"
        [ -n "$profile" ] && [ -d "$profile" ] || continue
        found=true
        install_firefox_profile "$profile"
    done
    if $found; then
        echo "  [!] Note: Restart Firefox to apply"
    else
        echo "  No Firefox profile found (launch it once first); skipping."
    fi
}

$INSTALL_DEPS && install_deps

for target in "${TARGETS[@]}"; do
    "install_${target}"
done

echo "Done! Installed: ${TARGETS[*]}"
