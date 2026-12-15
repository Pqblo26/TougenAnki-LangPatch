# Removes all skins: back to the translation without skins (game CLOSED). skins.txt is kept.
$root = $PSScriptRoot; $work = Join-Path $root "work"
if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { Write-Host "Close the game first."; exit 1 }
$base = Join-Path $work "patched_noskins.assets"
if (-not (Test-Path $base)) { Write-Host "No skins applied."; exit 0 }
Copy-Item $base (Join-Path $work "patched.assets") -Force
Write-Host "Skins removed. (skins.txt is kept: run skins.bat to put them back.)"
