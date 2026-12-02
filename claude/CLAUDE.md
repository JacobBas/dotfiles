# Global Claude Code instructions

Shared user profile and coding preferences live in the Codex global AGENTS.md so
both tools read the same source of truth:

@~/.codex/AGENTS.md

## Git conventions (mirrored from Codex desktop settings)

- Branch names use the `jbas/` prefix.
- Break commits up by type:
  - `feat:` for feature development work
  - `test:` for implementing or fixing tests
  - `chore:` for simple changes that do not affect the feature or the tests
- Pull requests must use the template defined in the repo's `.github` folder, and
  the PR description must contain the information that template asks for.
- PR titles are `<type>: <what this PR does>`. When the work is tracked by a
  ticket, put its ID after the type: `<type>: <TICKET-ID>: <what this PR does>`
  (details in the `gh-pr-create` skill).

## Machine-specific instructions

Employer- or project-specific rules (ticketing workflow, team conventions) are
not kept in the public dotfiles. Put them in `~/.claude/CLAUDE.local.md` on the
machine that needs them; it is imported below when it exists.

@~/.claude/CLAUDE.local.md
