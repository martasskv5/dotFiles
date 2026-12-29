#!/usr/bin/env bash
# Picks a theme of ~/.config/mlock/themes with rofi. "MlockTheme.sh NAME" sets it directly.

dir="$HOME/.config/mlock"
name="$1"
if [[ -z "$name" ]]; then
    current=$(sed -n 's|^include = \["themes/\(.*\)\.toml"\].*|\1|p' "$dir/theme.toml")
    name=$(cd "$dir/themes" && printf '%s\n' *.toml | sed 's/\.toml$//' |
        rofi -i -dmenu -p "mlock theme" -select "$current")
fi
[[ -n "$name" ]] || exit 0
if [[ ! -f "$dir/themes/$name.toml" ]]; then
    notify-send "mlock" "There is no theme $name"
    exit 1
fi
sed -i "s|^include = .*|include = [\"themes/$name.toml\"]|" "$dir/theme.toml"
notify-send "mlock" "Theme: $name"
