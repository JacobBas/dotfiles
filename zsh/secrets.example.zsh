# =============================================================================
# Template for ~/.config/zsh/secrets.zsh  (NOT committed; ~/.zshrc sources it)
# =============================================================================
# init_config.sh copies this template to ~/.config/zsh/secrets.zsh with mode
# 600 if that file does not exist yet. Put real values there, never here.
#
# One `export NAME="value"` per line: API tokens, package-registry credentials,
# cloud keys. Prefer issuing a fresh token for a new machine over copying an
# old one, and revoke the old one once the new machine works.
# =============================================================================

# export SOME_API_TOKEN=""

# Note: an exported GITHUB_TOKEN overrides `gh auth login`. If `gh` reports
# "Bad credentials", that token has expired. Prefer leaving it unset and using
# `gh auth login` plus `gh auth token` where a tool needs a token.
# export GITHUB_TOKEN=""
