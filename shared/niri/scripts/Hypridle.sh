#!/usr/bin/env bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# This is for custom version of waybar idle_inhibitor which activates / deactivates the idle daemon instead:
# swayidle, or hypridle where swayidle is missing

if command -v swayidle >/dev/null; then
    PROCESS="swayidle"
    COMMAND=(swayidle -w -C "$HOME/.config/niri/swayidle.conf")
else
    PROCESS="hypridle"
    COMMAND=(hypridle)
fi

if [[ "$1" == "status" ]]; then
    sleep 1
    if pgrep -x "$PROCESS" >/dev/null; then
        echo '{"text": "RUNNING", "class": "active", "tooltip": "idle_inhibitor NOT ACTIVE\nLeft Click: Activate\nRight Click: Lock Screen"}'
    else
        echo '{"text": "NOT RUNNING", "class": "notactive", "tooltip": "idle_inhibitor is ACTIVE\nLeft Click: Deactivate\nRight Click: Lock Screen"}'
    fi
elif [[ "$1" == "start" ]]; then
    pgrep -x "$PROCESS" >/dev/null || exec "${COMMAND[@]}"
elif [[ "$1" == "toggle" ]]; then
    if pgrep -x "$PROCESS" >/dev/null; then
        pkill "$PROCESS"
    else
        "${COMMAND[@]}" >/dev/null 2>&1 &
        disown
    fi
else
    echo "Usage: $0 {start|status|toggle}"
    exit 1
fi
