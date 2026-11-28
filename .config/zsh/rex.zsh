if [[ -n "$REX_SESSION" ]]; then
  # Rex emits pwd_changed only when the shell reports its directory via OSC 7.
  function rex_report_directory() {
    local LC_ALL=C
    local cwd="$PWD" encoded="" char
    local -i i
    for (( i = 1; i <= ${#cwd}; i++ )); do
      char="${cwd[i]}"
      if [[ "$char" == [a-zA-Z0-9/._~-] ]]; then
        encoded+="$char"
      else
        printf -v encoded '%s%%%02X' "$encoded" "'$char"
      fi
    done
    printf '\e]7;file://%s%s\e\\' "$HOST" "$encoded"
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd rex_report_directory

  (
    zmodload zsh/system || exit
    local lock_dir="${XDG_CACHE_HOME:-$HOME/.cache}/rex"
    mkdir -p -- "$lock_dir" || exit
    local server_key=$(print -rn -- "$REX_SERVER" | cksum)
    local lock_file="$lock_dir/session-names-${server_key%% *}.lock"
    local lock_fd
    : >> "$lock_file" || exit
    # One watcher per server; the OS releases the lock when this process exits.
    zsystem flock -t 0 -f lock_fd "$lock_file" || exit
    rex --autostart=false do "$HOME/.config/rex/scripts/update_session_name.lua" --all \
      > "$lock_dir/session-names-${server_key%% *}.log" 2>&1
    zsystem flock -u "$lock_fd"
  ) </dev/null >/dev/null 2>&1 &!
fi
