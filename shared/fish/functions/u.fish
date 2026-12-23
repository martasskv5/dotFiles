function u --description 'Update packages with pacman and AUR (yay), keeping sudo alive'
    set -l confirm --noconfirm
    set -l pkg_manager ""

    # Parse flags
    while set -q argv[1]; and string match -q -- '-*' $argv[1]
        switch $argv[1]
            case -y --yay
                set pkg_manager yay
            case -p --pacman
                set pkg_manager pacman
            case -c --confirm
                # empty list, not "", so $confirm expands to no argument at all
                set confirm
            case -h --help
                echo "Usage: u [-p|-y] [-c]"
                echo "  -p, --pacman    Update with pacman only"
                echo "  -y, --yay       Update with yay only"
                echo "  -c, --confirm   Ask for confirmation before updating"
                echo "  Without flags:  Update both pacman and AUR"
                return 0
            case '*'
                echo "Unknown option: $argv[1]" >&2
                return 1
        end
        set -e argv[1]
    end

    # Keep the sudo timestamp fresh for the whole run. yay downloads and builds
    # in user space and only calls sudo at the end, so a long download used to
    # outlive the cached sudo credentials and fail halfway through.
    if not __sudo_keepalive_start
        echo "u: sudo authentication failed" >&2
        return 1
    end

    set -l rc 0

    if test -z "$pkg_manager"
        echo "=== Updating pacman repos ==="
        sudo pacman -Syu $confirm
        set rc $status
        if test $rc -eq 0
            echo ""
            echo "=== Updating AUR packages ==="
            yay -Syu $confirm
            set rc $status
        end
    else if test "$pkg_manager" = yay
        echo "Updating with yay..."
        yay -Syu $confirm
        set rc $status
    else
        echo "Updating with pacman..."
        sudo pacman -Syu $confirm
        set rc $status
    end

    __sudo_keepalive_stop
    return $rc
end
