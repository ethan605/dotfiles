# vim:filetype=zsh
unset SSH_AGENT_PID

if [[ -d "$HOME/.breakglass-gnupg" ]]; then
  export GNUPGHOME="$HOME/.breakglass-gnupg"
fi

# SSH_AUTH_SOCK is stable per GNUPGHOME; cache it to avoid a gpgconf fork each startup.
if [[ "${gnupg_SSH_AUTH_SOCK_by:-0}" -ne $$ ]]; then
  _sock_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/ssh-auth-sock"
  if [[ -s $_sock_cache ]]; then
    SSH_AUTH_SOCK="$(<$_sock_cache)"
  else
    SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
    [[ -d ${_sock_cache:h} ]] || mkdir -p "${_sock_cache:h}"
    print -r -- "$SSH_AUTH_SOCK" >| "$_sock_cache"
  fi
  export SSH_AUTH_SOCK
  unset _sock_cache
fi

export GPG_TTY=$TTY

# Defer `gpg-connect-agent updatestartuptty` to the first prompt (off the critical path).
__gpg-update-tty() {
  gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
  add-zsh-hook -d precmd __gpg-update-tty
  unfunction __gpg-update-tty
}
add-zsh-hook precmd __gpg-update-tty

scfix() {
  if ! gpg-connect-agent 'SCD LEARN --keypairinfo' /bye | rg -q 'ERR 100663404 Card error <SCD>'; then
    return 0
  fi

	aid=$(gpg-connect-agent 'SCD SERIALNO' /bye | awk '/^S SERIALNO/ { print substr($3,1,12) }')
	gpg-connect-agent --hex "SCD APDU 00A4040006${aid}" /bye
}

nucsh() {
  local auth_sock="$SSH_AUTH_SOCK" forward_agent=no user= args=()

	while (("$#")); do
		case "$1" in
		--piv)
      auth_sock="$HOME/.ssh/piv-ssh-agent.sock"
			shift
			;;
		--forward)
			forward_agent=yes
			shift
			;;
		*) # preserve positional args
      if [[ -z $user ]]; then
        user="$1"
      else
        args+=("$1")
      fi
			shift
			;;
		esac
	done

  if [[ -z $user ]]; then
    echo "expecting user"
    return 1
  fi

  TERM=xterm-256color SSH_AUTH_SOCK="$auth_sock" ssh -o ForwardAgent="$forward_agent" "${user}@nucbian" "${args[@]}"
}

alias piv-ssh="SSH_AUTH_SOCK=$HOME/.ssh/piv-ssh-agent.sock ssh"
alias piv-ssh-add="SSH_AUTH_SOCK=$HOME/.ssh/piv-ssh-agent.sock ssh-add"
