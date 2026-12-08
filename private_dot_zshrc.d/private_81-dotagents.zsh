export OPENCHAMBER_SKIP_LOCAL_SERVER=1

alias dcompose='docker compose --env-file=versions.env'
alias dexec='dcompose exec'
alias dup='dcompose up -d --force-recreate -t0'
alias ddn='dcompose down -t0'

dbnc() {
  if [[ $# > 0 ]]; then
    dcompose build --no-cache "$@"
  else
    dcompose config | yq | jq -r '.services | keys[]' | fzf --multi | xargs docker compose --env-file=versions.env build --no-cache
  fi
}

dpull() {
  parallel docker pull ::: ubuntu:{rolling,24.04} alpine:{edge,3.24}
}

dwd() {
  local container_dir=/home/opencode/data
  local pwd=$(pwd)

  local variant
  case "$pwd" in
    $HOME/.agents*) variant=personal host_dir="$HOME" ;;
    $HOME/personal/*) variant=personal host_dir="$HOME/$variant" ;;
    $HOME/work/*) variant=work host_dir="$HOME/$variant" ;;
  esac 

  if [[ -z $variant ]]; then
    echo "Invalid working dir, expecting either $HOME/.agents, $HOME/personal or $HOME/work"
    return 1
  fi

  local workdir=${${pwd}/${host_dir}/${container_dir}}

  if [[ $# < 1 ]]; then
    docker compose -p dotagents exec -w "$workdir" "opencode-$variant" /bin/bash
  else
    docker compose -p dotagents exec -w "$workdir" "opencode-$variant" "$@"
  fi
}

__restore-envs() {
  builtin cd -- $(mktemp -d)
  age_file=$(fd 'dotagents-env.*.tar.age' "$HOME/.agents/db-backup/backups" | fzf)
  age --decrypt --identity=<(pass dotagents/env-backup-age | head -1) "$age_file" >| ./dotagents-env.tar.gz
  tar --list --file=dotagents-env.tar.gz
}
