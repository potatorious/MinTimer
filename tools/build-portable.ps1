<#
.SYNOPSIS
    Builds dist\MinTimer-portable.zip, a MinTimer that runs without installing Python.

.DESCRIPTION
    Combines the official embeddable Python package, Tkinter from a full Python
    installation of the same version and the MinTimer source. MinTimer uses
    nothing outside the standard library, so nothing else is bundled.
    The launcher, MinTimer.exe, is the embeddable package's signed pythonw.exe under
    another name. Its signature stays valid, so Smart App Control lets it run.

    Requires a full Python installation (with Tkinter) whose version matches
    -PythonVersion, and an internet connection for the first build.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\build-portable.ps1
#>
[CmdletBinding()]
param(
    [string]$PythonVersion = "3.12.10",
    # SHA-256 of python-<PythonVersion>-embed-amd64.zip; update it with the version.
    [string]$EmbedSha256 = "4acbed6dd1c744b0376e3b1cf57ce906f9dc9e95e68824584c8099a63025a3c3",
    [string]$Python = "python"
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$work = Join-Path $root "build"
$cache = Join-Path $work "cache"
$stage = Join-Path $work "MinTimer"
$dist = Join-Path $root "dist"
$zip = Join-Path $dist "MinTimer-portable.zip"
$tag = ($PythonVersion -split "\.")[0..1] -join ""   # 3.12.10 -> 312

function Expand-Zip($Path, $Destination) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($Path, $Destination)
}

# Full Python installation that supplies Tkinter.
$info = & $Python -c "import sys, tkinter; print(sys.version.split()[0]); print(sys.base_prefix); print(sys.maxsize > 2**32)"
if ($LASTEXITCODE -ne 0) { throw "'$Python' could not import tkinter." }
$version, $base, $is64 = $info
if ($version -ne $PythonVersion) { throw "'$Python' is Python $version; it must be $PythonVersion to match the embeddable package." }
if ($is64 -ne "True") { throw "'$Python' must be 64-bit Python." }

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $cache, $stage, $dist | Out-Null

# 1. Embeddable Python, checked against the pinned hash and its signatures.
$embedName = "python-$PythonVersion-embed-amd64.zip"
$embed = Join-Path $cache $embedName
if (-not (Test-Path $embed)) {
    Write-Host "Downloading $embedName"
    Invoke-WebRequest "https://www.python.org/ftp/python/$PythonVersion/$embedName" -OutFile $embed -UseBasicParsing
}
$hash = (Get-FileHash $embed -Algorithm SHA256).Hash
if ($hash -ne $EmbedSha256) {
    Remove-Item $embed
    throw "$embedName has SHA-256 $hash, not the expected $EmbedSha256."
}
# Everything goes in runtime\, except what Windows must find next to the launcher:
# the launcher itself, the DLLs it loads at startup and the search-path file.
$runtime = Join-Path $stage "runtime"
Expand-Zip $embed $runtime
Move-Item (Join-Path $runtime "pythonw.exe") (Join-Path $stage "MinTimer.exe")
foreach ($name in "python$tag.dll", "python3.dll", "vcruntime140.dll", "vcruntime140_1.dll") {
    Move-Item (Join-Path $runtime $name) $stage
}

# Drop what MinTimer never loads: the console launcher, networking, SSL, hashing,
# SQLite, MSI, asyncio, multiprocessing, decimal, time zones, winsound, Unicode data
# and bz2/lzma (shutil, which tempfile imports, does without them).
$unused = "python.exe", "python.cat", "python$tag._pth", "_ssl.pyd", "libssl-3.dll",
          "_hashlib.pyd", "libcrypto-3.dll", "_sqlite3.pyd", "sqlite3.dll", "_msi.pyd",
          "_socket.pyd", "select.pyd", "_asyncio.pyd", "_overlapped.pyd", "_queue.pyd",
          "_multiprocessing.pyd", "_decimal.pyd", "_zoneinfo.pyd", "_wmi.pyd", "winsound.pyd",
          "unicodedata.pyd", "_bz2.pyd", "_lzma.pyd"
$unused | ForEach-Object { Remove-Item (Join-Path $runtime $_) -ErrorAction SilentlyContinue }

# 2. Tkinter: the extension and Tcl/Tk DLLs, their script libraries and the package.
foreach ($name in "_tkinter.pyd", "tcl86t.dll", "tk86t.dll", "zlib1.dll") {
    Copy-Item (Join-Path $base "DLLs\$name") $runtime
}
New-Item -ItemType Directory (Join-Path $runtime "tcl"), (Join-Path $runtime "Lib") | Out-Null
foreach ($name in "tcl8", "tcl8.6", "tk8.6") {
    Copy-Item (Join-Path $base "tcl\$name") (Join-Path $runtime "tcl") -Recurse
}
Copy-Item (Join-Path $base "Lib\tkinter") (Join-Path $runtime "Lib") -Recurse
Remove-Item (Join-Path $runtime "Lib\tkinter\test") -Recurse -Force -ErrorAction SilentlyContinue
# Tk's demo programs and Tcl's time zone database (MinTimer never formats Tcl clocks).
Remove-Item (Join-Path $runtime "tcl\tk8.6\demos"), (Join-Path $runtime "tcl\tcl8.6\tzdata") -Recurse -Force

# Every binary that came from Python must carry a valid signature.
$binaries = Get-ChildItem $stage, $runtime -File | Where-Object Extension -in ".exe", ".dll", ".pyd"
$unsigned = $binaries | Where-Object { (Get-AuthenticodeSignature $_.FullName).Status -ne "Valid" }
if ($unsigned) { throw "Not validly signed: $($unsigned.Name -join ', ')" }

# 3. MinTimer itself and the module that starts it.
$app = Join-Path $runtime "app"
New-Item -ItemType Directory $app | Out-Null
Copy-Item (Join-Path $root "mintimer_python"), (Join-Path $root "assets") $app -Recurse
Copy-Item (Join-Path $PSScriptRoot "portable\sitecustomize.py") $app
# Only the icon is read at run time; the licence notices stay with it.
Remove-Item (Join-Path $app "assets\preview.png"), (Join-Path $app "assets\material-replay.svg")
Get-ChildItem $stage -Recurse -Directory -Filter __pycache__ | Remove-Item -Recurse -Force

# Search path: the standard library, the runtime folder, Tkinter, MinTimer.
$pth = "runtime\python$tag.zip", "runtime", "runtime\Lib", "runtime\app", "import site"
Set-Content (Join-Path $stage "python$tag._pth") $pth -Encoding Ascii

# 4. The ZIP, holding one MinTimer folder.
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive $stage $zip
Remove-Item $stage -Recurse -Force

$size = (Get-Item $zip).Length / 1MB
Write-Host ("Built {0} ({1:N1} MB)" -f $zip, $size)
