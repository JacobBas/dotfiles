#!/bin/bash

# =============================================================================
# DOTFILES SETUP SCRIPT
# =============================================================================
# This script sets up symbolic links for Neovim, Ghostty, shell, git, ssh,
# Claude Code and Codex configuration
# on Unix systems (macOS and Linux)

set -e  # Exit on any error

echo "🚀 Setting up dotfiles configuration..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to create backup of existing config
create_backup() {
    local config_path="$1"
    local backup_path="${config_path}.backup.$(date +%Y%m%d_%H%M%S)"
    
    if [[ -e "$config_path" ]]; then
        print_warning "Existing configuration found at $config_path"
        print_status "Creating backup at $backup_path"
        mv "$config_path" "$backup_path"
    fi

    return 0
}

# Function to create symbolic link
create_symlink() {
    local source="$1"
    local target="$2"
    local target_dir="$(dirname "$target")"
    
    # Create target directory if it doesn't exist
    if [[ ! -d "$target_dir" ]]; then
        print_status "Creating directory: $target_dir"
        mkdir -p "$target_dir"
    fi
    
    # Leave already-correct links alone so this script is safe to rerun.
    if [[ -L "$target" ]]; then
        local current_target
        current_target="$(readlink "$target")"

        if [[ "$current_target" == "$source" ]]; then
            print_success "Already linked '$target' to '$source'"
            return 0
        fi

        print_warning "Existing symlink found at $target -> $current_target"
        rm "$target"
    else
        # Create backup if target exists
        create_backup "$target"
    fi
    
    # Create symbolic link
    print_status "Creating symbolic link: $source -> $target"
    ln -sf "$source" "$target"
    
    if [[ -L "$target" ]]; then
        print_success "Linked '$source' to '$target'"
    else
        print_error "Failed to create symbolic link: $source -> $target"
        return 1
    fi
}

# Function to setup Neovim configuration
setup_neovim() {
    print_status "Setting up Neovim configuration..."
    
    local nvim_source="$PWD/nvim"
    local nvim_target="$HOME/.config/nvim"
    
    if [[ ! -d "$nvim_source" ]]; then
        print_error "Neovim configuration directory not found: $nvim_source"
        return 1
    fi
    
    create_symlink "$nvim_source" "$nvim_target"
    
    # Check if Neovim is installed
    if ! command -v nvim &> /dev/null; then
        print_warning "Neovim is not installed. Please install it first:"
        echo "  macOS: brew install neovim"
        echo "  Linux: Follow https://github.com/neovim/neovim/wiki/Installing-Neovim"
    else
        print_success "Neovim configuration setup complete"
    fi
}

# Function to setup Ghostty configuration
setup_ghostty() {
    print_status "Setting up Ghostty configuration..."

    local ghostty_source="$PWD/ghostty"
    local ghostty_target="$HOME/.config/ghostty"

    if [[ ! -d "$ghostty_source" ]]; then
        print_warning "Ghostty configuration directory not found: $ghostty_source"
        print_status "Skipping Ghostty setup..."
        return 0
    fi

    create_symlink "$ghostty_source" "$ghostty_target"

    if ! command -v ghostty &> /dev/null; then
        print_warning "Ghostty is not installed. You can install it from:"
        echo "  https://ghostty.org/download"
    else
        print_success "Ghostty configuration setup complete"
    fi
}

# -----------------------------------------------------------------------------
# Home-directory dotfiles and AI-tool config
# -----------------------------------------------------------------------------
# Every pair below is "<path in repo>|<path in $HOME>". They are recorded in
# LINKED_PAIRS so verify_setup can check every link this script made.
LINKED_PAIRS=()

link_pair() {
    local source="$PWD/$1"
    local target="$2"

    if [[ ! -e "$source" ]]; then
        print_warning "Missing in repo, skipping: $1"
        return 0
    fi

    create_symlink "$source" "$target"
    LINKED_PAIRS+=("$source|$target")
}

# Copy a template to a private, uncommitted file only if that file is absent,
# so re-running never overwrites real secrets.
seed_private_file() {
    local template="$PWD/$1"
    local target="$2"

    if [[ -e "$target" ]]; then
        print_success "Keeping existing $target"
        return 0
    fi

    mkdir -p "$(dirname "$target")"
    cp "$template" "$target"
    chmod 600 "$target"
    print_warning "Created $target from template; fill in its values"
}

setup_shell() {
    print_status "Setting up zsh configuration..."
    link_pair "zsh/zshrc" "$HOME/.zshrc"
    link_pair "zsh/zprofile" "$HOME/.zprofile"
    seed_private_file "zsh/secrets.example.zsh" "$HOME/.config/zsh/secrets.zsh"
}

setup_git() {
    print_status "Setting up git configuration..."
    link_pair "git/gitconfig" "$HOME/.gitconfig"
    link_pair "git/ignore" "$HOME/.config/git/ignore"
    seed_private_file "git/gitconfig.local.example" "$HOME/.gitconfig.local"
}

