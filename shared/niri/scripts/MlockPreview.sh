#!/usr/bin/env bash
# Takes the preview pictures that MlockTheme.sh shows: ~/.config/mlock/themes/NAME.png
#
#   MlockPreview.sh              all themes
#   MlockPreview.sh NAME...      only these
#   DELAY=8 MlockPreview.sh NAME for a theme that loads something slowly (default: 4 seconds)
#   THEMES=DIR MlockPreview.sh   themes and pictures of another folder; the git hook uses it
#
# `mlock --preview` runs in an invisible weston, so nothing is locked and nothing appears on the screen.

themes="${THEMES:-$HOME/.config/mlock/themes}"

for program in mlock weston weston-screenshooter magick; do
    command -v "$program" >/dev/null || { echo "$program is not installed" >&2; exit 1; }
done

# Short on purpose: paths of Unix sockets are limited to 108 bytes.
tmp=$(mktemp -d /tmp/mlp.XXXX) || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

# A sample song for the music widget, instead of what is playing right now.
mkdir "$tmp/bin"
cat >"$tmp/bin/playerctl" <<'PLAYER'
#!/bin/sh
case "$*" in *--follow*) ;; *) exit ;; esac
printf 'Playing\037sample\03765000000\037260000000\037\037Song title\037Artist\036\n'
exec sleep 60
PLAYER
chmod +x "$tmp/bin/playerctl"

shoot() (
    name=$1
    theme="$themes/$name.toml"
    [[ -f "$theme" ]] || { echo "$name: there is no such theme" >&2; exit 1; }

    dir=$(mktemp -d "$tmp/XXX") && cd "$dir" || exit 1
    unset DISPLAY
    # A private state directory leaves out the wallpaper picked in the settings popover.
    export XDG_RUNTIME_DIR=$dir XDG_STATE_HOME=$dir/state PATH="$tmp/bin:$PATH"

    trap 'kill $(jobs -p) 2>/dev/null; wait' EXIT
    trap 'exit 1' HUP INT TERM
    weston --backend=headless --renderer=gl --shell=kiosk --no-config --idle-time=0 --debug \
        --width=1920 --height=1080 --refresh-rate=60000 --socket=preview >weston.log 2>&1 &
    for _ in {1..50}; do [[ -S preview ]] && break; sleep 0.1; done
    export WAYLAND_DISPLAY=preview

    mlock --preview --config "$theme" >mlock.log 2>&1 &
    mlock=$!
    sleep "${DELAY:-4}"
    kill -0 "$mlock" 2>/dev/null || { echo "$name: mlock did not start" >&2; tail -n 5 mlock.log weston.log >&2; exit 1; }
    # Such as a missing wallpaper: rather keep the old picture.
    if [[ -s mlock.log ]]; then
        sed "s/^/$name: /" mlock.log >&2
        echo "$name: no new picture because of this" >&2
        exit 1
    fi

    weston-screenshooter >/dev/null 2>&1
    shot=$(echo wayland-screenshot-*.png)
    [[ -s "$shot" ]] || { echo "$name: no picture was taken" >&2; exit 1; }
    # weston's headless GL output is saved upside down.
    magick "$shot" -flip -strip "$dir/done.png" && mv "$dir/done.png" "$themes/$name.png" &&
        echo "$themes/$name.png"
)

if (($# == 0)); then
    for theme in "$themes"/*.toml; do set -- "$@" "$(basename "$theme" .toml)"; done
fi

# Four at a time
status=0 pids=()
finish() {
    for pid in "${pids[@]}"; do wait "$pid" || status=1; done
    pids=()
}
for name in "$@"; do
    shoot "$name" &
    pids+=($!)
    ((${#pids[@]} < 4)) || finish
done
finish
exit $status
