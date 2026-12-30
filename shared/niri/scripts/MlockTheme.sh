#!/usr/bin/env bash
# Picks a theme of ~/.config/mlock/themes with rofi. "MlockTheme.sh NAME" sets it directly.
# The pictures are themes/NAME.png; MlockPreview.sh takes them.

dir="$HOME/.config/mlock"
name="$1"
if [[ -z "$name" ]]; then
    current=$(sed -n 's|^include = \["themes/\(.*\)\.toml"\].*|\1|p' "$dir/theme.toml")
    name=$(for theme in "$dir"/themes/*.toml; do
        icon="${theme%.toml}.png"
        [[ -f "$icon" ]] || icon=preferences-desktop-theme
        printf '%s\0icon\x1f%s\n' "$(basename "$theme" .toml)" "$icon"
    done | rofi -i -dmenu -show-icons -p "mlock theme" -select "$current" \
        -config "$HOME/.config/rofi/config-wallpaper.rasi" \
        -theme-str 'element-icon { size: 20%; } entry { placeholder: "Choose the mlock theme"; }')
fi
[[ -n "$name" ]] || exit 0
if [[ ! -f "$dir/themes/$name.toml" ]]; then
    notify-send "mlock" "There is no theme $name"
    exit 1
fi
sed -i "s|^include = .*|include = [\"themes/$name.toml\"]|" "$dir/theme.toml"
notify-send "mlock" "Theme: $name"
