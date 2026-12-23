# How Kestrel fits together

## The desktop today

Start with [main](../src/app/main.odin). Arguments borrow os.args. Invalid input returns 2 before opening a folder. A valid run opens a rotating log, checks the binding and can return 0 immediately in headless mode. Failure to open the settings folder leaves stderr available.

[desktop](../src/app/desktop.odin) owns one window, GPU device, window claim, ImGui context, SDL input and renderer backends and fixture pipeline. Each acquisition has a nearby defer. A startup failure unwinds just those already acquired. The stack-allocated Host outlives both the window's hit-test callback and the resize watch. The watch is removed on return from the event loop. The device is drained before saving user state and releasing graphics resources.

Each turn takes input, builds a frame, submits it and applies window requests. The first frame precedes showing the window. Three turns after input run without a wait. Idle waits are bounded at 100 ms. During a native resize SDL can request another frame. Only the main thread may draw. The drawing guard prevents recursion. A failed resize remains a failure even if it happened on the last turn.

[render](../src/app/render.odin) starts an ImGui frame. [interface](../src/app/interface.odin) places the title and status bars before splitting the remaining area. Each tool pane belongs to Dear ImGui's docking layout. The middle pane reserves a square, and that frame's render pass draws the Slang triangle after ImGui. A hidden or clipped square never reuses a previous frame's viewport. SDL owns swapchain images. If the size changes after layout, submit a clear without drawing stale content.

[ui](../src/ui) owns text styles, theme, shapes and controls. It knows ImGui, not the project or the event loop. A theme change is a request, applied after drawing. The base style is restored before scaling. The build embeds font bytes and generates icon geometry and shader data. No asset reads in drawing.

## The direction beyond the host

These are constraints on future slices. They do not create empty packages or authorize work.

- The main-thread editor owns one document. UI, script and automation requests use the same typed action and query contracts. Use persistent IDs across sessions and checked generational handles within a session. Keep undo atomic. A failed edit leaves the document and history unchanged.
- Large published arrays are immutable. A job needs owned input or a retained lease with a release point. A frame view must expire before eviction. A worker returns a candidate. The editor validates session, request generation, input identity, cancellation and scientific status before publishing. Returning to the same date does not make an old request current.
- File readers produce checked domain values and explicit mappings. Rendering consumes accepted data and derived caches. No disk reads or long computation during a frame. Persistence owns encoding and recovery. Python stays out of process and receives the same edits as the desktop.
- Numerical routines receive contiguous values, units, index mappings and options. They cannot depend on UI, GPU presentation, persistence or scripting. Prefer independently validated libraries when they meet the engineering problem. Decide on any native boundary with a real library and measured need.
