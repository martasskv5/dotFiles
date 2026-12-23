function yadm --description 'Run yadm, auto-staging whitelisted config paths first'
    # Auto-stage new/modified files in whitelisted paths before status, commit, or diff.
    # ~/.zshrc is kept while you transition; drop it once fish is your only shell.
    if set -q argv[1]; and contains -- $argv[1] status commit diff
        command yadm add -A $HOME/.config $HOME/.gitignore $HOME/.zshrc 2>/dev/null
    end
    command yadm $argv
end
