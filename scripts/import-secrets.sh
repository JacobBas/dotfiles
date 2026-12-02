#!/bin/bash
# =============================================================================
# import-secrets.sh — run on the NEW Mac to install what export-secrets.sh made.
# =============================================================================
# Usage: scripts/import-secrets.sh /Volumes/dotfiles-secrets
#
# Never overwrites an existing file: if a destination already exists it is
# reported and skipped, so re-running is safe. Permissions are set the way
# ssh and the shell expect (700 dirs, 600 files).
# =============================================================================
set -euo pipefail

SRC="${1:-/Volumes/dotfiles-secrets}"
if [[ ! -d "$SRC" ]]; then
    echo "Open dotfiles-secrets.dmg first, or pass its mount path." >&2
    exit 1
fi

install_file() {
    local src="$1" dest="$2"
    [[ -f "$src" ]] || return 0
    if [[ -e "$dest" && ! -L "$dest" ]]; then
        echo "  = $dest exists, left alone"
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
    chmod 600 "$dest"
    echo "  + $dest"
}

mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
for f in "$SRC"/ssh/*; do
    [[ -f "$f" ]] || continue
    install_file "$f" "$HOME/.ssh/$(basename "$f")"
    # Public keys and known_hosts may be world-readable.
    case "$f" in *.pub|*/known_hosts) chmod 644 "$HOME/.ssh/$(basename "$f")" ;; esac
done

mkdir -p "$HOME/.aws" && chmod 700 "$HOME/.aws"
install_file "$SRC/aws/config" "$HOME/.aws/config"
install_file "$SRC/gitconfig.local" "$HOME/.gitconfig.local"
install_file "$SRC/secrets.zsh" "$HOME/.config/zsh/secrets.zsh"
install_file "$SRC/zshrc.local" "$HOME/.zshrc.local"
install_file "$SRC/CLAUDE.local.md" "$HOME/.claude/CLAUDE.local.md"

# Load private keys into the macOS keychain-backed agent so pushes work now.
for key in "$HOME"/.ssh/id_*; do
    [[ "$key" == *.pub ]] && continue
    [[ -f "$key" ]] && ssh-add --apple-use-keychain "$key" 2>/dev/null || true
done

echo
echo "Done. Eject the image and delete dotfiles-secrets.dmg from both Macs."
