#!/usr/bin/env bash
set -euo pipefail

GIT_USER_NAME="${GIT_USER_NAME:-}"
GIT_USER_EMAIL="${GIT_USER_EMAIL:-}"
SSH_KEY_NAME="${SSH_KEY_NAME:-martinko-ed25519-2026}"
SSH_KEY_PATH="$HOME/.ssh/${SSH_KEY_NAME}"
SSH_PUB_KEY="${SSH_KEY_PATH}.pub"

need_cmd() { command -v "$1" >/dev/null 2>&1; }

# 1. Install git, gh, and optional lazygit
install_packages() {
  if need_cmd pacman; then
    sudo pacman -S --needed --noconfirm git github-cli
    need_cmd lazygit || sudo pacman -S --needed --noconfirm lazygit || true
  elif need_cmd dnf; then
    sudo dnf install -y git gh
    need_cmd lazygit || true
  elif need_cmd apt-get; then
    sudo apt-get update
    sudo apt-get install -y git curl gpg
    if ! need_cmd gh; then
      sudo mkdir -p -m 755 /etc/apt/keyrings
      curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
      sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
      echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages/apt-packages ./" \
        | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
      sudo apt-get update
      sudo apt-get install -y gh
    fi
  else
    echo "Unsupported package manager. Install git and gh manually." >&2
    exit 1
  fi
}

# 2. Prompt for Git identity if not already set
ensure_git_identity() {
  local current_name current_email
  current_name="$(git config --global --get user.name || true)"
  current_email="$(git config --global --get user.email || true)"

  if [[ -z "$GIT_USER_NAME" ]]; then
    GIT_USER_NAME="$current_name"
  fi
  if [[ -z "$GIT_USER_EMAIL" ]]; then
    GIT_USER_EMAIL="$current_email"
  fi

  if [[ -z "$GIT_USER_NAME" ]]; then
    read -rp "Git user.name: " GIT_USER_NAME
  fi
  if [[ -z "$GIT_USER_EMAIL" ]]; then
    read -rp "Git user.email: " GIT_USER_EMAIL
  fi

  git config --global user.name "$GIT_USER_NAME"
  git config --global user.email "$GIT_USER_EMAIL"
  git config --global init.defaultBranch main
}

# 3. Ensure ed25519 SSH key exists
ensure_ssh_key() {
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"

  if [[ ! -f "$SSH_KEY_PATH" ]]; then
    ssh-keygen -t ed25519 -C "${GIT_USER_EMAIL:-$SSH_KEY_NAME}" -f "$SSH_KEY_PATH"
  fi
}

# 4. Authenticate gh & upload auth SSH key
ensure_gh_auth() {
  if ! gh auth status >/dev/null 2>&1; then
    gh auth login -p ssh -w
  fi
  gh config set -h github.com git_protocol ssh
  gh ssh-key add "$SSH_PUB_KEY" --title "$SSH_KEY_NAME" 2>/dev/null || true
}

# 5. Configure SSH commit signing & upload signing key
ensure_ssh_signing() {
  git config --global gpg.format ssh
  git config --global user.signingkey "$SSH_PUB_KEY"
  git config --global commit.gpgsign true

  if ! gh ssh-key add "$SSH_PUB_KEY" --type signing --title "$SSH_KEY_NAME" 2>/dev/null; then
    gh auth refresh -h github.com -s admin:ssh_signing_key
    gh ssh-key add "$SSH_PUB_KEY" --type signing --title "$SSH_KEY_NAME"
  fi
}

install_packages
ensure_git_identity
ensure_ssh_key
ensure_gh_auth
ensure_ssh_signing

echo "Done. Verify with: ssh -T git@github.com && git config --global --list"
