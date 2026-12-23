#!/bin/bash
# bash collect.sh      preview
# bash collect.sh go   copy
repo=$HOME/dotfiles
host=$(cat /etc/hostname)
skip='^(host|noctalia|dconf|pulse|.*[Cc]hrom.*|BraveSoftware|mozilla|zen|cachy|Code|discord|spotify|obsidian|Bitwarden|keepass.*|rclone|gh|netbird|infisical|onedriver|anydesk|teamviewer|pgadmin.*|kdeconnect|[Dd]eskflow|lan-mouse|libreoffice|JetBrains|yadm|.*\.bak\..*)$'
skip=${skip/yadm|/yadm|remmina|sklauncher|pnpm|t3code-backend-recovery|repowise|yay|}
skip=${skip/yadm|/yadm|antigravity|astro|atlas|cachyos|craft-anything|exercism|fontconfig|font-manager|freerdp|ghostty|gimp|github-copilot|horizon-launcher-location|inkscape|jcodem|keepass|nextjs-nodejs|opencode|quickshell|soundcraft|}

for p in "$HOME"/.config/*; do
  n=${p##*/}
  [[ -L $p ]] && continue
  [[ $n =~ $skip ]] && { echo "SKIP $n"; continue; }
  size=$(du -sm "$p" | cut -f1)
  (( size > 5 )) && { echo "BIG  $n (${size} MB)"; continue; }
  if [[ $host == pc995-btw ]]; then
    dest=$repo/shared/$n
  else
    [[ -e $repo/shared/$n ]] && diff -rq "$p" "$repo/shared/$n" >/dev/null && continue
    dest=$repo/hosts/$host/apps/$n
    [[ $n =~ ^(niri|kitty|rofi|wallust)$ ]] && { echo "MERGE BY HAND $n"; continue; }
  fi
  [[ -e $dest ]] && continue
  echo "COPY $n -> ${dest#$repo/}"
  [[ $1 == go ]] && { mkdir -p "${dest%/*}"; cp -a "$p" "$dest"; }
done