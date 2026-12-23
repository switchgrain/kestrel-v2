param(
    [ValidateSet('build','run','test','check','smoke','release','setup')]
    [string]$Action = 'build',
    [Parameter(ValueFromRemainingArguments=$true)] [string[]]$AppArgs
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Invoke-Checked([string]$Program, [string[]]$Parameters) {
    & $Program @Parameters
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with $LASTEXITCODE" }
}

$pin = (Get-Content odin-version.txt -Raw).Trim()
$version = odin version
if ($LASTEXITCODE -or "$version" -notlike "*$pin*") { throw "Expected Odin $pin. Got $version" }
New-Item -ItemType Directory -Force build | Out-Null
$python = "$PSScriptRoot\build\python\cpython-3.13.18-windows-x86_64-none\python.exe"
if ($env:KESTREL_PYTHON) { $python = $env:KESTREL_PYTHON }
if (!(Test-Path -LiteralPath $python)) {
    if ($env:KESTREL_PYTHON) { throw 'Check KESTREL_PYTHON' }
    Invoke-Checked uv @('python','install','3.13.18','--no-bin','--install-dir',"$PSScriptRoot\build\python")
}
$slang = 'build\slang-2026.21\bin\slangc.exe'
if (!(Test-Path $slang)) {
    $archive = 'slang-2026.21-windows-x86_64.zip'
    if (!(Test-Path "build\$archive")) {
        Invoke-WebRequest "https://github.com/shader-slang/slang/releases/download/v2026.21/$archive" -OutFile "build\$archive" -UseBasicParsing
    }
    $hash = (Get-FileHash "build\$archive" -Algorithm SHA256).Hash
    if ($hash -ne '4b6f509e73397175ed36a341beb7ad15f4fff5feaf5f6d95fecf896c0d86b8de') {
        throw 'Invalid Slang archive. Inspect the cached file under build before retrying.'
    }
    New-Item -ItemType Directory -Force build\slang-2026.21 | Out-Null
    Invoke-Checked tar.exe @('-xf',"build\$archive",'-C','build\slang-2026.21')
}
$dxc = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin\10.0.26100.0\x64'
if (!(Test-Path "$dxc\dxcompiler.dll") -or !(Test-Path "$dxc\dxil.dll")) { throw 'Install Windows SDK 10.0.26100.0' }
if ($Action -eq 'setup') { return }

Invoke-Checked $python @('-B','tools/design.py','src/ui/design_generated.odin')
Invoke-Checked $python @('-B','tools/shaders.py',$slang,$dxc,'src/app/shader_fixture.slang','build')
$common = @('src/app','-collection:kestrel=src','-collection:libs=libs','-warnings-as-errors','-vet','-strict-style','-vet-tabs')
if ($Action -eq 'check') {
    Invoke-Checked odin (@('check') + $common)
    return
}
Copy-Item libs/sdl3/SDL3.dll build/SDL3.dll -Force
if ($Action -eq 'test') {
    Invoke-Checked $python @('-B','-m','unittest','discover','-s','tools')
    Invoke-Checked odin (@('test') + $common + @('-out:build/host-tests.exe','-define:ODIN_TEST_THREADS=1'))
}
$exe = 'build/kestrel.exe'
$mode = @('-debug')
if ($Action -eq 'release') {
    $exe = 'build/kestrel-release.exe'
    $mode = @('-debug','-o:speed','-define:KESTREL_VALIDATE_GPU=false','-subsystem:windows')
}
Invoke-Checked odin (@('build') + $common + $mode + @("-out:$exe",'-resource:src/app/kestrel.rc'))
if ($Action -eq 'run') {
    & ".\$exe" @AppArgs
    exit $LASTEXITCODE
}
if ($Action -in 'test','smoke') {
    $checks = @('-B','tests/launch.py',$exe)
    if ($Action -eq 'smoke') { $checks += '--desktop' }
    Invoke-Checked $python $checks
}
