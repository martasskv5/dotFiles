function __sudo_keepalive_start --description 'Cache sudo credentials and refresh them in the background'
    # Prompt/validate sudo once in the foreground, then keep the timestamp fresh
    # every 50s while this shell (or rather the process that launched us) is alive.
    # The keep-alive exits on its own if sudo is revoked, the parent is gone, or
    # __sudo_keepalive_stop kills it.
    sudo -v
    or return 1

    fish -c '
        set -l ppid (ps -o ppid= -p $fish_pid | string trim)
        test -n "$ppid"; or exit
        while sleep 50
            # stop if the shell that started us is gone ...
            kill -0 $ppid 2>/dev/null
            or break
            # ... or if it has no other child running (the update ended or was
            # interrupted with Ctrl+C, so there is nothing left to keep alive)
            set -l siblings (pgrep -P $ppid | string match -v -- $fish_pid)
            test (count $siblings) -gt 0
            or break
            sudo -n true 2>/dev/null
            or break
        end
    ' &
    set -g __sudo_keepalive_pid $last_pid
    # Keep fish from printing a job-completion notice (and from HUPing it on
    # exit); the loop stops by itself when its parent is gone or we kill it.
    disown $__sudo_keepalive_pid 2>/dev/null
    return 0
end
