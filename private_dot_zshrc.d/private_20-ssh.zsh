# vim:filetype=zsh
PIV_SSH_SOCKET="$HOME/.ssh/piv-ssh-agent.sock"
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

alias pssh-add="SSH_AUTH_SOCK=$PIV_SSH_SOCKET ssh-add"

oscsa() {
  local provider="$(nix-ls opensc)/lib/opensc-pkcs11.so"

  # Force restart
  if [[ $# = 1 && $1 = "--restart" ]]; then
    launchctl kickstart -k "gui/$(id -u)/org.nixos.piv-ssh-agent"
  fi

  # Wait until the socket is up and running
  until [[ -S $PIV_SSH_SOCKET ]]; do sleep 0.5; done

  # No identities added
  if ! pssh-add -L >/dev/null; then
    SSH_ASKPASS_REQUIRE=force SSH_ASKPASS="$HOME/.local/bin/piv-pinentry" pssh-add -s "$provider"
  fi
}

# Defer `gpg-connect-agent updatestartuptty` to the first prompt (off the critical path).
__gpg-update-tty() {
  gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
  add-zsh-hook -d precmd __gpg-update-tty
  unfunction __gpg-update-tty
}
add-zsh-hook precmd __gpg-update-tty
