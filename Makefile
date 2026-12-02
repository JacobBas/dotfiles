# Entry points for setting up and maintaining this machine from the dotfiles.
# Run `make` (or `make help`) to list targets.
.DEFAULT_GOAL := help
SHELL := /bin/bash

.PHONY: help install link brew brew-check brew-usage export-secrets import-secrets check

help: ## List targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

install: ## New Mac: CLT, Homebrew, Brewfile, oh-my-zsh, links, nvim plugins
	./bootstrap.sh

link: ## (Re)create config symlinks only
	bash ./init_config.sh

brew: ## Install/upgrade everything in the Brewfile
	brew bundle --file ./Brewfile

brew-check: ## Show Brewfile drift: missing packages, and installed ones not listed
	@brew bundle check --file ./Brewfile --verbose || true
	@echo
	@echo "Installed but not in Brewfile (add them, or 'brew uninstall'):"
	@brew bundle cleanup --file ./Brewfile || true

brew-usage: ## Rank installed formulas by how often you run them (zsh history)
	./scripts/brew-usage.sh

export-secrets: ## OLD Mac: bundle ssh keys, aws config, secrets into an encrypted .dmg
	./scripts/export-secrets.sh

import-secrets: ## NEW Mac: install secrets from the mounted .dmg
	./scripts/import-secrets.sh /Volumes/dotfiles-secrets

check: ## Lint shell scripts and validate the Brewfile syntax
	bash -n bootstrap.sh init_config.sh scripts/*.sh
	zsh -n zsh/zshrc zsh/zprofile zsh/secrets.example.zsh
	@command -v shellcheck >/dev/null && shellcheck -S warning bootstrap.sh init_config.sh scripts/*.sh || echo "(shellcheck not installed; skipped)"
	HOMEBREW_NO_AUTO_UPDATE=1 brew bundle list --file ./Brewfile --all >/dev/null && echo "Brewfile parses"
