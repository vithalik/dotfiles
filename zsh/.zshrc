# Fast minimal zsh config (no z4h, no p10k)

[[ -t 0 ]] && export GPG_TTY=$TTY

# Environment
export BROWSER=helium-browser
export EDITOR=nvim
export VISUAL=nvim
export PAGER='moor -style rose-pine -terminal-fg -no-linenumbers'
export MANPAGER='nvim +Man!'
export TERM=xterm-256color
unset BAT_THEME

export XDG_CACHE_HOME="$HOME/.cache"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

export ANDROID_HOME="$XDG_DATA_HOME/android"
export CARGO_HOME="$XDG_DATA_HOME/cargo"
export GNUPGHOME="$XDG_DATA_HOME/gnupg"
export GOPATH="$XDG_DATA_HOME/go"
export GTK2_RC_FILES="$XDG_CONFIG_HOME/gtk-2.0/gtkrc"
export LESSHISTFILE="$XDG_CACHE_HOME/less/history"
export NPM_CONFIG_USERCONFIG="$XDG_CONFIG_HOME/npm/npmrc"
export NPM_CONFIG_PREFIX="$HOME/.npm-global"
export PARALLEL_HOME="$XDG_CONFIG_HOME/parallel"
export PNPM_HOME="$XDG_DATA_HOME/pnpm"
export RUSTUP_HOME="$XDG_DATA_HOME/rustup"
export WINEPREFIX="$XDG_DATA_HOME/wine"
export SOPS_AGE_RECIPIENTS=age1tnkh972ad6ddm6grzmjjnlcq90247r36ywq220y3ytnkw9aqwcsqzwxxu4

typeset -U path
path=(~/dotfiles/scripts "$HOME/.local/bin" "$CARGO_HOME/bin" "$PNPM_HOME" "$XDG_DATA_HOME/npm/bin" "$GOPATH/bin" "$HOME/.npm-global/bin" $path)
export PATH

if command -v fnm >/dev/null 2>&1; then
	eval "$(fnm env --use-on-cd)"
fi

typeset -g _ZSH_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
[[ -d $_ZSH_CACHE ]] || mkdir -p "$_ZSH_CACHE"

function _zsh_compile() {
	local f=$1
	[[ -r $f && (! -e ${f}.zwc || $f -nt ${f}.zwc) ]] && zcompile "$f" 2>/dev/null
}

# Cached init loader: avoids hashing full $PATH on startup
function _zsh_source_cached() {
	local name=$1 bin=$2
	shift 2
	local cache="${_ZSH_CACHE}/${name}.zsh"
	if [[ -r $cache ]]; then
		source "$cache"
		return
	fi
	local bin_path
	bin_path=$(whence -p "$bin" 2>/dev/null) || return 1
	"$bin_path" "$@" >|"$cache" && zcompile "$cache" 2>/dev/null
	source "$cache"
}

# History (loaded in deferred init after first prompt paints)
HISTSIZE=50000
SAVEHIST=50000
setopt extended_history hist_expire_dups_first hist_ignore_all_dups hist_ignore_space hist_verify share_history

