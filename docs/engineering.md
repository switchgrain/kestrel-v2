# Engineering standards

## Build and evidence

Windows x64 is first. Use the Odin release family in odin-version.txt, keep the full tested build string in the evidence note, and review a compiler change separately. dev.ps1 is the build authority. Both profiles keep bounds checking, vet and warnings as errors. Avoid fast math and native-only instruction sets without an explicit decision. Run checks in a fresh output tree when changing the build. Separate costs of downloads, generation, compilation and startup when measuring.

Pin dependencies and record source, modifications, rebuild path, licence and distribution cost. Check downloaded archives before extraction. Keep binaries specific to a pinned vendor dependency separate from normal generated output. Never edit the generated tables to fix a design problem. Inspect the asset and generator, regenerate and test.

## Failures and persistence

Treat file lengths, offsets, counts, transforms, external status codes and indices as untrusted. Check bounds, overflow, memory budget and conversions before use. Exercise missing, malformed, truncated and oversized inputs. No implicit narrowing or silent replacement of invalid results. Include the failing operation, source and useful context in errors. No business logic in logging.

A preference file may fall back with a warning. Project data needs a reviewed durability contract, isolated temporary output, a checked flush and replacement sequence, crash recovery tests and version tests. Keep the last good state after failure. Never exercise fault injection on the owner's originals.

## Jobs and lifetime

Document allocator, thread, borrower and release point for every boundary. Test partial initialization and teardown with queued work. Cancellation is checked during expensive work and at publication. Check stale completions after edits, project close, changing the date twice and reopening the same input. Enforce a residency budget across held arrays, undo history, mapped views and external clients. Measure peak memory. A dead client must eventually release its holds.

## Numerical acceptance

Record equation, input provenance, dimensions, orientation, unit system, sign convention, coordinate datum, active/global index mapping and missing-value rules. Keep engineering precision unless the error budget justifies narrowing. Validate finite values and physical ranges. Separate convergence, conservation, quality diagnostics and acceptance. Return failure with diagnostics on invalid or unconverged work.

Start with a closed-form or manufactured solution, a small independently calculated fixture and a real authorized reference. Set absolute and relative tolerances from the expected scale, conditioning and reference precision before looking at deviations. Include zero and extreme values, inactive cells, degenerate geometry and unit conversions. Compare CPU and GPU where both exist. Investigate disagreement before touching tolerances. Explain algorithms Kestrel owns and library choices.

## Graphics and interaction

Validate formats, binding counts, viewport bounds and swapchain ownership. Cancel an unused command buffer before acquisition, submit once after acquisition. Keep every resource alive through the last consumer. Check hidden windows, failed video or device creation, live resize, shutdown, both themes and both backends. Compare actual screenshots at known display scales. Separate automated evidence from human observations. A screenshot cannot demonstrate input or accessibility.

## Tests

Keep unit tests next to their package. Add each new package to the check and test commands in the same slice. Use private temporary folders per launch suite. No private test models, workstation paths or stale captures as golden data. Report unrun drivers, missing tools and any required manual checks.
