# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth:erasedups

# append to the history file, don't overwrite it, and sync across tabs immediately
shopt -s histappend
HISTSIZE=50000
HISTFILESIZE=100000
PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}"

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;38;2;214;172;255m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi
. "$HOME/.cargo/env"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Case-insensitive Tab completion
bind 'set completion-ignore-case on'

# Local binaries & default terminal editor
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
export EDITOR=micro

# Better ls (eza) & cat (bat)
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='eza -la --icons=auto --git --group-directories-first'
    alias la='eza -a --icons=auto --group-directories-first'
    alias lt='eza --tree --level=2 --icons=auto'
fi

if command -v bat >/dev/null 2>&1; then
    alias cat='bat --paging=never --style=plain'
    alias catn='bat --paging=never'
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"
    export MANROFFOPT="-c"
elif command -v batcat >/dev/null 2>&1; then
    alias bat='batcat'
    alias cat='batcat --paging=never --style=plain'
    alias catn='batcat --paging=never'
    export MANPAGER="sh -c 'col -bx | batcat -l man -p'"
    export MANROFFOPT="-c"
fi

# Fuzzy finder (Ctrl+R history, Ctrl+T files, Alt+C cd)
if command -v fzf >/dev/null 2>&1; then
    export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border=rounded --color=bg+:#1a1a24,hl:#d6acff,hl+:#d6acff,pointer:#d6acff,prompt:#d6acff,marker:#50fa7b,border:#3a3a4a"
    eval "$(fzf --bash)"
fi

# Smart cd (z <folder>)
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi

# Yazi wrapper: exit into the browsed directory (use 'y' to launch)
y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

# Fastfetch character presets (teto, miku, reze, kurumi, power, sukuna, gojo, nobara, trish, jolyne, hirose)
fastfetch() {
    case "$1" in
        teto|miku|reze|kurumi|power|sukuna|gojo|nobara|trish|jolyne|hirose)
            local preset="$HOME/.config/fastfetch/presets/$1.jsonc"
            shift
            command fastfetch -c "$preset" "$@"
            ;;
        yasuho)
            shift
            command fastfetch -c "$HOME/.config/fastfetch/presets/hirose.jsonc" "$@"
            ;;
        random)
            local all=(teto miku reze kurumi power sukuna gojo nobara trish jolyne hirose)
            local pick="${all[RANDOM % ${#all[@]}]}"
            shift
            command fastfetch -c "$HOME/.config/fastfetch/presets/$pick.jsonc" "$@"
            ;;
        *)
            command fastfetch "$@"
            ;;
    esac
}

# Handy QoL helpers
mkcd() {
    mkdir -p "$1" && cd "$1"
}

extract() {
    if [ ! -f "$1" ]; then
        echo "'$1' is not a valid file"
        return 1
    fi
    case "$1" in
        *.tar.bz2) tar xjf "$1" ;;
        *.tar.gz)  tar xzf "$1" ;;
        *.tar.xz)  tar xJf "$1" ;;
        *.tar.zst) tar --zstd -xf "$1" ;;
        *.bz2)     bunzip2 "$1" ;;
        *.rar)     unrar x "$1" ;;
        *.gz)      gunzip "$1" ;;
        *.tar)     tar xf "$1" ;;
        *.tbz2)    tar xjf "$1" ;;
        *.tgz)     tar xzf "$1" ;;
        *.zip)     unzip "$1" ;;
        *.7z)      7z x "$1" ;;
        *)         echo "don't know how to extract '$1'" ;;
    esac
}

alias ports='ss -tulanp'

# Starship prompt (keeps purple user@host + adds live git branch/status & duration)
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

# Greet new interactive terminals with a random character (~30ms one-shot, 0 W idle)
if [[ -t 1 ]] && [[ "$TERM" != "dumb" ]] && [[ -z "${FASTFETCH_SHOWN:-}" ]] && [[ "${TERM_PROGRAM:-}" != "vscode" ]]; then
    export FASTFETCH_SHOWN=1
    fastfetch random
fi

# Rotate Firefox about:newtab wallpaper randomly from local Vocaloid collection (0 W)
ffwall() {
    local wdir f valid
    for wdir in "$HOME"/{snap/firefox/common/.mozilla,.var/app/org.mozilla.firefox/.mozilla,.var/app/org.mozilla.firefox/config/mozilla,.config/mozilla,.mozilla}/firefox/*/chrome/wallpapers; do
        [ -d "$wdir" ] || continue
        valid=()
        for f in "$wdir"/*.{jpg,jpeg,png,webp}; do [ -f "$f" ] && valid+=("${f##*/}"); done
        [ "${#valid[@]}" -gt 0 ] || continue
        ln -sfn "${valid[RANDOM % ${#valid[@]}]}" "$wdir/active"
    done
}
