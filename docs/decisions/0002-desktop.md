# 0002 · Host and build inputs

Implemented for review on 2026-12-23. The C++ host is the behavior target. Use SDL 3.4.18 for windowing and GPU, Dear ImGui docking 1.93.0 with FreeType, and Slang 2026.21. Use V1's Windows bindings and libraries, pinned with local changes in deps.txt. The ImGui library includes ImPlot, unused by this host. Keep a separate Kestrel Odin preferences directory.

The simpler alternative was V1's startup SVG parsing and committed generated tables. Here the build validates and flattens paths and checks Slang reflection. This keeps application code smaller at the cost of Python during the build. It also avoids checking in two sources for icon geometry. SDK DXC and Slang compile the single shader for DXIL and SPIR-V. The usual desktop resources are embedded except SDL3.dll.

For replacement builds inspect libs/imgui/build.py and libs/sdl3/build.ps1 and recheck ABI, shader binding and both drivers. Preserve all licences under libs and assets/fonts. Slang is a build tool. Review backend requirements again before real 3D work, particularly the emitted SPIR-V version and the capabilities SDL requests.

