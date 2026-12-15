# TOUGEN ANKI Crimson Inferno - language patch: setup / rebuild
# Builds work\patched.assets from YOUR game files. Run it with the game CLOSED.
param(
  [string]$GameDir,
  [string]$Lang,
  [string]$Fallback,
  [string]$Overrides,
  [switch]$Auto      # no questions: reuse config.json (used by watch.ps1 after a game update)
)
# "Continue" on purpose: with "Stop", Windows PowerShell 5 turns Python warnings on stderr into errors
$ErrorActionPreference = "Continue"
$root   = $PSScriptRoot
$cfgF   = Join-Path $root "config.json"
$work   = Join-Path $root "work"
$bundle = "gamedata@table.standalonewindows64.assets"
$langs  = "es","eng","fr","de","it","pt","id","th","kor","zh_cn","zh_tw","jpn"

$cfg = if (Test-Path $cfgF) { Get-Content $cfgF -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
function Get-Cfg($name, $value) { if ($value) { return $value }; if ($cfg.PSObject.Properties[$name]) { return $cfg.$name }; return $null }
$GameDir   = Get-Cfg "GameDir" $GameDir
$Lang      = Get-Cfg "Lang" $Lang
$Fallback  = Get-Cfg "Fallback" $Fallback
$Overrides = Get-Cfg "Overrides" $Overrides
if (-not $Fallback) { $Fallback = "eng,jpn" }

# 1. Game folder
if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir "Tougenanki.exe"))) {
  if ($Auto) { throw "GameDir not set. Run setup.bat once by hand." }
  $guess = @("$env:USERPROFILE\tougenanki", "C:\tougenanki", "D:\tougenanki") | Where-Object { Test-Path (Join-Path $_ "Tougenanki.exe") } | Select-Object -First 1
  if ($guess) { $GameDir = $guess } else {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Select the game folder (the one with Tougenanki.exe)"
    if ($dlg.ShowDialog() -ne "OK") { throw "No folder selected." }
    $GameDir = $dlg.SelectedPath
  }
  if (-not (Test-Path (Join-Path $GameDir "Tougenanki.exe"))) { throw "Tougenanki.exe not found in $GameDir" }
}
Write-Host "Game folder: $GameDir"

# 2. Language
if (-not $Lang) {
  if ($Auto) { throw "Lang not set. Run setup.bat once by hand." }
  Write-Host "Languages: $($langs -join ', ')"
  $Lang = Read-Host "Language code (e.g. es, eng, fr)"
}
if ($langs -notcontains $Lang) { throw "Unknown language: $Lang" }
Write-Host "Language: $Lang (missing texts: $Fallback)"

# 3. Game must be closed
if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { throw "Close the game first." }

# 4. Python + UnityPy
$py = $null
foreach ($c in @(@("py","-3"), @("python"))) {
  try { & $c[0] $c[1..9] --version *> $null; if ($LASTEXITCODE -eq 0) { $py = $c; break } } catch {}
}
if (-not $py) { throw "Python 3 not found. Install it from https://www.python.org/downloads/ (tick 'Add python.exe to PATH') and run this again." }
function Py { & $py[0] $py[1..9] @args }
Py -c "import UnityPy" 2>$null
if ($LASTEXITCODE -ne 0) { Write-Host "Installing UnityPy..."; Py -m pip install --user UnityPy; if ($LASTEXITCODE -ne 0) { throw "pip install UnityPy failed." } }

# 5. Copy the game's current (original) bundle and build the patched one
$sa  = Join-Path $GameDir "Tougenanki_Data\StreamingAssets"
$src = Join-Path $sa "patches\data\$bundle"
if (-not (Test-Path $src)) { $src = Join-Path $sa "bundles\data\$bundle"; Write-Host "Note: no downloaded update yet, using the installed tables. Open the game once and run setup again after the first download." }
New-Item -ItemType Directory -Force $work | Out-Null
Copy-Item $src (Join-Path $work "original.new") -Force -ErrorAction Stop
$args2 = @((Join-Path $root "tools\build_bundle.py"), "build", (Join-Path $work "original.new"), (Join-Path $work "patched.new"), "--lang", $Lang, "--fallback", $Fallback)
if ($Overrides) { $args2 += @("--overrides", $Overrides) }
Py -I @args2
if ($LASTEXITCODE -ne 0) {
  Remove-Item (Join-Path $work "*.new") -ErrorAction SilentlyContinue
  throw "Build failed. If it says 'already patched', run restore.bat (or open the game and accept the download) and try again."
}
Move-Item (Join-Path $work "original.new") (Join-Path $work "original.assets") -Force -ErrorAction Stop
Move-Item (Join-Path $work "patched.new")  (Join-Path $work "patched.assets") -Force -ErrorAction Stop

[pscustomobject]@{ GameDir = $GameDir; Lang = $Lang; Fallback = $Fallback; Overrides = $Overrides } | ConvertTo-Json | Set-Content $cfgF -Encoding UTF8
Write-Host "Done. From now on start watch.bat before the game."
