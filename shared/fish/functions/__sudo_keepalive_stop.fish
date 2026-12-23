function __sudo_keepalive_stop --description 'Stop the background sudo keep-alive started by __sudo_keepalive_start'
    if set -q __sudo_keepalive_pid
        kill $__sudo_keepalive_pid 2>/dev/null
        set -e __sudo_keepalive_pid
    end
end
