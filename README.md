# dotfiles

Personal Linux / KDE Plasma 6 dotfiles: `.bashrc` (purple `#d6acff` prompt), 11 colored Unicode Braille `fastfetch` character presets, pure-black Konsole profile, custom Plasma 6 top-bar widgets, frosted-glass panel override, KWin smoothness settings, and Spotlight-style KRunner.

## What's Inside

### Terminal & Fastfetch
- **`.bashrc`** — `#d6acff` purple `user@host` prompt, case-insensitive Tab completion, `y` (Yazi cd-on-exit), `EDITOR=micro`, + `fastfetch` character switcher
- **`micro/`** — transparent Dracula/purple theme (`transparent.micro`) & settings
- **`yazi/`** — hidden files enabled & opens text files directly in `micro`
- **`konsole/Black.profile`** — pure `#000000` black Konsole default profile
- **`fastfetch/`** — 11 colored 24-row Unicode Braille presets:
  - `fastfetch teto` · `miku` · `reze` · `kurumi`
  - `fastfetch power` · `sukuna` · `gojo` · `nobara`
  - `fastfetch trish` · `jolyne` · `hirose` (`yasuho`) · `random`

### KDE Plasma 6 Widgets & Tweaks
- **`plasma/plasmoids/dev.curxxed.cpufanmonitor`** — Live CPU temp, fan RPM (`Not Spinning` at 0 RPM + vsync RPM-proportional spinning fan icon), and NVMe temps popup
- **`plasma/plasmoids/dev.curxxed.netspeed`** — Live download/upload speed + session totals popup
- **`plasma/plasmoids/dev.curxxed.powermonitor`** + **`bin/power-breakdown.py`** — Real-time battery power draw (Watts) + Intel RAPL hardware & top-process wattage breakdown popup
- **`plasma/theme-override/panel-background.svgz`** — Custom flat frosted-glass top bar override
- **KWin & KRunner** — `glide` (`180ms`), drag/resize `translucency` (`85%`), `magiclamp` (`220ms`), `AnimationDurationFactor=0.8`, and centered floating Spotlight KRunner

## Install
```bash
git clone https://github.com/curxxed-mc/dotfiles.git
cd dotfiles
./install.sh                          # Everything (terminal + Plasma)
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
