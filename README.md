# dotfiles

Personal Linux / KDE Plasma 6 dotfiles: `.bashrc` (purple `#d6acff` prompt), 11 colored Unicode Braille `fastfetch` character presets, pure-black Konsole profile, custom Plasma 6 top-bar & desktop widgets, frosted-glass panel override, KWin smoothness settings, Spotlight-style KRunner, pure-black Dracula themes for Kate & Vesktop, and a Vocaloid Firefox startpage.

## What's Inside

### Terminal & Fastfetch
- **`.bashrc`** — `#d6acff` purple `user@host` prompt, case-insensitive Tab completion, `y` (Yazi cd-on-exit), `EDITOR=micro`, `eza` / `bat` / `fzf` / `zoxide` integration, `mkcd` & `extract` helpers, + `fastfetch` character switcher with a random greeting in new terminals
- **`.inputrc`** — single-Tab colored completion, prefix history search with Up/Down, and Ctrl+Left/Right word movement
- **`starship.toml`** — single-line `#d6acff` prompt with git branch/status & command duration
- **`.gitconfig`** — `delta` diffs (Dracula), `git lg` / `st` / `undo` aliases; identity stays in untracked `~/.gitconfig.local`
- **`bat/`** — Dracula syntax theme, also used for `cat` & man pages
- **`micro/`** — transparent Dracula/purple theme (`transparent.micro`) & settings
- **`yazi/`** — hidden files enabled & opens text files directly in `micro`
- **`konsole/`** — default `Black.profile` + `PureBlackFrosted` colorscheme (`#000000` at `88%` opacity with blur)
- **`fastfetch/`** — 11 colored 24-row Unicode Braille presets:
  - `fastfetch teto` · `miku` · `reze` · `kurumi`
  - `fastfetch power` · `sukuna` · `gojo` · `nobara`
  - `fastfetch trish` · `jolyne` · `hirose` (`yasuho`) · `random`

### KDE Plasma 6 Widgets & Tweaks
- **`plasma/plasmoids/dev.curxxed.cpufanmonitor`** — Live CPU temp, fan RPM (`Not Spinning` at 0 RPM + vsync RPM-proportional spinning fan icon), and NVMe temps popup
- **`plasma/plasmoids/dev.curxxed.netspeed`** — Live download/upload speed + session totals popup
- **`plasma/plasmoids/dev.curxxed.powermonitor`** + **`bin/power-breakdown.py`** — Real-time battery power draw (Watts) + Intel RAPL hardware & top-process wattage breakdown popup
- **`plasma/plasmoids/dev.curxxed.monoclock`** — Minimalist monochrome desktop clock & date with media controls
- **`plasma/icons/mono-launcher.svg`** — Monochrome app launcher icon
- **`plasma/theme-override/panel-background.svgz`** — Custom flat frosted-glass top bar override
- **KWin & KRunner** — `glide` (`180ms`), drag/resize `translucency` (`85%`), `magiclamp` (`220ms`), `AnimationDurationFactor=0.8`, and centered floating Spotlight KRunner
- **`#d6acff` accent** — Applied system-wide with `plasma-apply-colorscheme`

### App Themes
- **`kate/Dracula Black.theme`** — Dracula syntax theme on pure `#000000` (`--plasma`)
- **`vesktop/dracula-black.theme.css`** — Pitch-black Vencord/Vesktop theme with `#d6acff` accents (`--vesktop`)
- **`firefox/startpage.html`** — Clock, search & quick links over random Vocaloid wallpapers (`--firefox`)
- **`firefox/userContent.css`** — Static Vocaloid new-tab page with frosted-glass search & tiles (pure CSS, `--firefox`)

> `--firefox` finds your default profile (snap, Flatpak, or native) and sets the startpage as your homepage. Wallpapers aren't included: add images to `chrome/wallpapers/` in your profile, then re-run it.

## Install
```bash
git clone https://github.com/curxxed-mc/dotfiles.git
cd dotfiles
./install.sh                          # Everything (terminal, Plasma, Vesktop & Firefox)
./install.sh --terminal               # Terminal, fastfetch & Konsole only
./install.sh --plasma                 # Plasma widgets, theme override & KWin/KRunner only
./install.sh --fastfetch --yazi       # Specific directories/components only (combinable)
./install.sh --help                   # List all --<dir> targets and options
```

## Fastfetch Previews

| `fastfetch teto` | `fastfetch miku` |
| :---: | :---: |
| ![teto](fastfetch/previews/teto.png) | ![miku](fastfetch/previews/miku.png) |

| `fastfetch reze` | `fastfetch kurumi` |
| :---: | :---: |
| ![reze](fastfetch/previews/reze.png) | ![kurumi](fastfetch/previews/kurumi.png) |

| `fastfetch power` | `fastfetch sukuna` |
| :---: | :---: |
| ![power](fastfetch/previews/power.png) | ![sukuna](fastfetch/previews/sukuna.png) |

| `fastfetch gojo` | `fastfetch nobara` |
| :---: | :---: |
| ![gojo](fastfetch/previews/gojo.png) | ![nobara](fastfetch/previews/nobara.png) |

| `fastfetch trish` | `fastfetch jolyne` |
| :---: | :---: |
| ![trish](fastfetch/previews/trish.png) | ![jolyne](fastfetch/previews/jolyne.png) |

| `fastfetch hirose` (`yasuho`) |
| :---: |
| ![hirose](fastfetch/previews/hirose.png) |
