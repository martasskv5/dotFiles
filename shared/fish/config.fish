source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# Added by jcode installer
if not contains "/home/martinko/.local/bin" $PATH
    set -gx PATH "/home/martinko/.local/bin" $PATH
end
