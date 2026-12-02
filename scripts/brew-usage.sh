#!/usr/bin/env bash
# =============================================================================
# brew-usage.sh — rank installed Homebrew packages by how often you run them.
# =============================================================================
# Homebrew has no usage tracking of its own, so this uses zsh history as the
# signal:
#   1. For every top-level formula (`brew leaves`) list the executables it
#      installs into bin/, building a binary -> formula map.
#   2. Walk ~/.zsh_history (EXTENDED_HISTORY format ": <epoch>:<dur>;<cmd>"),
#      split each line on | ; && || and take the first word of each segment
#      (skipping sudo/time/noglob), expanding the aliases from zsh/zshrc.
#   3. Sum hits per formula and remember the most recent use.
#
# Output columns: uses, last-used month, formula. Formulas with 0 uses are the
# pruning candidates. Caveats: counts only commands typed in an interactive
# shell (not ones run by scripts, Makefiles or editors), and formulas that share
# a binary name (e.g. several python@3.x all providing `python3`) each get the
# same count.
#
# Usage: scripts/brew-usage.sh [history-file]
# =============================================================================
set -euo pipefail

HISTFILE_PATH="${1:-${HISTFILE:-$HOME/.zsh_history}}"
BREW="$(command -v brew || echo /opt/homebrew/bin/brew)"

if [[ ! -r "$HISTFILE_PATH" ]]; then
    echo "No readable history at $HISTFILE_PATH" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Step 1: binary -> formula map. `brew list <formula>` prints every installed
# file; keep only executables in the keg's top-level bin/ (Cellar/<f>/<ver>/bin/x),
# not bundled interpreters under libexec/bin, which would inflate counts.
"$BREW" leaves --installed-on-request > "$tmp/leaves"
while read -r formula; do
    "$BREW" list --formula "$formula" 2>/dev/null \
        | awk -v f="$formula" -F/ '$0 ~ /\/Cellar\/[^\/]+\/[^\/]+\/bin\/[^\/]+$/ { print $NF "\t" f }'
done < "$tmp/leaves" > "$tmp/binmap"

# Steps 2 + 3 in one awk pass. LC_ALL=C keeps awk from choking on non-UTF-8
# bytes that zsh's history "metafication" can leave in the file.
LC_ALL=C awk -F'\t' '
    # Aliases defined in zsh/zshrc so `lg` counts toward lazygit, etc.
    BEGIN {
        alias["lg"] = "lazygit"; alias["lzd"] = "lazydocker"
        alias["vim"] = "nvim";   alias["tt"] = "taskwarrior-tui"
    }
    FNR == NR { owner[$1] = owner[$1] ? owner[$1] SUBSEP $2 : $2; next }
    FNR == 1  { while ((getline f < LEAVES) > 0) { uses[f] += 0 } }
    /^: [0-9]+:[0-9]+;/ {
        split(substr($0, 3), hdr, ":"); ts = hdr[1] + 0
        cmd = substr($0, index($0, ";") + 1)
        gsub(/\|\||&&|[|;]/, "\n", cmd)
        n = split(cmd, segs, "\n")
        for (i = 1; i <= n; i++) {
            m = split(segs[i], w, " ")
            if (m == 0) continue
            word = w[1]
            if ((word == "sudo" || word == "time" || word == "noglob") && m > 1) word = w[2]
            if (word in alias) word = alias[word]
            if (!(word in owner)) continue
            k = split(owner[word], fs, SUBSEP)
            for (j = 1; j <= k; j++) {
                uses[fs[j]]++
                if (ts > last[fs[j]]) last[fs[j]] = ts
            }
        }
    }
    # macOS awk has no strftime, so emit the raw epoch and format it below.
    END { for (f in uses) printf "%d\t%d\t%s\n", uses[f], last[f] + 0, f }
' LEAVES="$tmp/leaves" "$tmp/binmap" "$HISTFILE_PATH" \
    | sort -t$'\t' -k1,1rn \
    | while IFS=$'\t' read -r count epoch formula; do
        when="   -   "
        [[ "$epoch" -gt 0 ]] && when="$(date -r "$epoch" +%Y-%m)"
        printf '%6d  %s  %s\n' "$count" "$when" "$formula"
    done

cat <<EOF

Ranked by interactive zsh history ($HISTFILE_PATH).
0-use formulas are pruning candidates. Compare against the Brewfile with:
  make brew-check
EOF
