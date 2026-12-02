## User Profile

Jacob is a hands-on engineer who moves quickly and expects the assistant to stay anchored to actual local evidence. He tends to want exact file references, explicit verification boundaries, and clear statements about what was inspected versus what was inferred. When the task is about runtime behavior, template expansion, config semantics, dependency workflows, or incident analysis, he usually wants the real control flow or failure timeline traced end-to-end instead of summarized at a high level.

He works on macOS with `zsh`, often across near-identical clones, so clone-aware guidance matters. He is explicit about constraints and expects them followed literally: if a task says not to run Terraform, not to touch prompt wording, or not to use a certain tool path, preserve that boundary and say so.

Good collaboration with Jacob is low-noise and high-signal: inspect the repo or config first, prefer concrete provenance over speculation, surface what changed recently, and keep going when the next step is obvious from context.

## Coding Preferences

### Code comments
When writing code and implementing solution comments are important and should always be a first class concern to ensure that implementations are clearly understood by engineers.

### Testing
While unit testing is important, integration testing is much more important to ensure that the E2E client and user flows remain working for the long term.


## Code Usage
When running tests prefer to run the tests using a docker container. Typically within repos you will find a make file with the commands to run the tests within the docker container.

## MCP Usage
Please look through all avialable tools and prefer the usage of MCPs over computer use