#!/usr/bin/env bash
# =====================================================================
#  BrutJS installer - by Brut Security | THINK OFFENSIVE
#  Usage:  ./installer.sh            install
#          ./installer.sh --uninstall
#  Run as a normal user (uses sudo only where needed).
# =====================================================================
set -o pipefail

OR=$'\e[38;5;208m'; GN=$'\e[38;5;82m'; RD=$'\e[38;5;196m'; YL=$'\e[38;5;220m'; BD=$'\e[1m'; NC=$'\e[0m'
[[ -t 1 ]] || { OR=""; GN=""; RD=""; YL=""; BD=""; NC=""; }
ok()   { printf '%s[+]%s %s\n' "$GN" "$NC" "$*"; }
log()  { printf '%s[*]%s %s\n' "$OR" "$NC" "$*"; }
warn() { printf '%s[!]%s %s\n' "$YL" "$NC" "$*"; }
err()  { printf '%s[-]%s %s\n' "$RD" "$NC" "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

_t="BrutJS Installer  |  Brut Security  |  THINK OFFENSIVE"
_W=$(( ${#_t} + 3 ))
bpad() { local p=$(( 2 + ($1 - $2) / 2 )); [[ $p -lt 0 ]] && p=0; printf '%*s' "$p" ''; }
_pad=$(bpad "$_W" 42); echo
while IFS= read -r _l; do printf '%s%s%s%s%s\n' "$_pad" "$OR" "$BD" "$_l" "$NC"; done <<'ART'
 ____   ____   _   _  _____      _  ____  
| __ ) |  _ \ | | | ||_   _|    | |/ ___| 
|  _ \ | |_) || | | |  | |   _  | |\___ \ 
| |_) ||  _ < | |_| |  | |  | |_| | ___) |
|____/ |_| \_\ \___/   |_|   \___/ |____/ 
ART
printf '\n%s%s⚡ %s%s\n\n' "$(bpad "$_W" $((3 + ${#_t})))" "$OR$BD" "$_t" "$NC"

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/brutjs.sh"
DEST="/usr/local/bin/brutjs"

# real user (when run through sudo)
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" 2>/dev/null | cut -d: -f6)"; REAL_HOME="${REAL_HOME:-$HOME}"

SUDO=""; [[ $EUID -ne 0 ]] && { have sudo && SUDO="sudo" || { err "sudo not found - run as root"; exit 1; }; }

if [[ "$1" == "--uninstall" ]]; then
  log "Removing BrutJS"
  $SUDO rm -f "$DEST"
  rm -rf "$REAL_HOME/.brutjs"
  ok "Removed $DEST and ~/.brutjs (Go tools in ~/go/bin were left in place)"
  exit 0
fi

if [[ ! -f "$SRC" ]]; then
  log "brutjs.sh not found locally - downloading from GitHub"
  SRC="$(mktemp)"
  curl -fsSL "https://raw.githubusercontent.com/Brut-Security/BrutJS/main/brutjs.sh" -o "$SRC" \
    || { err "download failed"; exit 1; }
fi

# 1. base packages
log "Installing base packages (git, curl, python3, pip)"
if   have apt-get; then $SUDO apt-get update -qq >/dev/null 2>&1; $SUDO apt-get install -y -qq git curl python3 python3-pip ca-certificates >/dev/null 2>&1
elif have dnf;     then $SUDO dnf install -y -q git curl python3 python3-pip >/dev/null 2>&1
elif have pacman;  then $SUDO pacman -S --noconfirm --needed git curl python python-pip >/dev/null 2>&1
elif have brew;    then brew install git curl python >/dev/null 2>&1
else warn "unknown package manager - make sure git, curl, python3, pip exist"; fi
ok "Base packages ready"

# 2. install the command
log "Installing command -> $DEST"
$SUDO install -m 0755 "$SRC" "$DEST" || { err "could not write $DEST"; exit 1; }
ok "brutjs installed"

# 3. PATH for Go / pip tools
for rc in "$REAL_HOME/.bashrc" "$REAL_HOME/.zshrc"; do
  [[ -f "$rc" ]] || continue
  if ! grep -q '# BrutJS' "$rc"; then
    printf '\n# BrutJS\nexport PATH="$PATH:$HOME/go/bin:$HOME/.local/bin:/usr/local/go/bin"\n' >> "$rc"
    ok "PATH added to $rc"
  fi
done

# 4. dependencies (as the real user so tools land in their home)
log "Installing tools: katana, subfinder, assetfinder, httpx, urlfinder, waybackurls, waymore, mantra, jsecret, SecretFinder"
if [[ $EUID -eq 0 && -n "$SUDO_USER" && "$SUDO_USER" != "root" ]]; then
  sudo -u "$SUDO_USER" -H "$DEST" -q --install-deps
else
  "$DEST" -q --install-deps
fi

echo
ok "Installation complete. Open a new terminal (or: source ~/.bashrc) and run:"
printf '    %sbrutjs -d example.com%s\n    %sbrutjs -d example.com -s -x%s\n    %sbrutjs --help%s\n\n' "$OR" "$NC" "$OR" "$NC" "$OR" "$NC"
