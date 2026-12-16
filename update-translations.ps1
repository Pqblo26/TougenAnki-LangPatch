# TOUGEN ANKI Crimson Inferno - language patch: keep your own translation up to date after a game update
#   update-translations.bat          -> writes todo\*.json: texts still untranslated, new ones and changed ones
#   update-translations.bat -Merge   -> copies what you filled in todo\ into your translations, checks them and rebuilds
param([switch]$Merge, [string]$Skip = "")
$ErrorActionPreference = "Continue"
$root = $PSScriptRoot
$cfgF = Join-Path $root "config.json"
if (-not (Test-Path $cfgF)) { throw "Run setup.bat first." }
$cfg  = Get-Content $cfgF -Raw | ConvertFrom-Json
$ov   = if ($cfg.Overrides) { $cfg.Overrides } else { Join-Path $root "translations\$($cfg.Lang)" }
$tool = Join-Path $root "tools\build_bundle.py"
$work = Join-Path $root "work"
$todo = Join-Path $root "todo"
function Py { & $cfg.PythonExe -I @args }

if (-not $Merge) {
  $a = @($tool, "todo", (Join-Path $work "original.assets"), $todo, "--lang", $cfg.Lang, "--overrides", $ov)
  $prev = Join-Path $work "original.prev.assets"
  if (Test-Path $prev) { $a += @("--old", $prev) }
  if ($Skip) { $a += @("--skip", $Skip) }
  Py @a
  Write-Host ""
  Write-Host "Open the files in $todo and fill in ""translation"" (status: new / missing / changed)."
  Write-Host "Leave empty what you do not want to translate. Then run: update-translations.bat -Merge"
} else {
  if (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }) { throw "Close the game first." }
  Py $tool merge $todo $ov
  Py $tool check (Join-Path $work "original.assets") $ov
  if ($LASTEXITCODE -ne 0) { Write-Host "Fix the problems above (tags/placeholders must match the Japanese) and run -Merge again."; exit 1 }
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "setup.ps1") -Auto -Overrides $ov
}
