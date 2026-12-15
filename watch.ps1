# TOUGEN ANKI Crimson Inferno - language patch: watcher
# On launch the game compares its table bundle with the server catalog (xxHash64) and re-downloads it if it
# was changed. After the "Patch Status Changed. Checksum" step it does not check again, and opens the file
# right after. So: keep the ORIGINAL file while the game checks, swap in the patched one at "Checksum",
# and put the original back when the game closes.
# Start this BEFORE the game and leave the window open. Ctrl+C to quit.
$ErrorActionPreference = "SilentlyContinue"
$root   = $PSScriptRoot
$cfg    = Get-Content (Join-Path $root "config.json") -Raw | ConvertFrom-Json
if (-not $cfg) { Write-Host "Run setup.bat first."; Read-Host; exit 1 }
$bundle = "gamedata@table.standalonewindows64.assets"
$dest   = Join-Path $cfg.GameDir "Tougenanki_Data\StreamingAssets\patches\data\$bundle"
$orig   = Join-Path $root "work\original.assets"
$pat    = Join-Path $root "work\patched.assets"
$log    = "$env:USERPROFILE\AppData\LocalLow\Com2us\Tougenanki\Player.log"
$trigger = "Patch Status Changed. Checksum"

# No hashes on purpose (Get-FileHash fails on some PCs): copy, then check the date (Copy-Item keeps it).
function Put($src, $msg) {
  try { Copy-Item $src $dest -Force -ErrorAction Stop
        if ((Get-Item $dest).LastWriteTime -eq (Get-Item $src).LastWriteTime) { Write-Host (Get-Date -Format HH:mm:ss.fff) $msg; return } }
  catch { Write-Host (Get-Date -Format HH:mm:ss) "ERROR copying:" $_.Exception.Message }
}

$running = $false; $done = $false; $updated = $false; $pos = 0L; $tail = ""
Write-Host "Watching ($($cfg.Lang)). Start the game whenever you want."
if (Test-Path $dest) { Put $orig "Original in place (game closed)." }
while ($true) {
  # The anti-cheat hides the game's path and start time, so look it up by name
  $proc = Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }
  if (-not $proc) {
    if ($running) {
      Write-Host (Get-Date -Format HH:mm:ss) "Game closed."; $running = $false; Start-Sleep 2
      if ($updated) {
        Write-Host "The game downloaded new texts: rebuilding the patch..."
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "setup.ps1") -Auto
        Write-Host "Rebuilt. Next launch will be translated."
      } else { Put $orig "Original restored." }
    }
    $done = $false; $updated = $false
    Start-Sleep -Milliseconds 300; continue
  }
  if (-not $running) {
    # About 30 s pass before the check: plenty of time to put the original back
    $running = $true; $t0 = Get-Date; $pos = 0L; $tail = ""
    Write-Host (Get-Date -Format HH:mm:ss) "Game detected."
    Put $orig "Original in place."
    Write-Host (Get-Date -Format HH:mm:ss) "Waiting for the file check..."
  }
  if ($done) { Start-Sleep -Milliseconds 500; continue }
  # Only the new log (written after the game started) counts
  if ((Get-Item $log).LastWriteTime -lt $t0) { Start-Sleep -Milliseconds 15; continue }
  try {
    $fs = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite,Delete')
    if ($fs.Length -lt $pos) { $pos = 0L; $tail = "" }
    $fs.Seek($pos, 'Begin') | Out-Null
    $sr = New-Object IO.StreamReader($fs)
    $new = $sr.ReadToEnd(); $pos = $fs.Position; $sr.Close()
  } catch { $new = "" }
  $text = $tail + $new
  if ($text -match "(Deleted existing file|Download file).*gamedata@table") { $updated = $true }   # the game is downloading new tables
  if ($text.Contains($trigger)) {
    if ($updated) { Write-Host (Get-Date -Format HH:mm:ss) "Game update detected: this session stays in Japanese. Close the game to rebuild the patch." }
    else { Put $pat "Translation in place." }
    $done = $true
  }
  $tail = if ($text.Length -gt 300) { $text.Substring($text.Length - 300) } else { $text }
  Start-Sleep -Milliseconds 15
}
