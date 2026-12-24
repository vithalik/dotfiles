# Minimal SSH teleportation for selected hosts
typeset -ga _SSH_TELEPORT_HOSTS=(homelab dokploy openclaw openclaw-nextcars localhost)

function ssh() {
	local -a args=("$@")
	local i=1 dest="" has_cmd=0
	while ((i <= ${#args})); do
		case ${args[i]} in
		--)
			((i++))
			break
			;;
		-[BbcDEeFIiJLlmOopQRSWw]) ((i += 2)) ;;
		-*) ((i++)) ;;
		*)
			if [[ -z $dest ]]; then
				dest=${args[i]}
				((i++))
			else
				has_cmd=1
				break
			fi
			;;
		esac
	done

	local host=${dest#*@}
	if ((has_cmd)) || [[ -z $host ]] || ((! ${_SSH_TELEPORT_HOSTS[(Ie)$host]})); then
		command ssh "$@"
		return
	fi

	local -a files=() ctl=(-o ControlMaster=auto -o ControlPath=/tmp/ssh-tp-%C -o ControlPersist=60)
	local f
	for f in .zshrc .config/zsh/prompt.zsh .nanorc .env.zsh; do
		[[ -f $HOME/$f ]] && files+=("$f")
	done

	local hash remote_hash remote_dir='$HOME/.cache/zsh-teleport'
	hash=$(cat "${files[@]/#/$HOME/}" /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh /usr/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh 2>/dev/null | sha256sum | cut -c1-16)
	remote_hash=$(command ssh "${ctl[@]}" "$@" "cat ${remote_dir}/.hash 2>/dev/null" 2>/dev/null)

	if [[ $remote_hash != $hash ]]; then
		tar -h -czf - -C "$HOME" "${files[@]}" -C /usr/share/zsh plugins/zsh-autosuggestions plugins/zsh-history-substring-search plugins/fast-syntax-highlighting 2>/dev/null |
			command ssh "${ctl[@]}" "$@" \
				"mkdir -p ${remote_dir} && tar -C ${remote_dir} -xzf - && [ -f ${remote_dir}/.nanorc ] && cp -f ${remote_dir}/.nanorc \$HOME/.nanorc; printf '%s' '${hash}' > ${remote_dir}/.hash"
	fi

	command ssh -t "${ctl[@]}" "$@" \
		"z=\$(command -v zsh 2>/dev/null || ([ -x \$HOME/.local/bin/zsh ] && echo \$HOME/.local/bin/zsh)); if [ -n \"\$z\" ]; then ZDOTDIR=${remote_dir} ZSH_TELEPORT=1 exec \"\$z\" -l; else exec \"\${SHELL:-sh}\" -l; fi"
}
