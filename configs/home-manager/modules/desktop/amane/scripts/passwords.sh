# Bitwarden logins through bw: pick one, then copy its username or password.
# The vault JSON only ever travels through pipes; a here-string of it would land in a temp file.
notify() {
  notify-send "Passwords" "$1" --app-name=amane-passwords 2>/dev/null || true
}

# bw unlock's session key, kept in the tmpfs runtime dir until logout
session_file="${XDG_RUNTIME_DIR:?}/amane-passwords-session"
if [ -r "$session_file" ]; then
  BW_SESSION="$(cat "$session_file")"
  export BW_SESSION
fi

# bw takes about half a second per call, so the picker opens from this copy of the last list. It
# holds names, usernames and ids, never passwords, and sits beside the session key.
logins_file="$XDG_RUNTIME_DIR/amane-passwords-logins"
refresh() {
  if (umask 077 && bw list items --nointeraction 2>/dev/null \
    | jq -c '[.[] | select(.type == 1) | {id, name, username: (.login.username // "")}]' > "$logins_file.$$"); then
    mv "$logins_file.$$" "$logins_file"
  else
    # locked or logged out: the next run goes through bw status again
    rm -f "$logins_file" "$logins_file.$$"
  fi
}

if [ -n "${BW_SESSION:-}" ] && [ -r "$logins_file" ]; then
  # on the way out, even when cancelled, so the next run sees vault changes
  trap refresh EXIT
else
  case "$(bw status | jq -r .status)" in
    unlocked) ;;
    unauthenticated)
      notify "Run bw login in a terminal first."
      exit 0
      ;;
    *)
      master="$(amane-dmenu -dmenu -password -p "Master password" < /dev/null)" || exit 0
      [ -n "$master" ] || exit 0

      # through the environment, so the master password stays out of bw's argv
      if ! BW_SESSION="$(BW_PASSWORD="$master" bw unlock --raw --passwordenv BW_PASSWORD 2>/dev/null)" || [ -z "$BW_SESSION" ]; then
        notify "Couldn't unlock the vault."
        exit 0
      fi
      unset master
      export BW_SESSION
      (umask 077 && printf '%s' "$BW_SESSION" > "$session_file")

      bw sync > /dev/null 2>&1 || notify "Couldn't sync; showing the saved vault."
      ;;
  esac

  refresh
  if [ ! -r "$logins_file" ]; then
    notify "Couldn't read the vault."
    exit 0
  fi
fi

logins="$(cat "$logins_file")"

# one row per login; the same expression finds the picked login again
row='"\(.name)  \(.username)"'
choice="$(printf '%s' "$logins" | jq -r ".[] | $row" | amane-dmenu -dmenu -i -p Passwords)" || exit 0

# shortcut: two logins with the same name and username give the first one, add the id to the row if that bites
login="$(printf '%s' "$logins" | jq -c --arg choice "$choice" "first(.[] | select($row == \$choice))")"
[ -n "$login" ] || exit 0

name="$(printf '%s' "$login" | jq -r .name)"

# fetched while the menu below is open, so the password is ready by the time it is asked for
exec 3< <(bw get item "$(printf '%s' "$login" | jq -r .id)" --nointeraction 2>/dev/null)
action="$(printf 'Copy username\nCopy password\n' | amane-dmenu -dmenu -i -p "$name")" || exit 0

# --sensitive marks it for cliphist, which then leaves it out of the history
case "$action" in
  "Copy username")
    printf '%s' "$login" | jq -j .username | wl-copy
    ;;
  "Copy password")
    item="$(cat <&3)"
    if [ -z "$item" ]; then
      # locked or deleted since the list was saved: start over from bw itself
      rm -f "$logins_file"
      exec "$0"
    fi
    printf '%s' "$item" | jq -j '.login.password // ""' | wl-copy --sensitive
    notify "Password for $name copied."
    ;;
esac
