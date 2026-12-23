function i --description 'Install packages with pacman and/or yay (AUR)'
    set -l pkg_manager pacman
    set -l force ""
    set -l confirm -- --noconfirm

    # Parse flags
    while set -q argv[1]; and string match -q -- '-*' $argv[1]
        switch $argv[1]
            case -y --yay
                set pkg_manager yay
                set force yay
            case -p --pacman
                set pkg_manager pacman
                set force pacman
            case -c --confirm
                # empty list, not "", so $confirm expands to no argument at all
                set confirm
            case -h --help
                echo "Usage: i [-p|-y] [-c] <package>..."
                echo "  -p, --pacman    Install directly with pacman"
                echo "  -y, --yay       Install directly with yay"
                echo "  -c, --confirm   Ask for confirmation before installing"
                echo "  Without flags:  Bulk install: pacman packages first, then AUR via yay"
                echo "                  (no prompts by default)"
                return 0
            case '*'
                echo "Unknown option: $argv[1]" >&2
                return 1
        end
        set -e argv[1]
    end

    if test (count $argv) -eq 0
        echo "Usage: i [-p|-y] [-c] <package>..." >&2
        return 1
    end

    set -l pkgs $argv

    # Direct install with the specified package manager (single bulk call)
    if test -n "$force"
        if test "$pkg_manager" = yay
            echo "Installing with yay: $pkgs"
            if not __sudo_keepalive_start
                echo "i: sudo authentication failed" >&2
                return 1
            end
            yay -S $confirm $pkgs
            set -l rc $status
            __sudo_keepalive_stop
            return $rc
        else
            echo "Installing with pacman: $pkgs"
            sudo pacman -S $confirm $pkgs
            return $status
        end
    end

    # Auto mode: split into repo vs AUR, then bulk-install each group
    set -l repo_pkgs
    set -l aur_pkgs

    for pkg in $pkgs
        if pacman -Si $pkg &>/dev/null
            set -a repo_pkgs $pkg
        else
            set -a aur_pkgs $pkg
        end
    end

    if test (count $repo_pkgs) -gt 0
        echo "Installing from repos (pacman): $repo_pkgs"
        sudo pacman -S $confirm $repo_pkgs
        or return $status
    end

    if test (count $aur_pkgs) -gt 0
        echo "Installing from AUR (yay): $aur_pkgs"
        if not __sudo_keepalive_start
            echo "i: sudo authentication failed" >&2
            return 1
        end
        yay -S $confirm $aur_pkgs
        set -l rc $status
        __sudo_keepalive_stop
        return $rc
    end
end
