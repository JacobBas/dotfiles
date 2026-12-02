#!/bin/bash
# =============================================================================
# export-secrets.sh — run on the OLD Mac to carry secrets to the new one.
# =============================================================================
# Collects the files this repo deliberately does not commit into a
# password-protected, AES-256 encrypted disk image on the Desktop:
#
#   ssh/            ~/.ssh keys, known_hosts and config.local (config is in the repo)
#   aws/config      ~/.aws/config SSO profiles (no credentials file)
#   secrets.zsh     ~/.config/zsh/secrets.zsh, or, if it has no values yet,
#                   every `export NAME=...` line in the old ~/.zshrc whose name
#                   looks like a credential (TOKEN, KEY, SECRET, ...)
#   gitconfig.local ~/.gitconfig.local, if present
#   zshrc.local, CLAUDE.local.md   machine-local overlays, if present
#
# AirDrop the .dmg to the new Mac, open it (enter the password), then run
# scripts/import-secrets.sh /Volumes/dotfiles-secrets
# Delete the .dmg from both machines afterwards.
# =============================================================================
set -euo pipefail

OUT="$HOME/Desktop/dotfiles-secrets.dmg"
STAGE="$(mktemp -d)/dotfiles-secrets"
mkdir -p "$STAGE"
# Wipe the unencrypted staging copy whatever happens.
trap 'rm -rf "$(dirname "$STAGE")"' EXIT

copy_if_present() {
    local src="$1" dest="$2"
    if [[ -e "$src" ]]; then
        mkdir -p "$(dirname "$STAGE/$dest")"
        cp -R "$src" "$STAGE/$dest"
        echo "  + $dest"
    else
        echo "  - $src not found, skipped"
    fi
}

echo "Collecting secrets..."
mkdir -p "$STAGE/ssh"
for f in "$HOME"/.ssh/*; do
    case "$(basename "$f")" in
        config|agent|known_hosts.old) continue ;;   # config is tracked; agent is a socket dir
    esac
    [[ -f "$f" ]] && cp "$f" "$STAGE/ssh/" && echo "  + ssh/$(basename "$f")"
done

copy_if_present "$HOME/.aws/config" "aws/config"
copy_if_present "$HOME/.gitconfig.local" "gitconfig.local"
# Optional machine-local overlays for work settings kept out of the repo.
copy_if_present "$HOME/.zshrc.local" "zshrc.local"
copy_if_present "$HOME/.claude/CLAUDE.local.md" "CLAUDE.local.md"

# Use secrets.zsh only if it has at least one non-empty value; init_config.sh
# may have just created it as an empty template (only "" or ${VAR} values),
# in which case fall through
# to extracting from the old ~/.zshrc.
if grep -qE '^export [A-Z_]+="?[^"$[:space:]]+' "$HOME/.config/zsh/secrets.zsh" 2>/dev/null; then
    copy_if_present "$HOME/.config/zsh/secrets.zsh" "secrets.zsh"
else
    # First migration: the old ~/.zshrc (or its backup, if init_config.sh has
    # already replaced it with a symlink) still holds the exports inline.
    old_rc="$HOME/.zshrc"
    [[ -L "$old_rc" ]] && old_rc="$(ls -t "$HOME"/.zshrc.backup.* 2>/dev/null | head -1 || true)"
    if [[ -n "$old_rc" && -f "$old_rc" ]]; then
        # Any exported variable whose name looks like a credential.
        grep -E '^export [A-Z0-9_]*(TOKEN|KEY|SECRET|PASSWORD|USERNAME|_ID)[A-Z0-9_]*=' \
            "$old_rc" | sort -u > "$STAGE/secrets.zsh" || true
        echo "  + secrets.zsh ($(wc -l < "$STAGE/secrets.zsh" | tr -d ' ') exports from $old_rc)"
    fi
fi

rm -f "$OUT"
echo
echo "Creating encrypted image; hdiutil will ask you to choose a password."
# With -encryption and no -stdinpass, hdiutil prompts for the passphrase itself.
hdiutil create -encryption AES-256 -volname dotfiles-secrets \
    -srcfolder "$STAGE" -fs APFS -format UDZO "$OUT"

echo
echo "Wrote $OUT"
echo "AirDrop it to the new Mac, open it, then run:"
echo "  ~/dotfiles/scripts/import-secrets.sh /Volumes/dotfiles-secrets"
