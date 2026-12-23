# Implementation roadmap

The owner requested a fresh Odin repository through the C++ desktop host. **0A and 0B are submitted for review.** Owner acceptance is pending. Everything beyond that is a proposal. Read the [baseline decisions](decisions/README.md) before selecting a slice.

| Step | Observable outcome | Gate for the owner |
| --- | --- | --- |
| 0A · Bootstrap | Local build, reproducible asset generation, headless launch, logging and checks | Build from clean inputs and locate the authority for each generated file |
| 0B · Desktop | Native frame, nine dockable panes, themes, embedded fonts and icons, SDL GPU triangle, restored layout | Trace one frame and a failed start, try dragging a pane and switching themes, inspect both drivers |
| 0C · Editing pilot | One real V1 record with a nested value, reference, enum and array, one action and one query | Trace declaration to validation, form, history and external metadata. Reject invalid fields and stale handles without mutating history |
| 1 · Real data | Read a representative EGRID and INIT, query a property headlessly | Trace one physical cell through checked input, index map, units, geometry and pore volume against an oracle |
| 2 · Visualization | Render that same data with camera, colours, selection and picking | Match selected IDs to the query. Verify scale, device lifetime, memory and frame cost |
| 3 · Document lifecycle | Editing, undo, save, reopen, recovery, asynchronous work and array retention | Reproduce cancellation, stale completion, failed save and recovery without losing the last good edit |
| 4 · Workflows | Add selected wells, cases, results, views and plots in vertical slices | Compare each real workflow with V1 and explain deliberate differences |
| 5 · Engineering | Flow diagnostics and other owner-selected calculations | Validate dimensions, conservation, convergence, independent answers and refusal of invalid results |
| 6 · Automation | Out-of-process Python, shared read-only arrays, notebooks and headless actions | Demonstrate the same edits and release on process death |
| 7 · Release | Validated workflow parity, packaging, recovery, licences and performance | Clean-machine run and explicit cutover decision. V1 remains available |

## First decision after the host

For 0C, examine one V1 record and its existing tests. Compare Odin tags and type information with an explicit field table. A generator is an option only if a real requirement justifies it. Demonstrate defaults, encoding and decoding, unresolved references, deterministic metadata and failed or grouped edits. Propose the smallest solution to the owner before generalizing.

## Numerical track

N0 inventories the solver playground and reference cases. N1 establishes an analytical radial single-phase well test. N2 verifies mesh connectivity and assembly. N3 compares established solver backends on representative matrices. N4 integrates accepted results through the same job and editor boundary. Each needs its own scope, independent evidence and acceptance. None of these steps authorize a parallel implementation.