setup_ssh() {
    print_status "Setting up ssh configuration..."
    # ssh refuses configs in group/world-writable dirs; keys are never in this repo.
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    link_pair "ssh/config" "$HOME/.ssh/config"
}

setup_claude() {
    print_status "Setting up Claude Code configuration..."
    # Individual files/dirs are linked, never ~/.claude itself: that directory
    # also holds sessions, history, caches and app-synced skills.
    link_pair "claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    link_pair "claude/settings.json" "$HOME/.claude/settings.json"
    link_pair "claude/agents" "$HOME/.claude/agents"
    link_pair "claude/scripts" "$HOME/.claude/scripts"
    link_pair "claude/local-plugins" "$HOME/.claude/local-plugins"

    # claude/skills/ (Claude-only) may not exist; the -d check skips the glob.
    local skill
    for skill in "$PWD"/claude/skills/* "$PWD"/ai/skills/*; do
        [[ -d "$skill" ]] || continue
        link_pair "${skill#$PWD/}" "$HOME/.claude/skills/$(basename "$skill")"
    done
}

setup_codex() {
    print_status "Setting up Codex configuration..."
    link_pair "codex/AGENTS.md" "$HOME/.codex/AGENTS.md"
    link_pair "codex/rules/default.rules" "$HOME/.codex/rules/default.rules"
    link_pair "codex/scripts" "$HOME/.codex/scripts"

    local skill
    for skill in "$PWD"/ai/skills/*; do
        [[ -d "$skill" ]] || continue
        link_pair "${skill#$PWD/}" "$HOME/.codex/skills/$(basename "$skill")"
    done

    # Codex edits config.toml itself, so it is seeded once rather than linked.
    # Codex does not expand "~", so substitute the real home directory.
    local config="$HOME/.codex/config.toml"
    if [[ -e "$config" ]]; then
        print_success "Keeping existing $config (seed: codex/config.toml)"
    else
        mkdir -p "$HOME/.codex"
        sed "s|\$HOME_DIR|$HOME|g" "$PWD/codex/config.toml" > "$config"
        chmod 600 "$config"
        print_success "Seeded $config from codex/config.toml"
    fi
}

verify_symlink() {
    local name="$1"
    local source="$2"
    local target="$3"

    if [[ ! -L "$target" ]]; then
        print_error "$name configuration not properly linked"
        return 1
    fi

    local current_target
    current_target="$(readlink "$target")"

    if [[ "$current_target" != "$source" ]]; then
        print_error "$name configuration points to '$current_target', expected '$source'"
        return 1
    fi

    print_success "$name configuration linked"
    return 0
}

# Function to verify installations
verify_setup() {
    print_status "Verifying setup..."
    
    local errors=0
    
    # Check Neovim config
    if ! verify_symlink "Neovim" "$PWD/nvim" "$HOME/.config/nvim"; then
        errors=$((errors + 1))
    fi
    
    # Check Ghostty config (if exists)
    if [[ -d "$PWD/ghostty" ]]; then
        if ! verify_symlink "Ghostty" "$PWD/ghostty" "$HOME/.config/ghostty"; then
            errors=$((errors + 1))
        fi
    fi
    
    # Check every home-directory link made by link_pair
    local pair
    for pair in "${LINKED_PAIRS[@]}"; do
        if ! verify_symlink "${pair#*|}" "${pair%%|*}" "${pair#*|}"; then
            errors=$((errors + 1))
        fi
    done

    if [[ $errors -eq 0 ]]; then
        print_success "All configurations verified successfully!"
    else
        print_error "Found $errors configuration issue(s)"
        return 1
    fi
}

# Main execution
main() {
    echo "=========================================="
    echo "  DOTFILES SETUP SCRIPT"
    echo "=========================================="
    echo ""
    
    # Run from the repo root wherever the script is invoked from, so every
    # "$PWD/..." source path below points into this checkout.
    cd "$(dirname "${BASH_SOURCE[0]}")"

    # Ensure we're in the dotfiles directory
    if [[ ! -f "init_config.sh" ]]; then
        print_error "Please run this script from the dotfiles directory"
        exit 1
    fi
    
    # Setup configurations
    setup_neovim
    setup_ghostty
    setup_shell
    setup_git
    setup_ssh
    setup_claude
    setup_codex

    # Verify setup
    verify_setup
    
    echo ""
    echo "=========================================="
    print_success "Setup complete! 🎉"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Restart your terminal"
    echo "2. Open Neovim: nvim"
    echo "3. Wait for Lazy.nvim to install plugins (first time only)"
    echo "4. Enjoy your new development environment!"
    echo ""
    echo "For detailed documentation, see:"
    echo "  - README.md (this repository)"
    echo "  - nvim/README.md (Neovim configuration)"
    echo ""
}

# Run main function
main "$@"
