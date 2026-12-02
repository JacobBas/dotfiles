#!/usr/bin/env bash
# Status line mirroring the Codex TUI status_line:
#   model-with-reasoning | current-dir | project-root | git-branch | context-remaining/used
# Claude Code pipes session JSON on stdin; every field has a fallback so the line
# still renders on versions that omit a field.
input=$(cat)

model=$(jq -r '.model.display_name // .model.id // "claude"' <<<"$input")
# Effort may not be in the payload; fall back to the persisted user setting.
effort=$(jq -r '.effort.level // .effort // empty' <<<"$input" 2>/dev/null)
[ -z "$effort" ] && effort=$(jq -r '.effortLevel // empty' ~/.claude/settings.json 2>/dev/null)

cwd=$(jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")
proj=$(jq -r '.workspace.project_dir // empty' <<<"$input")
used=$(jq -r '.context_window.used_percentage // empty' <<<"$input")
remaining=$(jq -r '.context_window.remaining_percentage // empty' <<<"$input")

branch=""
[ -n "$cwd" ] && branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null)

parts=("${model}${effort:+ ($effort)}")
[ -n "$cwd" ] && parts+=("${cwd/#$HOME/~}")
# Only show the project root when it differs from the current dir (e.g. in a subdir).
[ -n "$proj" ] && [ "$proj" != "$cwd" ] && parts+=("root: ${proj##*/}")
[ -n "$branch" ] && parts+=("$branch")
if [ -n "$used" ]; then
  parts+=("ctx ${remaining:-?}% left / ${used}% used")
fi

out="${parts[0]}"
for p in "${parts[@]:1}"; do out+=" | $p"; done
printf '%s' "$out"
