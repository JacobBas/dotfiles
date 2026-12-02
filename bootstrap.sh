#!/bin/bash
# =============================================================================
# bootstrap.sh — take a brand-new Mac to a working dev environment.
# =============================================================================
# Safe to re-run: every step checks whether its work is already done.
#
#   1. Xcode Command Line Tools (git, make, compilers)
#   2. Homebrew (Apple Silicon prefix /opt/homebrew)
#   3. Everything in ./Brewfile via `brew bundle`
#   4. oh-my-zsh + the zsh-autosuggestions / zsh-syntax-highlighting plugins
#   5. init_config.sh: symlink nvim, ghostty, zsh, git, ssh, Claude, Codex config
#   6. Neovim plugins (lazy.nvim) installed headlessly
#
# Usage:  ./bootstrap.sh            (or `make install`)
# Secrets are deliberately not handled here; see README "Secrets".
# =============================================================================
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DOTFILES_DIR"

BLUE='\033[0;34m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
step() { echo -e "\n${BLUE}==>${NC} $1"; }
ok()   { echo -e "${GREEN}  ✓${NC} $1"; }
warn() { echo -e "${YELLOW}  !${NC} $1"; }

# Steps whose failure should not stop the rest, reported at the end.
FAILED_STEPS=()

# --- 1. Xcode Command Line Tools ---------------------------------------------
step "Xcode Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
    ok "already installed"
else
    # The installer is a GUI prompt that runs asynchronously; there is no
    # reliable way to block on it, so stop and ask for a re-run.
    xcode-select --install || true
    warn "Finish the Command Line Tools installer, then re-run ./bootstrap.sh"
    exit 1
fi

# --- 2. Homebrew -------------------------------------------------------------
step "Homebrew"
if [[ -x /opt/homebrew/bin/brew ]]; then
    ok "already installed"
else
    # Official installer (https://brew.sh). NONINTERACTIVE skips the
    # "press RETURN" prompt; it still asks for your sudo password once.
    NONINTERACTIVE=1 /bin/bash -c \
        "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
# Make brew usable for the rest of this script (zsh/zprofile does it for shells).
eval "$(/opt/homebrew/bin/brew shellenv)"

# --- 3. Brewfile ---------------------------------------------------------------
step "Installing Brewfile packages (this takes a while the first time)"
# A single failed cask (e.g. an app already installed by IT) makes
# `brew bundle` exit non-zero; record it and carry on.
if brew bundle --file "$DOTFILES_DIR/Brewfile"; then
    ok "Brewfile satisfied"
else
    FAILED_STEPS+=("brew bundle (scroll up for the failing package)")
fi

# --- 4. oh-my-zsh ------------------------------------------------------------
step "oh-my-zsh"
# Cloned directly rather than via the official install script, which would
# replace ~/.zshrc and try to chsh.
ZSH_DIR="$HOME/.oh-my-zsh"
if [[ -d "$ZSH_DIR" ]]; then
    ok "already installed"
else
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$ZSH_DIR"
fi

clone_plugin() {
    local name="$1" url="$2"
    local dest="$ZSH_DIR/custom/plugins/$name"
    if [[ -d "$dest" ]]; then
        ok "$name already present"
    else
        git clone --depth=1 "$url" "$dest"
    fi
}
clone_plugin zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions.git
clone_plugin zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git

# --- 5. Symlinks ---------------------------------------------------------------
step "Linking configuration (init_config.sh)"
if bash "$DOTFILES_DIR/init_config.sh"; then
    ok "configuration linked"
else
    FAILED_STEPS+=("init_config.sh")
fi

# --- 6. Neovim plugins -------------------------------------------------------
step "Neovim plugins"
if command -v nvim >/dev/null 2>&1; then
    # lazy.nvim bootstraps itself on first start; "Lazy! restore" installs the
    # exact commits pinned in nvim/lazy-lock.json and waits for completion.
    if nvim --headless "+Lazy! restore" +qa; then
        ok "plugins restored from lazy-lock.json"
    else
        FAILED_STEPS+=("nvim Lazy restore (open nvim and run :Lazy)")
    fi
else
    FAILED_STEPS+=("neovim not on PATH")
fi

# --- Summary -----------------------------------------------------------------
step "Done"
if [[ ${#FAILED_STEPS[@]} -gt 0 ]]; then
    warn "Steps that need attention:"
    for s in "${FAILED_STEPS[@]}"; do echo "     - $s"; done
fi

cat <<'EOF'

Manual follow-ups (see README "New Mac checklist"):
  1. Fill in ~/.config/zsh/secrets.zsh (or import it, see README "Secrets")
  2. gh auth login              # GitHub CLI + git https credentials
  3. aws sso login --profile <profile>
  4. claude / codex             # sign in to each CLI once
  5. Open a new Ghostty window so the new ~/.zshrc is loaded
EOF
