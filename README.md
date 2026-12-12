# Personal Dotfiles

Everything needed to rebuild my macOS dev environment on a new machine:
Homebrew packages, zsh, git, ssh, Neovim, Ghostty, and Claude Code / Codex
configuration. One command installs and links it all; secrets travel
separately in an encrypted disk image and are never committed.

## 🚀 New Mac checklist

### On the old Mac (before handing it back)

1. **Push any config changes.** `git status` in `~/dotfiles`, commit, push.
2. **Check the Brewfile is current.** Install anything you added recently and
   review the drift:
   ```bash
   make brew-check
   ```
   ```bash
   make brew-usage
   ```
   `brew-usage` ranks installed formulas by how often you ran them, using zsh
   history. Add the ones worth keeping to `Brewfile`.
3. **Export secrets** to an encrypted image on the Desktop:
   ```bash
   make export-secrets
   ```
   This bundles `~/.ssh` keys, `~/.aws/config` SSO profiles, `~/.gitconfig.local`
   and the token exports (pulled out of the old `~/.zshrc` the first time). It
   prompts for a password. AirDrop `dotfiles-secrets.dmg` to the new Mac.

### On the new Mac

1. **Command Line Tools** (needed for git):
   ```bash
   xcode-select --install
   ```
2. **Secrets first**, so the SSH key can clone the repo: open
   `dotfiles-secrets.dmg`, then copy the keys over by hand:
   ```bash
   mkdir -p ~/.ssh && cp /Volumes/dotfiles-secrets/ssh/* ~/.ssh/ && chmod 700 ~/.ssh && chmod 600 ~/.ssh/id_*
   ```
3. **Clone and bootstrap:**
   ```bash
   git clone git@github.com:JacobBas-Coalitioninc/dotfiles.git ~/dotfiles
   ```
   ```bash
   cd ~/dotfiles && make install
   ```
   `make install` runs `bootstrap.sh`: Homebrew, every package in `Brewfile`,
   oh-my-zsh and its plugins, all config symlinks, and Neovim plugins pinned
   by `nvim/lazy-lock.json`. It is safe to re-run.
4. **Install the rest of the secrets** (aws config, git local config, token
   exports) from the still-mounted image:
   ```bash
   make import-secrets
   ```
   Then eject the image and delete the `.dmg` from both Macs.
5. **Sign in once:**
   ```bash
   gh auth login
   ```
   ```bash
   aws sso login --profile <profile>
   ```
   Then run `claude` and `codex` once each to sign in.
6. On a work machine, add the work-specific pieces back (see
   "Work-specific config" below).
7. Open a new Ghostty window.

> **Migration Assistant instead?** Apple's Migration Assistant copies the whole
> account, including the Intel-era `/usr/local` Homebrew and every stale
> package. This repo is meant for a clean install, where you pick what comes
> across. Use one approach or the other, not both.

## 🔐 Secrets

Nothing secret is committed. `.gitignore` also blocks the common file names
as a safety net. Each secret has a private home outside the repo:

| What | Where it lives | Template in repo |
| --- | --- | --- |
| Token env vars (API tokens, registry credentials, cloud keys) | `~/.config/zsh/secrets.zsh` (sourced by `~/.zshrc`) | `zsh/secrets.example.zsh` |
| Token URL rewrites, `safe.directory`, signing keys | `~/.gitconfig.local` (included by `~/.gitconfig`) | `git/gitconfig.local.example` |
| SSH keys | `~/.ssh/id_*` | none; `ssh/config` holds host settings only |
| AWS SSO profiles | `~/.aws/config` | none; carried by `make export-secrets` |
| Claude / Codex auth | each app's own sign-in | none |

`init_config.sh` creates `secrets.zsh` and `.gitconfig.local` from their
templates (mode 600) if they don't exist, and never overwrites them.

Machine-only shell settings go in `~/.zshrc.local`, which is also sourced and
never committed.

## 🏢 Work-specific config

This repo is a personal, employer-neutral base: nothing in it names a company,
internal host or work workflow. Add those back on the machine that needs them,
in files that are never committed:

| What | Put it in |
| --- | --- |
| Work shell settings (`GOPRIVATE`, company aliases, extra PATH) | `~/.zshrc.local` |
| Bastion / jump-box SSH hosts | `~/.ssh/config.local` (included by `ssh/config`) |
| Ticketing workflow or team rules for Claude | `~/.claude/CLAUDE.local.md` (imported by `claude/CLAUDE.md`) |
| Work skills (Claude / Codex) | `~/.claude/skills/<name>`, `~/.codex/skills/<name>` directly |
| Work MCP servers | `claude mcp add ...` / `codex mcp add ...` |
| Work tokens | `~/.config/zsh/secrets.zsh` |

`make export-secrets` carries `~/.zshrc.local`, `~/.ssh/config.local` and
`~/.claude/CLAUDE.local.md` across too, if they exist.

## 🍺 Keeping the Brewfile current

