#!/usr/bin/env bash
#
# Fresh-install setup script for Arch/CachyOS Linux systems.
# Installs everything listed in linux-packages.md and stows the dotfiles.
# See linux-packages.md and README.md for anything this script can't automate.
#
# Usage: ./install-linux.sh [--dry-run|-n]

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DRY_RUN=false
for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=true ;;
    --help|-h)
      echo "Usage: $0 [--dry-run|-n]"
      echo "  --dry-run, -n   Print what would happen without changing anything"
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

log() { printf '\n\033[1;34m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$1"; }

# Runs a command for real, or just prints it, depending on --dry-run.
run() {
  if $DRY_RUN; then
    printf '\033[2m[dry-run] %s\033[0m\n' "$*"
  else
    "$@"
  fi
}

if $DRY_RUN; then
  warn "Dry run — no packages will be installed, no files will be changed"
fi

if [[ ! -f /etc/pacman.conf ]]; then
  echo "This script is for Arch-based (pacman) systems only." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Package lists (kept in sync with linux-packages.md)
# ---------------------------------------------------------------------------

PACMAN_PACKAGES=(
  discord
  ghostty
  legcord-bin
  obsidian
  proton-pass
  protonplus
  zen-browser-bin
  bat
  docker
  eza
  fzf
  github-cli
  stow
  starship
  paru
  ttf-jetbrains-mono-nerd
  zoxide
  zsh-autosuggestions
  zsh-syntax-highlighting
)

AUR_PACKAGES=(
  kanata
  kanata-tray-bin
  opendeck-bin
  visual-studio-code-bin
)

# name -> "flatpak-app-id|remote-name|remote-url" (remote-url empty = flathub/already configured)
FLATPAK_APPS=(
  "bambu-studio|com.bambulab.BambuStudio|flathub|"
  "beacn-utility|io.github.beacn_on_linux.beacn-utility|beacn-on-linux|https://beacn-on-linux.github.io/beacn-utility-repo/flatpak"
  "pipeweaver|io.github.pipeweaver|pipeweaver|https://pipeweaver.github.io/pipeweaver-repo/flatpak"
)

ALL_STOW_PACKAGES=(
  autostart
  ghostty
  hypr
  kanata
  kanata-tray
  noctalia
  opendeck
  scripts
  starship
  uwsm
  wallpapers
  waybar
  wezterm
  wlogout
  zsh
)

# ---------------------------------------------------------------------------
# System update + pacman packages
# ---------------------------------------------------------------------------

log "Updating system and installing pacman packages"
run sudo pacman -Syu --needed "${PACMAN_PACKAGES[@]}"

# ---------------------------------------------------------------------------
# AUR packages (paru)
# ---------------------------------------------------------------------------

log "Installing AUR packages"
run paru -S --needed "${AUR_PACKAGES[@]}"

# ---------------------------------------------------------------------------
# Flatpak
# ---------------------------------------------------------------------------

log "Setting up Flatpak"
if ! flatpak remote-list | grep -q '^flathub'; then
  run flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
fi

for entry in "${FLATPAK_APPS[@]}"; do
  IFS='|' read -r name app_id remote remote_url <<<"$entry"
  if [[ -n "$remote_url" ]] && ! flatpak remote-list | grep -q "^${remote}"; then
    log "Adding flatpak remote '$remote' for $name"
    run flatpak remote-add --if-not-exists "$remote" "$remote_url"
  fi
  log "Installing $name ($app_id)"
  run flatpak install -y "$remote" "$app_id"
done

# ---------------------------------------------------------------------------
# nvm + node (not via pacman — .zprofile expects ~/.nvm/nvm.sh)
# ---------------------------------------------------------------------------

log "Installing nvm + Node"
export NVM_DIR="$HOME/.nvm"
if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then
  if $DRY_RUN; then
    printf '\033[2m[dry-run] curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.7/install.sh | bash\033[0m\n'
  else
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.7/install.sh | bash
  fi
else
  echo "nvm already installed, skipping"
fi
if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  run nvm install --lts
else
  $DRY_RUN && printf '\033[2m[dry-run] nvm install --lts\033[0m\n'
fi

# ---------------------------------------------------------------------------
# Proton Pass CLI (official install script, not AUR/Flatpak)
# ---------------------------------------------------------------------------

log "Installing Proton Pass CLI"
if ! command -v pass-cli >/dev/null 2>&1; then
  if $DRY_RUN; then
    printf '\033[2m[dry-run] curl -fsSL https://proton.me/download/pass-cli/install.sh | bash\033[0m\n'
  else
    curl -fsSL https://proton.me/download/pass-cli/install.sh | bash
  fi
else
  echo "pass-cli already installed, skipping"
fi

# ---------------------------------------------------------------------------
# Choose which dotfiles packages to stow
# ---------------------------------------------------------------------------

log "Choose dotfiles packages to stow"
STOW_PACKAGES=()
if command -v fzf >/dev/null 2>&1; then
  mapfile -t STOW_PACKAGES < <(printf '%s\n' "${ALL_STOW_PACKAGES[@]}" |
    fzf --multi --height=60% --border \
        --header 'TAB to toggle, CTRL-A to select all, ENTER to confirm (blank = all)' \
        --bind 'ctrl-a:select-all')
  if [[ ${#STOW_PACKAGES[@]} -eq 0 ]]; then
    STOW_PACKAGES=("${ALL_STOW_PACKAGES[@]}")
  fi
else
  echo "Available packages:"
  i=1
  for p in "${ALL_STOW_PACKAGES[@]}"; do
    printf '  %2d) %s\n' "$i" "$p"
    i=$((i + 1))
  done
  read -rp "Numbers to stow, space-separated (blank = all): " nums
  if [[ -z "$nums" ]]; then
    STOW_PACKAGES=("${ALL_STOW_PACKAGES[@]}")
  else
    for n in $nums; do
      STOW_PACKAGES+=("${ALL_STOW_PACKAGES[$((n - 1))]}")
    done
  fi
fi

# ---------------------------------------------------------------------------
# Stow dotfiles (backing up any pre-existing real files in the way, since
# stow refuses to overwrite anything that isn't already its own symlink)
# ---------------------------------------------------------------------------

cd "$DOTFILES_DIR"
BACKUP_SUFFIX=".bak-$(date +%Y%m%d%H%M%S)"
BACKED_UP=()

for pkg in "${STOW_PACKAGES[@]}"; do
  log "Stowing $pkg"

  conflicts="$(stow -n "$pkg" 2>&1 | sed -n 's/.*over existing target \(.*\) since.*/\1/p')" || true
  if [[ -n "$conflicts" ]]; then
    while IFS= read -r rel; do
      [[ -z "$rel" ]] && continue
      target="$HOME/$rel"
      if [[ -e "$target" && ! -L "$target" ]]; then
        if $DRY_RUN; then
          printf '\033[2m[dry-run] would back up ~/%s -> ~/%s%s\033[0m\n' "$rel" "$rel" "$BACKUP_SUFFIX"
        else
          warn "Backing up existing ~/$rel -> ~/$rel$BACKUP_SUFFIX"
          mv "$target" "$target$BACKUP_SUFFIX"
          BACKED_UP+=("~/$rel$BACKUP_SUFFIX")
        fi
      fi
    done <<<"$conflicts"
  fi

  if $DRY_RUN; then
    stow -n -v "$pkg" 2>&1 | sed 's/^/[dry-run] /' || true
  else
    stow "$pkg"
  fi
done

# ---------------------------------------------------------------------------
# git config
# ---------------------------------------------------------------------------

log "Checking git config"
if ! git config --global user.name >/dev/null 2>&1; then
  if $DRY_RUN; then
    echo "[dry-run] would prompt for and set git user.name"
  else
    read -rp "git user.name: " git_name
    git config --global user.name "$git_name"
  fi
fi
if ! git config --global user.email >/dev/null 2>&1; then
  if $DRY_RUN; then
    echo "[dry-run] would prompt for and set git user.email"
  else
    read -rp "git user.email: " git_email
    git config --global user.email "$git_email"
  fi
fi

# ---------------------------------------------------------------------------
# Docker
# ---------------------------------------------------------------------------

log "Enabling Docker"
run sudo systemctl enable --now docker.service
if ! groups "$USER" | grep -q '\bdocker\b'; then
  run sudo usermod -aG docker "$USER"
  warn "Added $USER to the docker group — log out and back in for this to take effect"
fi

# ---------------------------------------------------------------------------
# Manual steps
# ---------------------------------------------------------------------------

log "Done. A few things still need doing manually:"
cat <<'EOF'

  - cider: needs a third-party pacman repo + GPG key trust first.
    See the "Cider" section of README.md, then: sudo pacman -S cider

  - Log in to: Proton Pass, Zen, Discord, and GitHub (gh auth login)

  - Restart your shell (or log out/in) to pick up nvm, docker group, and stowed configs

EOF

if [[ ${#BACKED_UP[@]} -gt 0 ]]; then
  warn "Pre-existing files were moved aside before stowing (diff/remove as needed):"
  printf '  %s\n' "${BACKED_UP[@]}"
fi
