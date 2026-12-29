#!/usr/bin/env bash
# Locks the screen and returns once it is locked. "Lock.sh status" succeeds while it is locked.
# Uses mlock, or hyprlock where mlock is missing or cannot lock.

is_locked() {
    pgrep -u "$UID" -x mlock -a | grep -q -- ' --lock' || pgrep -u "$UID" -x hyprlock >/dev/null
}

if [[ "$1" == "status" ]]; then
    is_locked
    exit
fi
if is_locked; then
    # It may have started just now
    sleep 1
    exit 0
fi

if command -v mlock >/dev/null; then
    mlock --lock --daemonize && exit 0
    # Another one may have been faster
    is_locked && exit 0
fi
setsid -f hyprlock >/dev/null 2>&1
