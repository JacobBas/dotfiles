#!/usr/bin/env bash
# Stop hook: macOS notification when Claude finishes a turn.
# Mirrors Codex's `notify = [..., "turn-ended"]` so long runs can be left unattended.
# Claude Code pipes the hook payload (session_id, cwd, ...) as JSON on stdin.
input=$(cat)

cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)
project=$(basename "${cwd:-$PWD}")
branch=$(git -C "${cwd:-$PWD}" --no-optional-locks branch --show-current 2>/dev/null)

subtitle="$project"
[ -n "$branch" ] && subtitle="$project ($branch)"

# osascript is always available on macOS; quote-escape the dynamic parts.
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
osascript -e "display notification \"Turn ended\" with title \"Claude Code\" subtitle \"$(esc "$subtitle")\" sound name \"Glass\""
