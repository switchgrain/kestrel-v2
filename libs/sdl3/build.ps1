# Build the pinned SDL runtime with Kestrel's D3D12 native handle export.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$work = Join-Path $root '.tools/sdl3'
$version = '3.4.18'
$source = Join-Path $work "SDL3-$version"
$archive = Join-Path $work "SDL3-$version.zip"
New-Item -ItemType Directory -Force $work | Out-Null
if (!(Test-Path $archive)) {
    & curl.exe -fL "https://github.com/libsdl-org/SDL/releases/download/release-$version/SDL3-$version.zip" -o $archive
    if ($LASTEXITCODE) { throw 'Downloading SDL failed.' }
}
$expectedHash = '9CD42377704398796071B8597CD7E21DA254A43BAD98C4199739647ADC13FA6F'
$sha256 = [Security.Cryptography.SHA256]::Create()
try { $actualHash = [BitConverter]::ToString($sha256.ComputeHash([IO.File]::ReadAllBytes($archive))).Replace('-', '') }
finally { $sha256.Dispose() }
if ($actualHash -ne $expectedHash) {
    throw 'The SDL source archive does not match the pinned SHA-256.'
}
if (!(Test-Path $source)) {
    & "$env:SystemRoot/System32/tar.exe" -xf $archive -C $work
    if ($LASTEXITCODE) { throw 'Extracting SDL failed.' }
}

# The include sits inside SDL_GPU_D3D12, after the backend's private types.
$backend = Join-Path $source 'src/gpu/d3d12/SDL_gpu_d3d12.c'
$code = [IO.File]::ReadAllText($backend)
$include = '#include "kestrel_native_handles.h"'
if (!$code.Contains($include)) {
    $anchor = '#endif // SDL_GPU_D3D12'
    if (($code.Split(@($anchor), [StringSplitOptions]::None)).Length -ne 2) {
        throw 'The SDL backend changed. Review the native handle patch.'
    }
    [IO.File]::WriteAllText($backend, $code.Replace($anchor, "$include`n`n$anchor"))
}
Copy-Item (Join-Path $PSScriptRoot 'native_handles.h') (Join-Path $source 'src/gpu/d3d12/kestrel_native_handles.h')

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$installation) { throw 'Install the Visual Studio C++ workload with CMake.' }
$cmake = Join-Path $installation 'Common7/IDE/CommonExtensions/Microsoft/CMake/CMake/bin/cmake.exe'
$build = Join-Path $work 'build'
& $cmake -S $PSScriptRoot -B $build -A x64 "-DSDL_SOURCE=$source"
if ($LASTEXITCODE) { throw 'CMake configuration failed.' }
& $cmake --build $build --config Release --target SDL3-shared --parallel 8
if ($LASTEXITCODE) { throw 'The SDL build failed.' }
Copy-Item (Join-Path $build 'sdl/Release/SDL3.dll') (Join-Path $PSScriptRoot 'SDL3.dll')
Copy-Item (Join-Path $source 'LICENSE.txt') (Join-Path $PSScriptRoot 'LICENSE.txt')
