#!/usr/bin/env bash
set -euo pipefail

adopt=false
packages=false
profile=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --adopt)    adopt=true; shift ;;
    --packages) packages=true; shift ;;
    --profile)  profile="${2:?--profile needs personal or work}"; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

# detect os
os="$(uname -s | tr '[:upper:]' '[:lower:]')"
case "$os" in
    darwin) platform="mac";    pkg_platform="mac" ;;
    linux)  platform="linux";  pkg_platform="fedora" ;;
    *)      echo "unsupported os: $os" >&2; exit 1 ;;
esac

echo "detected platform: $platform"

# location of dotfiles repo
dotfiles_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$dotfiles_dir"

# install packages if requested
if [[ "$packages" == "true" ]]; then
  pkg_script="$dotfiles_dir/scripts/install-packages-$pkg_platform.sh"
  if [[ -f "$pkg_script" ]]; then
    echo "installing packages for $pkg_platform..."
    bash "$pkg_script"
  else
    echo "no package script found at $pkg_script" >&2
  fi
fi

# make sure stow is installed
if ! command -v stow >/dev/null 2>&1; then
    echo "gnu stow is not installed. please install it first:"
    if [ "$platform" = "mac" ]; then
        echo "  brew install stow"
    else
        echo "  sudo dnf install stow    # fedora"
        echo "  sudo apt install stow    # debian/ubuntu"
    fi
    exit 1
fi


# --no-folding: link files, never whole directories, so anything an app writes
# into its config dir (sockets, logs, plugins, tokens) stays out of the repo
stow_flags=(-v --no-folding --restow)
# claude code: the shared ~/.claude/CLAUDE.md imports this machine's
# untracked CLAUDE.local.md, so work rules never land in this public repo.
# created once, never overwritten
claude_local="$HOME/.claude/CLAUDE.local.md"
if [[ ! -e "$claude_local" ]]; then
  mkdir -p "$HOME/.claude"
  case "$profile" in
    personal) echo "@~/.claude/CLAUDE.personal.md" > "$claude_local" ;;
    work)     printf '# Work machine\n\n<!-- work-only rules: repos, tickets, signing, attribution -->\n' > "$claude_local" ;;
    *)        printf '<!-- machine-specific rules; see install.sh --profile -->\n' > "$claude_local" ;;
  esac
  echo "created $claude_local${profile:+ ($profile)}"
fi

if [[ "$adopt" == "true" ]]; then
  stow_flags=(-v --no-folding --adopt)
fi

# always stow "common" if it exists
if [ -d "common" ]; then
    echo "stowing common configs..."
    stow "${stow_flags[@]}" common
fi

# stow platform-specific configs
if [ -d "$platform" ]; then
    echo "stowing $platform configs..."
    stow "${stow_flags[@]}" "$platform"
fi

# user services shipped in the platform package
services=(herdr-todo-sync sysdoctor yubikey-touch-detector)
if [[ "$platform" == "linux" ]] && command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload || true
  for service in "${services[@]}"; do
    unit="$service.service"
    [[ -f "$HOME/.config/systemd/user/$service.timer" ]] && unit="$service.timer"
    systemctl --user enable --now "$unit" ||
      echo "could not enable $service (no user session?)" >&2
  done
elif [[ "$platform" == "mac" ]]; then
  for service in "${services[@]}"; do
    label="io.warykowski.$service"
    # bootstrap fails when already loaded; restart it then so changes apply
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$label.plist" 2>/dev/null ||
      launchctl kickstart -k "gui/$(id -u)/$label" ||
      echo "could not load $label" >&2
  done
fi

if [[ "$adopt" == "true" ]]; then
  echo "adopted files were moved into the repo; review with: git -C $dotfiles_dir diff"
fi

echo "thy dotfiles be stowed for $platform"
