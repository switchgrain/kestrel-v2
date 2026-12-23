# Kestrel · Odin

A Windows x64 desktop application for subsurface and reservoir engineering, rebuilt one review at a time. This repository reaches the C++ desktop host, through Phase 0B. It opens a real dockable workspace with the Kestrel design system and a small Slang rendering test. Project tools, units, computation and automation are intentionally unavailable.

## Run

Use PowerShell 7, Odin dev-2026-11 on PATH, Visual Studio C++ build tools with the Windows 10.0.26100.0 SDK and a current uv. A Python 3.13 or 3.14 interpreter selected with KESTREL_PYTHON also works without uv. The first build obtains a private Python 3.13.18 when needed and verifies the Slang 2026.21 archive. Neither reference checkout is needed. To build offline with a local interpreter, put the matching Slang zip under build first. See [dependency notes](docs/dependencies.md).

~~~powershell
.\dev.ps1 run
.\dev.ps1 run --headless --settings-folder build/headless
.\dev.ps1 run --frames 120 --theme light --log-level debug --settings-folder build/preview
~~~

Use a fresh settings folder for experiments. The default is Kestrel Odin under the SDL preferences directory. The theme button and native window controls work. Drag a tab to rearrange it. On a clean exit, settings.txt remembers the current theme and layout.ini holds the dock arrangement. To reset the layout, close the program and move that file aside. Kestrel keeps the latest two logs. The host never opens a V1 project.

| Command | Result |
| --- | --- |
| .\dev.ps1 setup | Check toolchain and cache build tools |
| .\dev.ps1 check | Generate design and shader data, type check with strict vet flags |
| .\dev.ps1 test | Python asset tests, Odin unit tests and private headless launches |
| .\dev.ps1 smoke | Launch on both drivers, test failed GPU startup, saved settings and an altered dock |
| .\dev.ps1 build | build/kestrel.exe with debug checks |
| .\dev.ps1 release | build/kestrel-release.exe optimized with PDB and GPU validation disabled |

Task users can also run task test, task smoke or task run -- --theme light. The PowerShell script is authoritative. SDL_GPU_DRIVER selects direct3d12 or vulkan. Options are case sensitive. --frames takes 1 to 1000000 loop turns, --log-level takes debug, info, warning or error. --theme accepts dark or light. --headless logs versions and exits without starting video. Exit codes are 0 for success, 1 for startup or rendering failure, 2 for rejected arguments.

## A first reading

1. [main.odin](src/app/main.odin) parses a command and decides whether to start video.
2. [desktop.odin](src/app/desktop.odin) owns the resources. Follow one event through event_loop and then look back at the defer statements.
3. [render.odin](src/app/render.odin) consumes one command buffer. Follow the branch where the window has no picture.
4. [interface.odin](src/app/interface.odin) creates the default layout once. [title_bar.odin](src/app/title_bar.odin) turns drawing into requests for the loop.
5. [buttons.odin](src/ui/buttons.odin) contains the segmented control. [host_test.odin](src/app/host_test.odin) and [launch.py](tests/launch.py) show what the code promises.

See the [review packet](docs/reviews/0b.md), [roadmap](docs/roadmap.md), [decision register](docs/decisions/README.md), [architecture](docs/architecture.md), [coding style](docs/coding-style.md), [engineering standards](docs/engineering.md) and [agent instructions](AGENTS.md).
