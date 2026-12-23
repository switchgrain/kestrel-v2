---
name: kestrel-implement
description: Implement one approved Kestrel Odin change through verification, simplification and a separate review. Use for feature, bug fix or engineering work in this repository.
---

Read AGENTS.md and the current owner request. State the observable behavior, exclusions and oracle. Reference the appropriate decision and one real call site. Read V1 without running it against live data. Keep the diff inside the chosen slice.

For a bug, reproduce the failing sequence first. Trace who owns every pointer or slice crossing an event, job or frame. For visual work, compare both themes with a fresh settings folder. For calculations, document units, index domain, invalid inputs, acceptance and the independent answer before implementing.

Use dev.ps1 check and test. Use smoke on the Windows GPU host for changes affecting the desktop. Run release when changing build flags, native bindings or lifetime-sensitive code. Review the source inputs to generated files.

Follow docs/review.md. Simplify, verify and correct the result before requesting an independent read-only pass. Give the reviewer scope and actual paths, including untracked files. Reproduce findings, fix and retest. Use .github/PULL_REQUEST_TEMPLATE.md for the handoff. Wait for owner acceptance.
