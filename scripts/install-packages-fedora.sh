#!/usr/bin/env bash
set -euo pipefail

log() { echo "==> $*"; }
installed() { command -v "$1" >/dev/null 2>&1; }

# --- system packages ---
log "installing dnf packages..."
sudo dnf install -y \
  bat \
  btop \
  clang \
  clang-tools-extra \
  cmake \
  direnv \
  eza \
  fd-find \
  fzf \
  gcc \
  gh \
  ghostscript \
  git \
  git-delta \
  gnome-connections \
  gnome-shell-extension-appindicator \
  gpgme-devel \
  ImageMagick \
  jq \
  lua-devel \
  luarocks \
  make \
  neovim \
  newsboat \
  ninja-build \
  nmap-ncat \
  p7zip \
  pinentry-gnome3 \
  protobuf-compiler \
  pv \
  python3 \
  python3-pip \
  python3-ruff \
  ripgrep \
  ShellCheck \
  shfmt \
  stow \
  texlive-scheme-basic \
  tldr \
  unzip \
  yt-dlp \
  zoxide \
  zsh

# --- berkeley mono: licensed, so it can't be downloaded here ---
# not grep -q: it exits early, fc-list gets SIGPIPE and pipefail reports a miss
if ! fc-list : family | grep "Berkeley Mono" >/dev/null; then
  log "berkeley mono missing: copy its .otf/.ttf files to ~/.local/share/fonts and run fc-cache -f"
fi

# --- gnome: appindicator (tray icons) ---
# gsettings, not gnome-extensions enable: the shell only sees a new extension
# after the next login
appindicator=appindicatorsupport@rgcjonas.gmail.com
if installed gsettings; then
  enabled=$(gsettings get org.gnome.shell enabled-extensions)
  if [[ "$enabled" != *"'$appindicator'"* ]]; then
    log "enabling appindicator extension..."
    if [[ "$enabled" == "@as []" || "$enabled" == "[]" ]]; then
      enabled="['$appindicator']"
    else
      enabled="${enabled%]}, '$appindicator']"
    fi
    gsettings set org.gnome.shell enabled-extensions "$enabled"
  fi
fi

# --- lazygit (copr) ---
if ! installed lazygit; then
  log "installing lazygit..."
  sudo dnf copr enable -y atim/lazygit
  sudo dnf install -y lazygit
fi

# --- lazydocker (copr) ---
if ! installed lazydocker; then
  log "installing lazydocker..."
  sudo dnf copr enable -y atim/lazydocker
  sudo dnf install -y lazydocker
fi

# --- ghostty (copr) ---
if ! installed ghostty; then
  log "installing ghostty..."
  sudo dnf copr enable -y scottames/ghostty
  sudo dnf install -y ghostty
fi

# --- yazi (copr) ---
if ! installed yazi; then
  log "installing yazi..."
  sudo dnf copr enable -y lihaohong/yazi
  sudo dnf install -y yazi
fi

# --- hyprland (copr) + quickshell (fedora) ---
# a gdm session next to gnome; configs in linux/.config/hypr and quickshell
if ! installed Hyprland; then
  log "installing hyprland..."
  sudo dnf copr enable -y sdegler/hyprland
  sudo dnf install -y \
    hyprland \
    hypridle \
    hyprlock \
    hyprpaper \
    hyprpolkitagent \
    hyprshutdown \
    xdg-desktop-portal-hyprland
fi
sudo dnf install -y brightnessctl grim hyprpicker hyprsunset playerctl quickshell slurp tesseract wf-recorder wl-clipboard

# --- cloudflared (cloudflare repo): ssh to forgejo goes through its tunnel ---
if ! installed cloudflared; then
  log "installing cloudflared..."
  sudo dnf config-manager addrepo --from-repofile=https://pkg.cloudflare.com/cloudflared.repo
  sudo dnf install -y cloudflared
fi

# --- ladybird (its own repo, signed) ---
if ! rpm -q ladybird >/dev/null 2>&1; then
  log "installing ladybird..."
  [ -f /etc/yum.repos.d/ladybird.repo ] ||
    sudo dnf config-manager addrepo --from-repofile=https://rpm.ladybird.org/ladybird.repo
  sudo dnf install -y ladybird
fi

