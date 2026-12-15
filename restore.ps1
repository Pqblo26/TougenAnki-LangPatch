# Puts the original Japanese tables back.
$root = $PSScriptRoot
$cfg  = Get-Content (Join-Path $root "config.json") -Raw | ConvertFrom-Json
$dest = Join-Path $cfg.GameDir "Tougenanki_Data\StreamingAssets\patches\data\gamedata@table.standalonewindows64.assets"
if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { Write-Host "Close the game first."; exit 1 }
Copy-Item (Join-Path $root "work\original.assets") $dest -Force
Write-Host "Original restored. (If it is outdated, the game will simply download the right one.)"
