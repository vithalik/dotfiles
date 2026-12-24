# Minimal fast prompt: dir, async git, transient prompt, bottom-aligned, OSC 133/7

zmodload zsh/datetime

typeset -g _p_first=1 _p_lines=${LINES:-24} _p_cmd_start=0 _p_ran_cmd=0 _p_last_status=0 _p_git="" _p_git_fd="" _p_git_dir=""

function _p_fmt_duration() {
	local total=$1 d h m s out=""
	((total < 3)) && return
	((d = total / 86400, h = (total % 86400) / 3600, m = (total % 3600) / 60, s = total % 60))
	((d)) && out+="${d}d "
	((h)) && out+="${h}h "
	((m)) && out+="${m}m "
	((s || ! ${#out})) && out+="${s}s"
	REPLY="${out% }"
}

function _p_find_git_root() {
	local d=$PWD
	while [[ -n $d ]]; do
		[[ -e $d/.git ]] && {
			REPLY=$d
			return 0
		}
		[[ $d == / ]] && break
		d=${d:h}
	done
	return 1
}

function _p_build_prompt() {
	local c=$((_p_last_status ? 1 : 2))
	PROMPT="%F{4}%~%f${_p_git:+ $_p_git} %F{${c}}>%f %{"$'\e]133;B\a'"%}"
}

# Parse porcelain=v2 git status in-process (zero intermediate zsh subshells)
function _p_git_cb() {
	local fd=$1 line xy branch="" oid="" ahead=0 behind=0 staged=0 unstaged=0 untracked=0 conflicted=0 action=""
	while IFS= read -r -u $fd line; do
		case $line in
		'# branch.head '*) branch=${line#\# branch.head } ;;
		'# branch.oid '*) oid=${line#\# branch.oid } ;;
		'# branch.ab '*)
			local ab=${line#\# branch.ab }
			ahead=${${ab%% *}#+}
			behind=${${ab##* }#-}
			;;
		'u '*) ((conflicted++)) ;;
		'1 '* | '2 '*)
			xy=${line[3,4]}
			[[ ${xy[1]} != . ]] && ((staged++))
			[[ ${xy[2]} != . ]] && ((unstaged++))
			;;
		'? '*) ((untracked++)) ;;
		esac
	done
	zle -F $fd
	exec {fd}<&-
	_p_git_fd=""

	local out=""
	if [[ -n $branch || -n $oid ]]; then
		local git_dir=""
		if [[ -d $_p_git_dir/.git ]]; then
			git_dir=$_p_git_dir/.git
		elif [[ -f $_p_git_dir/.git ]]; then
			IFS= read -r git_dir <$_p_git_dir/.git
			git_dir=${git_dir#gitdir: }
			[[ $git_dir != /* ]] && git_dir="$_p_git_dir/$git_dir"
		fi
		if [[ -n $git_dir ]]; then
			if [[ -d $git_dir/rebase-merge || -d $git_dir/rebase-apply ]]; then
				action="rebase"
			elif [[ -f $git_dir/MERGE_HEAD ]]; then
				action="merge"
			elif [[ -f $git_dir/CHERRY_PICK_HEAD ]]; then
				action="cherry-pick"
			elif [[ -f $git_dir/BISECT_LOG ]]; then
				action="bisect"
			fi
		fi
		if [[ $branch == "(detached)" ]]; then
			out="%F{7}@%F{2}${oid[1,8]}%f"
		else
			out="%F{2}${branch//\%/%%}%f"
		fi
		if ((behind || ahead)); then
			out+=" %F{2}"
			((behind)) && out+="⇣${behind}"
			((ahead)) && out+="⇡${ahead}"
			out+="%f"
		fi
		[[ -n $action ]] && out+=" %F{1}${action}%f"
		((conflicted)) && out+=" %F{1}~${conflicted}%f"
		((staged)) && out+=" %F{3}+${staged}%f"
		((unstaged)) && out+=" %F{3}!${unstaged}%f"
		((untracked)) && out+=" %F{2}?${untracked}%f"
	fi

	if [[ $out != $_p_git ]]; then
		_p_git=$out
		_p_build_prompt
		zle && zle reset-prompt
	fi
}

function _p_preexec() {
	_p_cmd_start=$EPOCHREALTIME
	_p_ran_cmd=1
	print -n -- $'\e]133;C\a'
}

function _p_precmd() {
	local last_status=$? seq=""
	_p_last_status=$last_status

	((_p_ran_cmd)) && seq+=$'\e]133;D;'"${last_status}"$'\a'
	seq+=$'\e]7;file://'"${HOST}${PWD}"$'\a'
	if ((_p_first)); then
		_p_first=0
		((LINES > 1)) && seq+=$'\e['"${LINES};1H"
	fi
	seq+=$'\e]133;A\a'
	print -n -- "$seq"

	local -a rparts=()
	if ((last_status > 128 && last_status < 166)); then
		local sig=$signals[last_status - 127]
		[[ -n $sig ]] && rparts+=("%F{1}${sig}%f")
	fi
	if ((_p_ran_cmd && _p_cmd_start > 0)); then
		local -i elapsed=$((EPOCHREALTIME - _p_cmd_start))
		REPLY=""
		_p_fmt_duration $elapsed
		[[ -n $REPLY ]] && rparts+=("%F{3}${REPLY}%f")
	fi
	_p_ran_cmd=0
	_p_cmd_start=0

	((${#jobstates})) && rparts+=("%F{1}⚙%f")
	[[ -n $DIRENV_DIR ]] && rparts+=("%F{3}direnv%f")
	[[ -n $VIRTUAL_ENV ]] && rparts+=("%F{6}${VIRTUAL_ENV:t}%f")
	if ((EUID == 0)); then
		rparts+=("%B%F{1}%n@%m%f%b")
	elif [[ -n $SSH_CONNECTION ]]; then
		rparts+=("%F{7}%n@%m%f")
	fi
	RPROMPT="${(j: :)rparts}"

	if [[ -n $_p_git_fd ]]; then
		zle -F $_p_git_fd 2>/dev/null
		exec {_p_git_fd}<&- 2>/dev/null
		_p_git_fd=""
	fi

	if [[ $PWD != $HOME ]] && _p_find_git_root; then
		local root=$REPLY
		if [[ $root != $_p_git_dir ]]; then
			_p_git=""
			_p_git_dir=$root
		fi
		exec {_p_git_fd}< <(git --no-optional-locks status --porcelain=v2 --branch --no-renames 2>/dev/null)
		zle -F $_p_git_fd _p_git_cb
	else
		_p_git=""
		_p_git_dir=""
	fi

	_p_build_prompt
}

function _p_zle_line_finish() {
	PROMPT="%F{$((_p_last_status ? 1 : 2))}>%f "
	RPROMPT=""
	zle reset-prompt
}
zle -N zle-line-finish _p_zle_line_finish

function _p_clear_screen() {
	print -n -- $'\e[2J\e['"${LINES:-24};1H"
	zle reset-prompt
}
zle -N clear-screen _p_clear_screen

function TRAPWINCH() {
	if zle && ((LINES > _p_lines)); then
		print -n -- $'\r\e[K\e['"${LINES};1H" >$TTY
		zle reset-prompt
	fi
	_p_lines=$LINES
}

precmd_functions+=(_p_precmd)
preexec_functions+=(_p_preexec)
