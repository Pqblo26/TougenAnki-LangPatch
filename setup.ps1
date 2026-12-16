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
# Community translations shipped with this repo (translations\<lang>) fill the gaps of that language
$bundled = Join-Path $root "translations\$Lang"
if (-not $Overrides -and $Lang -and (Test-Path $bundled)) { $Overrides = $bundled }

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
$bundled = Join-Path $root "translations\$Lang"
if (-not $Overrides -and (Test-Path $bundled)) { $Overrides = $bundled }
if ($Overrides) { Write-Host "Extra translations: $Overrides" }
Write-Host "Language: $Lang (missing texts: $Fallback)"

# 3. Game must be closed
if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { throw "Close the game first." }

# 4. Python + UnityPy (UnityPy goes into .\pylib so the watcher can rebuild even when Windows starts it)
$pylib = Join-Path $root "pylib"
$pyExe = Get-Cfg "PythonExe" $null
if (-not ($pyExe -and (Test-Path $pyExe))) {
  $pyExe = $null
  foreach ($c in @(@("py","-3"), @("python"))) {
    try { $p = & $c[0] $c[1..9] -c "import sys; print(sys.executable)" 2>$null; if ($LASTEXITCODE -eq 0 -and $p -and (Test-Path $p)) { $pyExe = "$p".Trim(); break } } catch {}
  }
}
if (-not $pyExe) { throw "Python 3 not found. Install it from https://www.python.org/downloads/ (tick 'Add python.exe to PATH') and run this again." }
function Py { & $pyExe @args }
Py -c "import sys; sys.path.insert(0, r'$pylib'); import UnityPy" 2>$null
if ($LASTEXITCODE -ne 0) {
  Write-Host "Installing UnityPy into $pylib ..."
  Py -m pip install --upgrade --target $pylib UnityPy
  if ($LASTEXITCODE -ne 0) { throw "pip install UnityPy failed." }
}
$LogPath = Get-Cfg "LogPath" $null
if (-not $LogPath) { $LogPath = "$env:USERPROFILE\AppData\LocalLow\Com2us\Tougenanki\Player.log" }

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
# 6. Skins (optional, skins.txt): keep the translation-only build as work\patched_noskins.assets and put the skins on top.
#    If it fails, the translation is kept without skins.
$skinsPy = Join-Path $root "tools\skins.py"
if (Test-Path $skinsPy) {
  $noSk = Join-Path $work "patched_noskins.assets"
  Copy-Item (Join-Path $work "patched.new") $noSk -Force
  Py -I $skinsPy list $noSk (Join-Path $root "skins_list.txt")
  $skinsTxt = Join-Path $root "skins.txt"
  if (Test-Path $skinsTxt) {
    Py -I $skinsPy apply $noSk (Join-Path $work "patched.new") $skinsTxt --size (Join-Path $work "original.new")
    if ($LASTEXITCODE -ne 0) { Write-Host "SKINS: error (see above). Building without skins."; Copy-Item $noSk (Join-Path $work "patched.new") -Force }
  }
}
# Keep the previous original (only when the game really changed it) so update-translations can list new and changed texts
$prevO = Join-Path $work "original.assets"
if (Test-Path $prevO) {
  Py -c "import filecmp,sys; sys.exit(0 if filecmp.cmp(sys.argv[1], sys.argv[2], shallow=False) else 1)" $prevO (Join-Path $work "original.new")
  if ($LASTEXITCODE -eq 1) { Copy-Item $prevO (Join-Path $work "original.prev.assets") -Force }
}
Move-Item (Join-Path $work "original.new") (Join-Path $work "original.assets") -Force -ErrorAction Stop
Move-Item (Join-Path $work "patched.new")  (Join-Path $work "patched.assets") -Force -ErrorAction Stop

[pscustomobject]@{ GameDir = $GameDir; Lang = $Lang; Fallback = $Fallback; Overrides = $Overrides; PythonExe = $pyExe; LogPath = $LogPath } | ConvertTo-Json | Set-Content $cfgF -Encoding UTF8
Write-Host "Done. Now run autostart-on.bat once (or start watch.bat before the game every time)."