- `make brew`: install or upgrade everything in `Brewfile`.
- `make brew-check`: lists Brewfile entries that aren't installed, then
  installed packages that aren't in the Brewfile (`brew bundle cleanup`,
  dry run only).
- `make brew-usage`: ranks installed formulas by use. Homebrew has no usage
  tracking, so `scripts/brew-usage.sh` maps each formula's binaries and counts
  matching commands in `~/.zsh_history` (aliases like `lg` count toward
  lazygit). It only sees commands typed interactively, not ones run by scripts
  or editors.

Rule of thumb: when you `brew install` something you'll keep, add a line to
`Brewfile` in the same sitting.

## 📁 Configuration Structure

```
dotfiles/
├── bootstrap.sh            # New-Mac entry point (make install)
├── init_config.sh          # Creates every symlink below; safe to re-run
├── Brewfile                # Homebrew formulae, casks, fonts
├── Makefile                # make help lists targets
├── zsh/                    # zshrc, zprofile, secrets template
├── git/                    # gitconfig, global ignore, local template
├── ssh/config              # host settings (no keys)
├── nvim/                   # Neovim config (lazy.nvim)
├── ghostty/                # Ghostty config + themes
├── claude/                 # ~/.claude: CLAUDE.md, settings, agents, scripts,
│                           #   local plugins (+ claude/skills/ if added)
├── codex/                  # ~/.codex: AGENTS.md, rules, scripts, config seed
├── ai/skills/              # skills shared by Claude Code and Codex
└── scripts/                # brew-usage, export/import-secrets
```

### Where each file is linked

| Repo path | Linked to |
| --- | --- |
| `nvim/`, `ghostty/` | `~/.config/<name>` |
| `zsh/zshrc`, `zsh/zprofile` | `~/.zshrc`, `~/.zprofile` |
| `git/gitconfig`, `git/ignore` | `~/.gitconfig`, `~/.config/git/ignore` |
| `ssh/config` | `~/.ssh/config` |
| `claude/{CLAUDE.md,settings.json,agents,scripts,local-plugins}` | `~/.claude/...` |
| `claude/skills/*`, `ai/skills/*` | `~/.claude/skills/<skill>` |
| `codex/{AGENTS.md,rules/default.rules,scripts}` | `~/.codex/...` |
| `ai/skills/*` | `~/.codex/skills/<skill>` |
| `codex/config.toml` | **copied** (not linked) to `~/.codex/config.toml` if missing |

Only individual files go into `~/.claude` and `~/.codex`. Those directories
also hold sessions, history, caches, auth and app-synced skills, which stay
per-machine. Codex rewrites its own `config.toml` (trust levels, migrations),
so the repo keeps a seed copy; port preference changes back by hand.

Existing files are moved to `<path>.backup.<timestamp>` before a link
replaces them.

## 🛠️ What's Included

### **Neovim Configuration**
A modern, feature-rich Neovim setup with:

- **Plugin Management**: Lazy.nvim for fast, lazy-loading plugin manager
- **Language Support**: LSP with Mason for easy server installation
- **Fuzzy Finding**: Telescope for files, buffers, grep, and more
- **File Navigation**: Harpoon for fast file switching
- **Git Integration**: Fugitive, GitGutter, and Rhubarb
- **Syntax Highlighting**: Treesitter for advanced parsing
- **Autocomplete**: nvim-cmp with LSP integration
- **Snippets**: LuaSnip with custom snippet system
- **Status Line**: Lualine with git info and diagnostics
- **File Explorer**: Oil.nvim for modern file browsing

**Key Features**:
- Modular Lua configuration
- Comprehensive keybindings
- Custom snippet system
- Multiple colorschemes
- Performance optimizations
- Debugging tools

### **Ghostty Terminal**
A fast, native terminal emulator with:

- **Performance**: GPU-accelerated rendering
- **Customization**: Extensive configuration options
- **Sessions**: Built-in session management
- **Themes**: Gruvbox Material light and dark color schemes (with custom ACME and Retro Green alternates)
- **Shortcuts**: Custom keybindings for productivity

### **Development Tools**
- **Language Servers**: Auto-installed via Mason
- **Formatting**: Built-in and LSP formatting
- **Linting**: Diagnostic integration
- **Debugging**: nvim-dap support

## ⌨️ Keybindings

### **Neovim Leader Key**
The leader is set to `<Space>` and provides access to most functionality.

#### **File Navigation**
- `<leader>ff` - Find files (Telescope)
- `<leader>fb` - Find buffers (Telescope)
- `<leader>fg` - Live grep (Telescope)
- `<leader>t` - Open file explorer (Oil)

#### **File Management**
- `<leader>ha` - Add file to Harpoon
- `<leader>hh` - Toggle Harpoon menu
- `<leader>1-9` - Quick jump to Harpoon files

#### **Window Management**
- `<leader>wv` - Split window vertically
- `<leader>wh` - Split window horizontally
- `<leader>w<arrow>` - Navigate between windows

