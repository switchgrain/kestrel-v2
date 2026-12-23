# Working on Kestrel in Odin

The owner is rebuilding a working scientific application to understand and maintain it. Treat the time it takes to read code as an engineering cost. A working build is evidence. Only the owner accepts a decision or advances a milestone.

## Start here

Read [the roadmap](docs/roadmap.md), [the decision index](docs/decisions/README.md), [architecture](docs/architecture.md), [engineering standards](docs/engineering.md) and [plain Odin](docs/coding-style.md). Look at the relevant V1 behavior and tests and the C++ reference where available. The old repositories are read-only references. Never write to live projects or use private models in a review, example, or commit.

## One change at a time

1. Name one observable outcome, its test and exclusions. Map ownership, external input and likely failure paths. Aim for roughly 100–300 handwritten lines when natural. Agree larger slices with the owner. Separate generated and vendor churn. Keep one writer and one owner-facing change in flight.
2. Before a new dependency, public contract, file format, numerical convention or ownership/threading rule, show the smallest design, a simpler alternative, trade-offs, and seek approval. Carry out ordinary work within a settled contract directly.
3. Use [kestrel-implement](.agents/skills/kestrel-implement/SKILL.md). Issue the exact build and test commands from README. Compare against a trustworthy oracle. Keep warnings enabled. Never change an expected answer, tolerance or test to hide a failure.
4. Run [both review rounds](docs/review.md) **in order**. First simplify and check correctness, then request one independent read-only review using [kestrel-review](.agents/skills/kestrel-review/SKILL.md). This authorizes a review agent for implementation changes, never a parallel writer. Include untracked files. Validate findings, fix confirmed defects in scope and recheck before handoff.
5. Present the short review packet from the [PR template](.github/PULL_REQUEST_TEMPLATE.md), with paths and an example the owner can follow. Include missed checks and any unavailable reviewer. Stop for owner review. Keep the decision log and roadmap unchanged unless the owner explicitly requests an update.

## Git

Never commit, push, publish, merge or open a PR unless requested. Use conventional commits, imperative lowercase summaries up to 72 characters, one concern each. Explain the reason and constraints in the body. Put issue references last. No agent signature. Keep build products, local paths, credentials and proprietary data out. Preserve licences. Do not discard other people's edits.

## Review language

**Required** means a reproducible correctness defect or significant risk. Give a realistic input or sequence and the simplest sufficient fix. **Recommended** means a concrete readability, performance or maintenance gain. **Optional** is preference and never blocks. Complexity beyond the job is a finding. No framework, state, indirection or generic facility without a demonstrated need.
