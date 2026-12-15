# TOUGEN ANKI Crimson Inferno - skin swap: applies skins.txt on top of the language patch (game CLOSED).
# It does not touch the game: it only rebuilds work\patched.assets, which the watcher puts in place when the game starts.
$ErrorActionPreference = "Continue"
$root = $PSScriptRoot
$work = Join-Path $root "work"
$cfg  = Get-Content (Join-Path $root "config.json") -Raw | ConvertFrom-Json
if (-not $cfg) { Write-Host "Run setup.bat first."; exit 1 }
$py   = $cfg.PythonExe
if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { Write-Host "Close the game first."; exit 1 }
$base = Join-Path $work "patched_noskins.assets"   # translation without skins (backup)
if (-not (Test-Path $base)) { Copy-Item (Join-Path $work "patched.assets") $base }
$tool = Join-Path $root "tools\skins.py"
& $py -I $tool list $base (Join-Path $root "skins_list.txt")
& $py -I $tool apply $base (Join-Path $work "patched.new") (Join-Path $root "skins.txt") --size (Join-Path $work "original.assets")
if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: skins not applied. The game stays as it was."; Remove-Item (Join-Path $work "patched.new") -ErrorAction SilentlyContinue; exit 1 }
Move-Item (Join-Path $work "patched.new") (Join-Path $work "patched.assets") -Force
Write-Host "Skins ready. Start the game as usual (the watcher puts them in place)."