# --- signal: official appimage (no rpm); it updates itself after install ---
if [[ ! -x "$HOME/.local/bin/signal-desktop" ]]; then
  log "installing signal..."
  signal_tmp=$(mktemp -d)
  signal_url=https://updates.signal.org/desktop/signal-desktop.AppImage
  curl -fsSL "$signal_url" -o "$signal_tmp/signal-desktop.AppImage"
  curl -fsSL "$signal_url.gpg" -o "$signal_tmp/signal-desktop.AppImage.gpg"
  curl -fsSL https://updates.signal.org/static/desktop/appimage.asc -o "$signal_tmp/appimage.asc"
  # throwaway keyring; pin signal's signing key fingerprint
  mkdir -m700 "$signal_tmp/gnupg"
  GNUPGHOME="$signal_tmp/gnupg" gpg -q --import "$signal_tmp/appimage.asc"
  if ! GNUPGHOME="$signal_tmp/gnupg" gpg --status-fd 1 \
    --verify "$signal_tmp/signal-desktop.AppImage.gpg" "$signal_tmp/signal-desktop.AppImage" 2>/dev/null |
    grep "VALIDSIG 4B16B7232DFAA439AD791002EF9F501F13EED94C" >/dev/null; then
    echo "signal: appimage signature check failed" >&2
    exit 1
  fi
  install -m755 "$signal_tmp/signal-desktop.AppImage" "$HOME/.local/bin/signal-desktop"
  (cd "$signal_tmp" && "$HOME/.local/bin/signal-desktop" --appimage-extract 'usr/share/icons/*' >/dev/null)
  mkdir -p "$HOME/.local/share/icons"
  cp -r "$signal_tmp/squashfs-root/usr/share/icons/hicolor" "$HOME/.local/share/icons/"
  rm -rf "$signal_tmp"
  mkdir -p "$HOME/.local/share/applications"
  cat >"$HOME/.local/share/applications/signal-desktop.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Signal
Comment=Private messaging from your desktop
Exec=$HOME/.local/bin/signal-desktop %U
Icon=signal-desktop
StartupWMClass=signal
MimeType=x-scheme-handler/sgnl;x-scheme-handler/signalcaptcha;
Categories=Network;InstantMessaging;Chat;
DESKTOP
  if installed update-desktop-database; then
    update-desktop-database "$HOME/.local/share/applications"
  fi
fi

# --- rust ---
if ! installed rustup; then
  log "installing rust..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
