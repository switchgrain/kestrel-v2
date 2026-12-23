# From a change to the owner's desk

The author owns the change until the owner accepts it. The purpose of review is to clear routine mistakes before the owner spends time reading. An agent cannot accept the change.

## Before a round

Record the approved scope and initial working tree. Identify local edits that belong to someone else. Run the focused checks, then the relevant suite. Supply one success case and one failure case. If a change is too broad for the reader, identify a smaller behavior to review.

## Round 1 · simplify, then inspect

The implementer reads the resulting files as a new reader would. Remove redundant state, speculative branches, one-use wrappers and unnecessary copies. Preserve explanatory domain names. Read the result again for correctness and policy violations. Check startup and partial shutdown, allocator and callback lifetimes, externally sourced sizes and status handling. For numerical work, trace one input through conversions, indexing and acceptance. If your environment offers simplify and code-review, run them in that order. Make the smallest justified corrections. Format, rebuild and retest.

## Round 2 · independent read-only review

Hand the actual result of round 1 to a fresh reviewer. Supply scope, policy paths, files and test commands, without the author's verdict. Include untracked and generated inputs. In a new repo a clean git diff may contain none of the implementation. Name the files explicitly. Ask for the review skill and no edits. Use local review facilities and owner-authorized services only.

The reviewer returns file and line, classification, trigger, consequence, smallest sufficient fix, and which checks they ran. A missing review is reported as missing. If independent tooling is unavailable, perform a separate self-check, name that limitation and continue to owner review.

## Close the loop

Reproduce or inspect each claim. Record accepted, rejected with reason, fixed with evidence, or open with the decision needed. Fix real in-scope defects and add regression coverage. Re-run affected tests and both backends for rendering changes. Ask for a focused recheck when a fix changes a lifetime or contract. Leave larger redesigns for the owner. Unresolved Required risks must be explicit. Never declare a round clean if it was skipped.

Use the [review packet](../.github/PULL_REQUEST_TEMPLATE.md) in chat or the PR. Keep the packet short enough to read before the code. For a large baseline include a separate evidence note and suggested reading order.

## Local roles

Use the main agent as the single implementer. In Codex, request the project agent kestrel_reviewer for round two when available. The [agent definition](../.codex/agents/kestrel-reviewer.toml) instructs it to stay read-only. It inherits the session permissions, so use a read-only parent session when isolation must be enforced. See [Codex subagents](https://developers.openai.com/codex/subagents/) and [repository skills](https://developers.openai.com/codex/skills/).
