---
name: kestrel-review
description: Independently inspect a Kestrel Odin implementation or proposed change and report classified findings. Use for the read-only second round or a standalone review.
---

Remain read-only. Read AGENTS.md, docs/review.md, scope and applicable decisions. Inventory tracked and untracked inputs. For each changed behavior trace a real caller, including first start, a failure after partial acquisition, and cleanup. Do not invoke scripts that write into the worktree in a read-only pass. If isolated checks are unavailable, say what was inspected.

Follow slices, strings and allocator lifetimes through frame resets and callbacks. Check the timer and event paths, command buffer consumption, stale candidates and main-thread publication as applicable. For data readers trace checked sizes, active and global cell IDs, coordinate conventions and missing values. For numerical work identify the oracle and evidence for convergence and tolerances.

Classify findings under AGENTS.md. Give file and line, realistic trigger, observed or inferred effect and simplest sufficient fix. Flag complexity proportional to its reading cost. Avoid requests for machinery based on style preference. Report tests run, untested behavior and residual risks even when no findings remain. Return the report to the writer. Never approve the milestone.
