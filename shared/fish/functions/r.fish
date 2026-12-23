function r --description 'Remove packages with pacman or yay'
    set -l confirm --noconfirm
    set -l pkg_manager ""
    set -l recursive false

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
            case -r --recursive
                set recursive true
            case -h --help
                echo "Usage: r [-p|-y] [-c] [-r] <package>..."
                echo "  -p, --pacman    Remove with pacman"
                echo "  -y, --yay       Remove with yay"
                echo "  -c, --confirm   Ask for confirmation before removing"
                echo "  -r, --recursive Remove dependencies as well (pacman -Rcs)"
                echo "  Without flags:  Remove with pacman"
                return 0
            case '*'
                echo "Unknown option: $argv[1]" >&2
                return 1
        end
        set -e argv[1]
    end

    if test (count $argv) -eq 0
        echo "Usage: r [-p|-y] [-c] [-r] <package>..." >&2
        echo "  -p, --pacman    Remove with pacman"
        echo "  -y, --yay       Remove with yay"
        echo "  -c, --confirm   Ask for confirmation before removing"
        echo "  -r, --recursive Remove dependencies as well (pacman -Rcs)"
        return 1
    end

    # Default to pacman if no package manager was given
    if test -z "$pkg_manager"
        set pkg_manager pacman
    end

    set -l pkgs $argv

    if test "$pkg_manager" = yay
        echo "Removing with yay: $pkgs"
        if test "$recursive" = true
            yay -Rcs $confirm $pkgs
        else
            yay -R $confirm $pkgs
        end
    else
        echo "Removing with pacman: $pkgs"
        # The old zsh version forgot $confirm here, so -p/-c/-r never honoured it
        if test "$recursive" = true
            sudo pacman -Rcs $confirm $pkgs
        else
            sudo pacman -R $confirm $pkgs
        end
    end
end
