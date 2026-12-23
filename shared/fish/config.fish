source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

starship init fish | source
fzf --fish | source
zoxide init fish | source

set -gx EDITOR nvim
set -gx ANTHROPIC_AUTH_TOKEN freecc
set -gx ANTHROPIC_BASE_URL http://localhost:8082
set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/noctalia-ssh-agent.sock

set -gx PNPM_HOME $HOME/.local/share/pnpm
fish_add_path $PNPM_HOME/bin $HOME/.dotnet/tools $HOME/.aspire/bin \
              $HOME/.local/share/dotnetup/dotnet

if test -x $HOME/.dotnetup/dotnetup
    eval ($HOME/.dotnetup/dotnetup env script --shell fish --dotnet --dotnetup)
end

# match your zsh fastfetch
function fish_greeting
    fastfetch -c $HOME/.config/fastfetch/config-compact.jsonc
end

# --- Ported aliases from zsh ---
alias cls='clear'
alias ssh='kitty +kitten ssh'
alias obsidian='/usr/bin/obsidian'
alias cat='bat'
alias img='chafa'

# If you want your zsh eza behaviour instead of CachyOS's -al default:
alias ls='eza --icons=auto'
alias l='eza --icons=auto -l'
alias la='eza --icons=auto -a'
alias lla='eza --icons=auto -la'
alias lt='eza --icons=auto --tree'


if status is-interactive
    set -gx KITTY_SHELL_INTEGRATION enabled
    if set -q KITTY_INSTALLATION_DIR
        source "$KITTY_INSTALLATION_DIR/shell-integration/fish/vendor_conf.d/kitty-shell-integration.fish"
    end
end