# SDL3 runtime

`SDL3.dll` is SDL 3.4.18 for Windows x64 with Kestrel's private D3D12 native handle export.
Normal builds copy this runtime beside the executable. Odin's `vendor:sdl3` supplies the public API binding
and import library. The private export is inherited from V1. This host uses only public SDL entry points.

`pwsh -File libs/sdl3/build.ps1` downloads the release source archive, checks its SHA-256, inserts `native_handles.h` into
the D3D12 backend, and builds the DLL with Visual Studio's C++ tools and CMake. Sources and intermediate files
are in `.tools/sdl3/`. The resulting DLL and upstream licence are copied into this directory. Compiler and linker
use `/Brepro`.

The source archive, version and checksum are pinned in `build.ps1` and recorded in `deps.txt`. On an update, review
the backend's device and command buffer layout and the lifetime of its native objects, rebuild the runtime, and run
dev.ps1 smoke on Direct3D 12 and Vulkan. The extension reads SDL's internal structs from inside that same
SDL build.
