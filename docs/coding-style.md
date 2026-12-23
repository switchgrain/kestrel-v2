# Plain Odin first

Read the file from the caller down. Use ordinary values, procedures, loops and named results when they clarify a contract. Start with concrete data. Introduce polymorphism only when a second real use and a simpler call site justify it. A declaration or flag whose only explanation is a hypothetical future feature should usually disappear.

## Local vocabulary

- Packages and procedures use snake_case, types use Title_Case, constants use UPPER_CASE and enum fields use Title_Case. Name a value for its role. Use explicit unit suffixes and index domains where ambiguity could change an answer.
- Use tabs, LF, UTF-8 and the repository odinfmt.json. Format first-party code only. Prefer a short explanation of a coordinate convention, physical assumption, or lifetime over comments translating syntax.
- Ordinary structs group related state. Pass a pointer when the callee mutates the value or when a stable address is required. Keep small immutable arguments by value. A slice copies a view. Assigning it does not retain the allocation. Treat input slices as read-only unless documented.
- Pair acquire and defer at the same level. Use explicit application setup and teardown for global resources. Use named allocators for retained data. Frame scratch cannot escape a frame. A callback entered from C needs an Odin context before calling Odin procedures. State its thread and unregister it before destroying its owner.
- Prefer a result plus an explicit error for expected failures. Give the caller enough information to decide whether to retry, warn, or refuse. Check status in optimized builds. Assertions are for programmer invariants. Keep failure paths short. Check integer arithmetic with intrinsics.overflow_mul or overflow_add and test the flag.
- Use distinct types when they prevent a real domain mix-up. Avoid rawptr and transmute beyond a documented FFI or representation boundary. Do not rely on memory layout for persistent storage.
- Keep feature state out of widgets. Use design tokens, scale at the point of drawing, and pair ImGui stacks. Draw the current state and return requested changes. Do not mutate the document during a draw pass.

## A review exercise

Read [segmented](../src/ui/buttons.odin). The options are a borrowed slice, the selection is the only in/out value, and next is applied once after drawing. Removing next would allow two segments to appear selected for one frame. That explanation earns the local variable its place.
