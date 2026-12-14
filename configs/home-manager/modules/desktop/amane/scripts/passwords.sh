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

items="$(bw list items)"

# one row per login; the same expression finds the picked login again
row='"\(.name)  \(.login.username // "")"'
choice="$(printf '%s' "$items" | jq -r ".[] | select(.type == 1) | $row" | amane-dmenu -dmenu -i -p Passwords)" || exit 0

# shortcut: two logins with the same name and username give the first one, add the id to the row if that bites
item="$(printf '%s' "$items" | jq -c --arg choice "$choice" "first(.[] | select(.type == 1 and $row == \$choice))")"
unset items
[ -n "$item" ] || exit 0

name="$(printf '%s' "$item" | jq -r .name)"
action="$(printf 'Copy username\nCopy password\n' | amane-dmenu -dmenu -i -p "$name")" || exit 0

username="$(printf '%s' "$item" | jq -r '.login.username // ""')"
password="$(printf '%s' "$item" | jq -r '.login.password // ""')"

# --sensitive marks it for cliphist, which then leaves it out of the history
case "$action" in
  "Copy username")
    printf '%s' "$username" | wl-copy
    ;;
  "Copy password")
    printf '%s' "$password" | wl-copy --sensitive
    notify "Password for $name copied."
    ;;
esac
