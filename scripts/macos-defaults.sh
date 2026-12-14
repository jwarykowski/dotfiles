#!/usr/bin/env bash
set -euo pipefail

# systemsetup needs sudo — prompt up front
sudo -v

# System-wide Preferences
defaults write -g ApplePressAndHoldEnabled -bool false
defaults write NSGlobalDomain KeyRepeat -int 1
defaults write NSGlobalDomain InitialKeyRepeat -int 10
defaults write com.apple.finder AppleShowAllFiles -bool true
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false
defaults write com.apple.finder _FXShowPosixPathInTitle -bool true
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide-time-modifier -float 0.25

# Trackpad and Keyboard
defaults write -g com.apple.mouse.scaling 3
defaults write -g com.apple.trackpad.scaling 2

# Terminal
defaults write com.apple.Terminal StringEncodings -array 4
defaults write com.apple.Terminal "Default Window Settings" -string "Pro"
defaults write com.apple.Terminal "Startup Window Settings" -string "Pro"
defaults write com.apple.TextEdit RichText -int 0

# Energy Saver
sudo systemsetup -setcomputersleep Off > /dev/null

# Miscellaneous
defaults write com.apple.dock expose-animation-duration -float 0.1
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

# Spotlight: keep build and cache dirs out of the index (same list as Search Privacy)
spotlight_plist=/System/Volumes/Data/.Spotlight-V100/VolumeConfiguration.plist
sudo /usr/libexec/PlistBuddy -c "Print :Exclusions" "$spotlight_plist" > /dev/null 2>&1 ||
  sudo /usr/libexec/PlistBuddy -c "Add :Exclusions array" "$spotlight_plist"
for dir in "$HOME/development" "$HOME/Parallels" "$HOME/.cache" "$HOME/.npm" "$HOME/.gradle" "$HOME/.local/share"; do
  [ -d "$dir" ] || continue
  excluded=$(sudo /usr/libexec/PlistBuddy -c "Print :Exclusions" "$spotlight_plist" 2>/dev/null || true)
  if ! grep -qx "[[:space:]]*$dir" <<< "$excluded"; then
    sudo /usr/libexec/PlistBuddy -c "Add :Exclusions: string $dir" "$spotlight_plist"
  fi
done
sudo killall mds > /dev/null 2>&1 || true

# Restart affected apps
killall Finder || true
killall Dock || true
