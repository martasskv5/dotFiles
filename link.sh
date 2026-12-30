#!/bin/sh
set -eu
repo=$(cd "$(dirname "$0")" && pwd)
host=$(cat /etc/hostname)
[ -d "$repo/hosts/$host" ] || { echo "missing hosts/$host"; exit 1; }

link() {
  [ -e "$2" ] && [ ! -L "$2" ] && mv "$2" "$2.bak.$(date +%s)"
  ln -sfn "$1" "$2"
}

# folders for generated files
mkdir -p "$repo/hosts/$host/niri" "$repo/hosts/$host/kitty" "$repo/hosts/$host/rofi"
mkdir -p "$HOME/.config" "$HOME/.local/state/noctalia"

# ~/.config: shared first, then host apps override
for p in "$repo"/shared/* "$repo/hosts/$host"/apps/*; do
  [ "${p##*/}" = systemd ] && continue
  [ -e "$p" ] && link "$p" "$HOME/.config/${p##*/}"
done
link "$repo/hosts/$host" "$HOME/.config/host"

# systemd user units, linked one by one
[ -L "$HOME/.config/systemd" ] && rm "$HOME/.config/systemd"
mkdir -p "$HOME/.config/systemd/user"
for f in "$repo"/shared/systemd/user/* "$repo/hosts/$host"/systemd/user/*; do
  case $f in *.wants) continue ;; esac
  [ -e "$f" ] && link "$f" "$HOME/.config/systemd/user/${f##*/}"
done

# Noctalia GUI settings
if [ -f "$repo/hosts/$host/noctalia-gui.toml" ]; then
  link "$repo/hosts/$host/noctalia-gui.toml" "$HOME/.local/state/noctalia/settings.toml"
fi

# dotfiles in the home folder
for f in "$repo"/home/.[!.]*; do
  [ -e "$f" ] && link "$f" "$HOME/${f##*/}"
done

systemctl --user daemon-reload 2>/dev/null || true
# updates the previews of the mlock themes
git -C "$repo" config core.hooksPath scripts/git-hooks

echo "linked for $host"