# Keep failed commands in-memory (Up arrow fixes typos), but only write exit-0 commands to $HISTFILE
typeset -g _h_pending=""
function zshaddhistory() {
	local line=${1%$'\n'}
	[[ -z $line || $line == [[:space:]]* || ${#line} -gt 1000 ]] && return 1
	if [[ ${line:l} =~ '(authorization:[[:space:]]*bearer|x-api-key|api[_-]?key=|token=|secret=|password=|api\.telegram\.org/bot[0-9]+:)' ]]; then
		_h_pending=""
		return 2
	fi
	_h_pending=$line
	return 2
}
function _h_precmd() {
	local st=$?
	if ((st == 0)) && [[ -n $_h_pending && -n $HISTFILE ]]; then
		printf ': %d:0;%s\n' "$EPOCHSECONDS" "${_h_pending//$'\n'/\\$'\n'}" >>|"$HISTFILE"
	fi
	_h_pending=""
	return $st
}
precmd_functions=(_h_precmd $precmd_functions)
setopt glob_dots auto_menu no_beep interactive_comments auto_cd prompt_subst

# Local secrets/env (supports SSH teleport ZDOTDIR)
if [[ -r "${ZDOTDIR:-$HOME}/.env.zsh" ]]; then
	source "${ZDOTDIR:-$HOME}/.env.zsh"
elif [[ -r "$HOME/.env.zsh" ]]; then
	source "$HOME/.env.zsh"
fi

# Shared minimal fzf flags (Rose Pine ANSI palette)
typeset -ga _fzf_opts=(
	--height=~40% --layout=default --border=none --no-separator --no-info --no-scrollbar
	--gutter=' ' --pointer='>' --prompt='> '
	--color=fg:7,fg+:7,bg:-1,bg+:-1,gutter:-1,border:8,hl:3,hl+:3,info:3,prompt:2,pointer:5,marker:5,spinner:3,header:8
)
export FZF_DEFAULT_OPTS="${_fzf_opts[*]}"

# Prompt + OSC 133/7 + transient prompt + async git
_zsh_prompt="${ZDOTDIR:-$HOME}/.config/zsh/prompt.zsh"
[[ -r $_zsh_prompt ]] || _zsh_prompt="$HOME/.config/zsh/prompt.zsh"
[[ -r $_zsh_prompt ]] && {
	_zsh_compile "$_zsh_prompt"
	source "$_zsh_prompt"
}
unset _zsh_prompt

# Keybindings (emacs mode, PC keyboard)
bindkey -e
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[OF' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^H' backward-kill-word
bindkey '^[[127;5u' backward-kill-word
bindkey '^[[3;5~' kill-word

function _backward_kill_zword() {
	local WORDCHARS='*?_-.[]~=/&;!#$%^(){}<>'
	zle backward-kill-word
}
zle -N _backward_kill_zword
bindkey '^[^H' _backward_kill_zword
bindkey '^[^?' _backward_kill_zword

# Tmux sessionizer: pick inside ZLE, attach in foreground, restore bottom prompt
function _tms_open() {
	tms --open "$_tms_dir"
	_tms_dir=""
	_p_ran_cmd=0
	_p_cmd_start=0
	print -n -- $'\e[2J\e['"${LINES:-24};1H"
}
function _tms_widget() {
	local dir
	dir=$(tms --pick <$TTY)
	print -n -- $'\e['"${LINES:-24};1H" >$TTY
	zle reset-prompt
	[[ -n $dir ]] || return
	if [[ -n $TMUX ]]; then
		tms --open "$dir"
	else
		_tms_dir=$dir
		BUFFER=" _tms_open"
		zle accept-line
	fi
}
zle -N _tms_widget
bindkey '^F' _tms_widget

autoload -Uz zmv
function md() { [[ $# == 1 ]] && mkdir -p -- "$1" && cd -- "$1"; }

# Aliases
alias agy='HTTP_PROXY=http://127.0.0.1:10809 HTTPS_PROXY=http://127.0.0.1:10809 http_proxy=http://127.0.0.1:10809 https_proxy=http://127.0.0.1:10809 NO_PROXY=localhost,127.0.0.1,::1 no_proxy=localhost,127.0.0.1,::1 ~/.local/bin/agy'
alias bt='bluetoothctl'
alias drop='dragon-drop -x -a'
alias cat='bat -pp'
alias d='cd ~/dotfiles/'
alias dev='bun dev'
alias fd='fd -HI'
alias fzf='fzf --preview "bat --color=always {}" --preview-window=right:60%:wrap'
alias fx='FX_SHOW_SIZE=true FX_LINE_NUMBERS=true fx'
alias gc='git clone'
alias gp='git pull'
alias i='paru -S'
alias ipa='ip -c -br -4 a'
alias qalc='qalc -t'
alias rg='rg --hidden --no-ignore --no-messages'
alias cleanup='cleanup-arch'
alias cleanup-dry='cleanup-arch --dry-run'
alias llama-server='llama-server --no-ui --models-preset ~/.config/llama-cpp/models.ini'
alias lg='lazygit'
alias ll='eza -la --icons --group-directories-first -s type'
alias ls='eza -a --icons --group-directories-first -s type'
alias lsblk='lsblk -o NAME,MODEL,SIZE,FSTYPE,MOUNTPOINTS,FSUSE%'
alias lt='eza -T -L=2 -a --icons --group-directories-first'
alias mkdir='mkdir -p'
alias n='cd ~/Documents/notes/ && v .'
alias o='xdg-open'
alias p='cd ~/projects'
alias r='paru -Rns'
alias redis-cli='redis-cli --no-auth-warning'
alias rmf='rm -rf'
alias stow='stow --no-folding -Rv'
alias sv='sudoedit'
alias tldr='tldr -c'
alias udiskmount='udisksctl mount -b'
alias v='nvim'
alias v.='nvim .'
alias macos='~/VMs/macos-sequoia.conf --width 3840 --height 2160'
alias windows='~/VMs/windows-11.conf --width 3840 --height 2160 --display spice'
alias up='bun update -i --latest -g && bunx skills update -g && docs up'

_zsh_source_cached zoxide zoxide init zsh

if [[ -z $ZSH_TELEPORT && -r "$HOME/.config/zsh/ssh.zsh" ]]; then
	_zsh_compile "$HOME/.config/zsh/ssh.zsh"
	source "$HOME/.config/zsh/ssh.zsh"
fi

# Deferred loader: runs on first ZLE idle right after first prompt paints
function _zsh_deferred_init() {
	local fd=$1
	zle -F $fd
	exec {fd}<&-

	HISTFILE="$HOME/.zsh_history"
	[[ -r $HISTFILE ]] && fc -R "$HISTFILE"

	_zsh_source_cached fzf fzf --zsh
	if [[ -x /usr/bin/direnv ]]; then
		export DIRENV_LOG_FORMAT=""
		function _direnv_hook() {
			setopt localoptions localtraps
			[[ ! -o interactive || $ZSH_SUBSHELL -ne 0 ]] && return
			if [[ -z $DIRENV_DIR ]]; then
				local d=$PWD found=0
				while [[ -n $d ]]; do
					[[ -f $d/.envrc ]] && {
						found=1
						break
					}
					[[ $d == / ]] && break
					d=${d:h}
				done
				((found)) || return
			fi
			trap '' SIGINT
			eval "$(/usr/bin/direnv export zsh)"
		}
		precmd_functions=(_direnv_hook $precmd_functions)
		chpwd_functions=(_direnv_hook $chpwd_functions)
		if [[ -f .envrc ]]; then
			_direnv_hook
			_p_precmd
			zle reset-prompt
		fi
	fi

	local dump="${_ZSH_CACHE}/.zcompdump"
	autoload -Uz compinit
	if [[ -r $dump && -z ${dump}(#qN.mh+24) ]]; then
		compinit -C -d "$dump"
	else
		compinit -d "$dump"
		zcompile "$dump" 2>/dev/null
	fi
	compdef _directories md
	[[ -s /tmp/bun-canary/_bun ]] && source /tmp/bun-canary/_bun

	zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
	zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
	zstyle ':completion:*' menu no

	if [[ -r "$HOME/.local/share/zsh/fzf-tab/fzf-tab.plugin.zsh" ]]; then
		zstyle ':fzf-tab:*' fzf-flags "${_fzf_opts[@]}" --border=top
		zstyle ':fzf-tab:*' switch-group '<' '>'
		source "$HOME/.local/share/zsh/fzf-tab/fzf-tab.plugin.zsh"
	fi

	local _pdir="/usr/share/zsh/plugins"
	[[ -d "${ZDOTDIR:-$HOME}/plugins" ]] && _pdir="${ZDOTDIR:-$HOME}/plugins"

	if [[ -r "$_pdir/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
		ZSH_AUTOSUGGEST_STRATEGY=(history)
		ZSH_AUTOSUGGEST_USE_ASYNC=1
		source "$_pdir/zsh-autosuggestions/zsh-autosuggestions.zsh"
	fi
	if [[ -r "$_pdir/zsh-history-substring-search/zsh-history-substring-search.zsh" ]]; then
		source "$_pdir/zsh-history-substring-search/zsh-history-substring-search.zsh"
		bindkey '^[[A' history-substring-search-up
		bindkey '^[[B' history-substring-search-down
		bindkey '^[OA' history-substring-search-up
		bindkey '^[OB' history-substring-search-down
	fi
	if [[ -r "$_pdir/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh" ]]; then
		source "$_pdir/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"
	elif [[ -r "$_pdir/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
		source "$_pdir/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
	fi
	((${+functions[_zsh_autosuggest_start]})) && _zsh_autosuggest_start

	_zsh_compile "${ZDOTDIR:-$HOME}/.zshrc"
}

if [[ -o zle ]]; then
	exec {_zsh_defer_fd}</dev/null
	zle -F $_zsh_defer_fd _zsh_deferred_init
fi
