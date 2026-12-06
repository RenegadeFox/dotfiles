#!/bin/zsh --no-rcs
# =============================================================================
# Installation script for macOS with zsh environment.
# =============================================================================
# Fail early if errors are found
set -euo pipefail

# ========= #
# VARIABLES #
# ========= #

# --- Global Constants --- #
# Resolve install directory of this script
DOTFILES="${0:A:h}"
# Terminal profile name
TERM_PROFILE_NAME="FiraCode"
# Current date and time for backups
CURRENT_DATE_TIME=$(date +%Y-%m-%d_%H-%M-%S)

# --- Directories --- #
# Backup directory for existing configs with date and time
BACKUP_DIR="$HOME/.dotfiles_backup/$CURRENT_DATE_TIME"
# Plugins
PLUGINS_DIR="$DOTFILES/plugins"
# Fonts
FONTS_DIR="$DOTFILES/assets/fonts"
# Terminal profiles
TERM_DIR="$DOTFILES/assets/terminal"
# Links
LINKS_DIR="$DOTFILES/links"
# Installers
INSTALLERS_DIR="$DOTFILES/installers"
# OS-specific files
OS_DIR="$DOTFILES/os"
# Shell files, like aliases and the prompt
SHELL_DIR="$DOTFILES/shell"
# Config files
CONFIG_DIR="$DOTFILES/config"
# Work-related files or aliases
WORK_DIR="$DOTFILES/work"

# ================= #
# PARAMETER PARSING #
# ================= #
# --- Parse Install Flags --- #
local skip_terminal=false
local skip_fonts=false
local skip_starship=false
local skip_autosuggestions=false

zparseopts -D -E \
  -no-terminal=opt_nt \
  -no-fonts=opt_nf \
  -no-starship=opt_ns \
  -no-autosuggest=opt_na \
  -help=opt_help

[[ -n "$opt_nt" ]] && skip_terminal=true
[[ -n "$opt_nf" ]] && skip_fonts=true
[[ -n "$opt_ns" ]] && skip_starship=true
[[ -n "$opt_na" ]] && skip_autosuggestions=true

# Display help message if help flag is passed
if [[ -n "$opt_help" ]]; then
  cat << EOF
Usage: install.sh [options]

Options:
  --no-terminal    Skip Terminal.app profile setup
  --no-fonts       Skip font installation
  --no-starship    Skip Starship installation
  --no-autosuggest Skip installing zsh-autosuggestions
  --help           Show this message
EOF
  exit 0
fi

# --- Setup Required Directories --- #
echo "Setting up required directories..."

# Ensure ~/.config exists
mkdir -p "$HOME/.config"
# Create the backup directory
mkdir -p "$BACKUP_DIR"
# Create user fonts directory if it doesn't exist
mkdir -p "$HOME/Library/Fonts"
# Create the local bin directory if it doesn't exist
mkdir -p "$HOME/.local/bin"

# --- Backup Old Config Files --- #
echo "Backing up current config files..."

# Backup current .zshrc and startship.toml configs if they exist
if [ -e "$HOME/.zshrc" ]; then
  mv "$HOME/.zshrc" "$BACKUP_DIR/zshrc.backup"
fi
if [ -e "$HOME/.config/starship.toml" ]; then
  mv "$HOME/.config/starship.toml" "$BACKUP_DIR/starship.toml.backup"
fi

# --- Install zsh-autosuggestions --- #
# https://github.com/zsh-users/zsh-autosuggestions
if [[ "$skip_autosuggestions" == false ]]; then
  if [ -d "$PLUGINS_DIR/zsh-autosuggestions" ]; then
    echo "zsh-autosuggestions already installed"
  else
    git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions "$PLUGINS_DIR/zsh-autosuggestions"
  fi
fi

# --- Install Config Files --- #
echo "Installing config files..."

# Render zshrc with the actual DOTFILES path baked in
sed "s|__DOTFILES_PATH__|$DOTFILES|g" "$SHELL_DIR/zshrc" > "$SHELL_DIR/zshrc.generated"

# Symlink config files
# ln -sf "$DOTFILES/zsh/zshrc" "$HOME/.zshrc"
ln -sf "$SHELL_DIR/zshrc.generated" "$HOME/.zshrc"
ln -sf "$CONFIG_DIR/starship/starship.toml" "$HOME/.config/starship.toml"

# --- Install Starship and Associated Files --- #
if [[ "$skip_fonts" == false ]]; then
  echo "Installing fonts..."

  # Copy font(s) to user's fonts directory
  cp "$FONTS_DIR"/*.ttf "$HOME/Library/Fonts/"
fi

if [[ "$skip_starship" == false ]]; then
  echo "Installing Starship..."

  # Install Starship unattended in user's local bin directory
  curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
fi

# --- Configure Terminal with Profile --- #
if [[ "$skip_terminal" == false ]]; then
  echo "Installing Terminal profiles..."

  # Register the Terminal profile and set it as default
  # Sleep between to allow Terminal to register it properly first
  open "$TERM_DIR/$TERM_PROFILE_NAME.terminal"
  sleep 1
  defaults write com.apple.Terminal "Default Window Settings" -string "$TERM_PROFILE_NAME"
  defaults write com.apple.Terminal "Startup Window Settings" -string "$TERM_PROFILE_NAME"
fi