fi
# --no-modify-path: cargo is only on PATH once .zshrc runs, so load it here
# shellcheck source=/dev/null
[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

# --- runtimes + npm globals (mise, see common/.config/mise/config.toml) ---
if ! installed mise; then
  log "installing mise..."
  sudo dnf copr enable -y jdxcode/mise
  sudo dnf install -y mise
fi
# ruby builds from source
sudo dnf install -y libffi-devel libyaml-devel openssl-devel readline-devel zlib-ng-compat-devel
# packages run before stow, so point mise at the repo's config
log "installing mise tools..."
MISE_GLOBAL_CONFIG_FILE="$(cd "$(dirname "$0")/.." && pwd)/common/.config/mise/config.toml"
export MISE_GLOBAL_CONFIG_FILE
# npm: tools need node first
mise install node
mise install

# --- roslyn (c# lsp): a dotnet tool; mason's nuget install trips on extra feeds ---
if [[ ! -x "$HOME/.dotnet/tools/roslyn-language-server" ]]; then
  log "installing roslyn-language-server..."
  mise exec dotnet -- dotnet tool install -g roslyn-language-server --prerelease --ignore-failed-sources
fi

# --- hyprland extras built from source ---
# clipboard history; not packaged for fedora 43
if ! installed cliphist; then
  log "installing cliphist..."
  GOBIN="$HOME/.local/bin" mise exec go -- go install go.senan.xyz/cliphist@latest
fi

# screenshot annotation
if ! installed satty; then
  log "installing satty..."
  sudo dnf install -y gtk4-devel libadwaita-devel libepoxy-devel
  cargo install --locked satty
fi

# --- zsa moonlander: udev access, keymapp, kontroll ---
# hidraw for oryx live training / keymapp api, stm32 dfu for flashing
zsa_rules=/etc/udev/rules.d/50-zsa.rules
if ! grep -q df11 "$zsa_rules" 2>/dev/null; then
  log "installing zsa udev rules..."
  sudo tee "$zsa_rules" >/dev/null <<'RULES'
KERNEL=="hidraw*", ATTRS{idVendor}=="3297", TAG+="uaccess"
SUBSYSTEMS=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", TAG+="uaccess"
RULES
  sudo udevadm control --reload
  sudo udevadm trigger
fi

if ! installed keymapp; then
  log "installing keymapp..."
  keymapp_tmp=$(mktemp -d)
  curl -fsSL https://oryx.nyc3.cdn.digitaloceanspaces.com/keymapp/keymapp-latest.tar.gz |
    tar -xz -C "$keymapp_tmp"
  install -m755 "$keymapp_tmp/keymapp" "$HOME/.local/bin/keymapp"
  install -Dm644 "$keymapp_tmp/icon.png" "$HOME/.local/share/icons/hicolor/256x256/apps/keymapp.png"
  rm -rf "$keymapp_tmp"
  mkdir -p "$HOME/.local/share/applications"
  cat >"$HOME/.local/share/applications/keymapp.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Keymapp
Comment=ZSA keyboard flashing and live layout
Exec=$HOME/.local/bin/keymapp
Icon=keymapp
Categories=Utility;
DESKTOP
fi

# start keymapp at login: kbd-layer needs its api running
mkdir -p "$HOME/.config/autostart"
cat >"$HOME/.config/autostart/keymapp.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Keymapp
Comment=ZSA keyboard API for kontroll (kbd-layer)
Exec=$HOME/.local/bin/keymapp
Icon=keymapp
X-GNOME-Autostart-enabled=true
NoDisplay=true
DESKTOP

# api on, autoconnect, start minimised; the db only exists after keymapp's
# first launch, and keymapp must be closed or it rewrites the values
keymapp_db="$HOME/.config/.keymapp/keymapp.sqlite3"
if [[ -f "$keymapp_db" ]] && ! pgrep -x keymapp >/dev/null; then
  log "configuring keymapp..."
  python3 - "$keymapp_db" <<'PY'
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
for key in ("api_enabled", "startup_autoconnect", "startup_minimized"):
    db.execute("update config set value='1' where key=?", (key,))
db.commit()
PY
fi

# kontroll ships macos binaries only; build it (needs protoc)
if ! installed kontroll; then
  log "installing kontroll..."
  cargo install --locked --git https://github.com/zsa/kontroll --tag 1.0.4
fi

# --- stylua ---
if ! installed stylua; then
  log "installing stylua..."
  sudo dnf install -y stylua 2>/dev/null || \
    cargo install stylua
fi

# --- luacheck (not packaged for recent fedora) ---
if ! installed luacheck; then
  log "installing luacheck..."
  sudo dnf install -y luacheck 2>/dev/null || \
    luarocks install --tree "$HOME/.local" luacheck
fi

# --- herdr ---
if ! installed herdr; then
  log "installing herdr..."
  curl -fsSL https://herdr.dev/install.sh | sh
fi

# --- herdr desktop app (and herdr-core if missing; the app updates itself after) ---
if ! installed herdr-app; then
  log "installing herdr app..."
  curl -fsSL https://releases.herdr.dev/app/install.sh | sh
fi

# --- proton pass cli (pass-clear) ---
if ! installed pass-cli; then
  log "installing pass-cli..."
  curl -fsSL https://proton.me/download/pass-cli/install.sh |
    PROTON_PASS_CLI_INSTALL_DIR="$HOME/.local/bin" bash
fi

# --- proton apps (rpms, in place of flatpaks) ---
"$(dirname "$0")/../linux/.local/bin/proton-apps"

# --- proton drive cli ---
"$(dirname "$0")/../common/.local/bin/proton-drive-update"

# --- openmono fonts ---
"$(dirname "$0")/../common/.local/bin/openmono-update"

# --- herdr plugins ---
if installed herdr; then
  log "installing herdr plugins..."
  herdr_plugins=$(herdr plugin list)
  # leave local dev checkouts (herdr plugin link) alone; install refuses them
  plugin_install() {
    if grep -q "local:.*/${1#*/}]" <<<"$herdr_plugins"; then
      log "skipping $1 (linked locally)"
      return
    fi
    herdr plugin install "$1" --yes
  }
  plugin_install paulbkim-dev/vim-herdr-navigation
  plugin_install cloudmanic/herdr-plus
  plugin_install natori-hrj/herdr-lazy
  plugin_install jwarykowski/herdr-keybars
  # shepherd builds with go, which only mise provides (not on PATH outside zsh)
  GOTOOLCHAIN=auto PATH="$(mise where go)/bin:$PATH" plugin_install jwarykowski/shepherd
fi

# --- shepherd cli (used by nvim-shepherd); reuse the plugin's build ---
shepherd_bin=$(compgen -G "$HOME/.config/herdr/plugins/github-installations/jwarykowski.herdr-shepherd-*/*/checkout/bin/shepherd" | tail -1 || true)
if [[ -n "$shepherd_bin" ]]; then
  log "linking shepherd..."
  ln -sf "$shepherd_bin" "$HOME/.local/bin/shepherd"
fi

log "fedora packages installed"
