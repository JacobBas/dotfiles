# =============================================================================
# Brewfile — everything a fresh Mac needs, installed with `brew bundle`.
# =============================================================================
# Pruned on 2026-12-02 to what was used in the previous three months
# (since 2026-09-02). "Used" means any of:
#   - typed in an interactive shell (~/.zsh_history)
#   - run by Claude Code or Codex on my behalf (agent session transcripts)
#   - opened as an app (macOS "last opened" date)
#   - required by something else in this repo (noted per line)
# Anything else was dropped. To find candidates later: `make brew-usage`.
#
#   make brew        # install / update everything below
#   make brew-check  # show what is installed but missing from this file
# =============================================================================

# --- Taps --------------------------------------------------------------------
tap "hashicorp/tap"           # terraform

# --- Shell & core CLI --------------------------------------------------------
brew "git"                    # newer than Apple's /usr/bin/git
brew "neovim"
brew "ripgrep"                # Telescope live_grep/find_files; heavy agent use
brew "jq"                     # used by claude/scripts statusline + notify hook
brew "go"
brew "node"                   # npm for frontend repos; Mason LSP installs

# --- Git / GitHub ------------------------------------------------------------
brew "gh"                     # also the git credential helper (git/gitconfig)
brew "lazygit"                # alias lg

# --- Containers --------------------------------------------------------------
cask "docker-desktop"         # docker / docker compose, incl. `make` test targets

# --- Python ------------------------------------------------------------------
brew "uv"                     # also manages Python interpreters
brew "poetry"

# --- Cloud, infra & services -------------------------------------------------
brew "awscli"                 # `aws sso login` for AWS SSO profiles
brew "hashicorp/tap/terraform"
brew "temporal"
brew "libpq"                  # psql (keg-only; PATH set in zsh/zshrc)

# --- Terminal & AI tools -----------------------------------------------------
cask "ghostty"
cask "claude"                 # Claude desktop app
cask "claude-code"            # Claude Code CLI
cask "codex"                  # Codex CLI (the Codex desktop app ships separately)

# --- Fonts -------------------------------------------------------------------
# Ghostty bundles Nerd Font symbols, so only the text font is needed.
cask "font-monaspace"         # ghostty/config: font-family = "Monaspace Neon"

# --- Desktop apps ------------------------------------------------------------
# A cask fails (and `brew bundle` reports it) if the app was already installed
# another way, e.g. by an IT-managed installer. That failure is harmless.
cask "rectangle"
