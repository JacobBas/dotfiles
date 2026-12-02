---
name: gh-pr-create
description: Create GitHub pull requests using the `gh pr create` CLI with change review and strict adherence to repository `.github` PR templates. Use when asked to open, draft, or prepare PRs, or when summarizing local changes into a PR title/body that must follow the repo template.
---

# GH PR Create

## Overview

Create a high-quality PR by first understanding the change set, then filling the repo's PR template, and finally using `gh pr create` with the correct template file.

## Workflow

### 1. Understand the change set

- Run `git status -sb` and `git diff --stat` to scope the changes.
- Review the full diff with `git diff <base>...HEAD` and `git log --oneline <base>..HEAD`.
- Summarize behavior changes, risk areas, and test impact before drafting the PR body.

### 2. Locate the PR template

- Search for templates with `rg --files -g 'pull_request_template*' -g 'PULL_REQUEST_TEMPLATE*'`.
- Prefer `.github/pull_request_template.md` or `.github/PULL_REQUEST_TEMPLATE.md` when present.
- If a `.github/PULL_REQUEST_TEMPLATE/` directory exists, list the templates and ask the user which one to use.
- If no template is found, ask whether to proceed with a minimal standard format or to stop.

### 3. Draft the PR content from the template

- Fill every required section in the template using facts from the diff and commit history.
- Call out tests run, or explicitly note when tests were not run.
- Avoid `gh pr create --fill` unless it is only used to draft a title; it can overwrite template content.

#### PR title format (always)

Every PR title says what the PR does, and names its ticket when there is one:

```
<type>: [<TICKET-ID>: ][part N: ]<what this PR does>
```

- `<type>` is the commit type that fits the PR's main change: `feat:` for feature
  work, `test:` for tests, `chore:` for changes that affect neither.
- `<TICKET-ID>` is the tracking ticket for this work (e.g. `ABC-743`): the one
  in the chat title, the user's message, or the branch name. Omit it when the
  work has no ticket; never invent one.
- `<what this PR does>` is a short, specific summary of this PR's change, not
  just the ticket's title.
- Multi-stage work (one ticket split across several PRs) puts `part N:` right
  after the ticket ID, before the summary. Ask the user which part this is if
  it is not clear from the conversation or earlier PRs for the ticket.

Examples:

```
feat: ABC-743: Add shadow mode for precomputed data
chore: ABC-801: Bump lockfile for urllib3 security fix
feat: ABC-743: part 2: Wire precomputed payload into the request path
chore: Add Brewfile and bootstrap script
```

### 4. Create the PR with `gh`

- Use an explicit template path to avoid ambiguity.
- Prefer editor flow so the final body preserves the template structure.

```bash
# Example (adjust base/draft/reviewers as needed)
gh pr create --template .github/pull_request_template.md --editor
```

- Add optional flags only when required: `--base`, `--draft`, `--reviewer`, `--label`, `--project`.
- Use `gh pr create --dry-run` to validate inputs before creating the PR.

### 5. Verify the created PR

- Confirm the PR title follows the title format above (type, ticket ID if any, `part N:` if multi-stage, summary).
- Confirm the PR body matches the template sections and is fully filled out.
- Share the PR URL and note any follow-ups (tests, reviewers, or missing context).