#### **LSP Commands**
- `K` - Hover documentation
- `gd` - Go to definition
- `gr` - Go to references
- `ga` - Rename symbol

#### **AI-Assisted Copy**
- `<leader>yp` - Copy file path
- `<leader>yn` - Copy current line number
- `<leader>yl` - Copy selected line range
- `<leader>ye` - Copy error context

### **Ghostty Terminal**
- `Ctrl+Shift+T` - New tab
- `Super+Shift+Left` - Previous tab
- `Super+Shift+Right` - Next tab
- `Ctrl+Shift+V` - New vertical split
- `Ctrl+Shift+H` - New horizontal split

## 🎨 Appearance

### **Neovim**
- **Primary Colorscheme**: Gruvbox Material following macOS light/dark appearance
- **Alternatives**: Custom ACME light theme and Retro Green (`#6d8240` background)
- **Status Line**: Lualine with git integration
- **Highlights**: Custom syntax highlighting and diagnostics

### **Ghostty**
- **Theme**: Follows macOS light/dark appearance using `Gruvbox Material Light` and `Gruvbox Material Dark`
- **Font**: Monospace with ligatures support
- **Icons**: Nerd Fonts for file type icons

## 🚀 Getting Started

### **First Launch**
1. Open Ghostty terminal
2. Type `nvim` to start Neovim
3. Wait for Lazy.nvim to install plugins (first time only)
4. Enjoy your new development environment!

### **Common Commands**
- `nvim .` - Open current directory in Neovim
- `nvim filename` - Open specific file
- `nvim +Oil` - Open file explorer directly

### **Plugin Management**
- `:Lazy` - Open plugin manager
- `:Mason` - Install language servers
- `:LspInfo` - Check LSP status

## 📚 Learning Resources

### **Neovim**
- `:h vim.` - Vim Lua API reference
- `:h nvim_` - Neovim Lua API reference
- `:h lazy.nvim` - Plugin manager docs
- `:h telescope` - Fuzzy finder docs

### **Ghostty**
- `ghostty +show-config` - Show active configuration
- `ghostty +show-config --default --docs` - Show all available options
- [Ghostty Documentation](https://ghostty.org/docs)

### **Development**
- [Neovim Lua Guide](https://github.com/nanotee/nvim-lua-guide)
- [LSP Configuration](https://github.com/neovim/nvim-lspconfig)
- [Treesitter](https://github.com/nvim-treesitter/nvim-treesitter)

## 🔧 Customization

### **Adding Neovim Plugins**
Edit `nvim/lua/jazzfish/lazy.lua`:

```lua
{
    'author/plugin-name',
    config = function()
        require('plugin-name').setup({
            -- your config
        })
    end
},
```

### **Adding Keybindings**
Edit `nvim/lua/jazzfish/remap.lua`:

```lua
vim.keymap.set('n', '<leader>key', function()
    -- your mapping
end, { desc = 'Description' })
```

### **Ghostty Configuration**
Edit `ghostty/config` for terminal customization. The setup script links this directory to `~/.config/ghostty`, so custom themes in `ghostty/themes/` stay in this repo.

## 🐛 Troubleshooting

### **Common Issues**

#### **Neovim**
1. **Plugins not loading**: Run `:Lazy` to check installation
2. **LSP not working**: Run `:Mason` to install language servers
3. **Keybindings not working**: Check `:map` for conflicts
4. **Performance issues**: Check `:checkhealth`

#### **Ghostty**
1. **Font not loading**: Install Nerd Fonts
2. **Colors not working**: Check theme configuration
3. **Shortcuts not working**: Verify keybindings in config

### **Debugging**
- Use `:checkhealth` in Neovim for system health
- Check `:LspInfo` for language server status
- Use debugging snippets (`debug`, `debugvar`, etc.)
- Check Ghostty's active config: `ghostty +show-config`

## 📈 Performance

### **Optimizations**
- **Lazy Loading**: Plugins load only when needed
- **Big File Handling**: Disables features for large files
- **Efficient LSP**: Minimal server configurations
- **Fast Startup**: Optimized plugin loading

### **System Requirements**
- **Neovim**: 0.8+ required
- **Ghostty**: Modern terminal with GPU support
- **Memory**: 2GB+ recommended for development
- **Storage**: 1GB+ for plugins and tools

## 🤝 Contributing

Feel free to customize this configuration:

1. **Fork the repository**
2. **Make your changes**
3. **Test thoroughly**
4. **Document new features**
5. **Submit a pull request**

## 📄 License

This configuration is open source and available under the MIT License.

## 🙏 Acknowledgments

- **Neovim Team** - For the amazing editor
- **Lazy.nvim** - For the fast plugin manager
- **Ghostty Team** - For the fast terminal
- **Plugin Authors** - For the excellent ecosystem

---

**Happy coding! 🚀**

For detailed Neovim documentation, see [nvim/README.md](nvim/README.md).
