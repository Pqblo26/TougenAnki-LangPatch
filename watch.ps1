# TOUGEN ANKI Crimson Inferno - language patch: watcher
# On launch the game compares its table bundle with the server catalog (xxHash64) and re-downloads it if it
# was changed. After the "Patch Status Changed. Checksum" step it does not check again, and opens the file
# right after. So: keep the ORIGINAL file while the game checks, swap in the patched one at "Checksum",
# and put the original back when the game closes.
# Start this BEFORE the game and leave the window open (Ctrl+C to quit),
# or run autostart-on.bat once so it starts hidden with Windows (messages go to watch.log).
param([switch]$Hidden, [switch]$Once)   # -Once: quit when the game closes (used when Windows starts it with the game)
$ErrorActionPreference = "SilentlyContinue"
$root   = $PSScriptRoot
$logOut = Join-Path $root "watch.log"
function Say { $line = ($args -join " "); if ($Hidden) { Add-Content -Path $logOut -Value ((Get-Date -Format "yyyy-MM-dd ") + $line) -Encoding UTF8 } else { Write-Host $line } }
# Only one watcher at a time (e.g. the hidden one plus watch.bat)
# (Global: the copy started with the game runs as SYSTEM, in another session)
$first = $false
try { $mutex = New-Object System.Threading.Mutex($false, "Global\TougenAnkiLangPatchWatcher"); $first = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $first = $true } catch { $first = $false }
if (-not $first) { if (-not $Hidden) { Say "The watcher is already running (autostart). Nothing to do."; Start-Sleep 5 }; exit 0 }
if ($Hidden -and (Test-Path $logOut) -and (Get-Item $logOut).Length -gt 200KB) { Remove-Item $logOut }
$cfg    = Get-Content (Join-Path $root "config.json") -Raw | ConvertFrom-Json
if (-not $cfg) { Say "Run setup.bat first."; if (-not $Hidden) { Read-Host }; exit 1 }
$bundle = "gamedata@table.standalonewindows64.assets"
$dest   = Join-Path $cfg.GameDir "Tougenanki_Data\StreamingAssets\patches\data\$bundle"
$orig   = Join-Path $root "work\original.assets"
$pat    = Join-Path $root "work\patched.assets"
$log    = if ($cfg.LogPath) { $cfg.LogPath } else { "$env:USERPROFILE\AppData\LocalLow\Com2us\Tougenanki\Player.log" }
$trigger = "Patch Status Changed. Checksum"
$early   = "[Patch][MakePatchList] finished"   # the game compares the files here; after the 2nd one the table bundle is checked
try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass = "High" } catch {}

# No hashes on purpose (Get-FileHash fails on some PCs): copy, then check the date (Copy-Item keeps it).
function Put($src, $msg, [int]$tries = 1) {
  # tries > 1: keep retrying (every 5 ms) while the game holds the file for a moment
  for ($i = 1; $i -le $tries; $i++) {
    try { Copy-Item $src $dest -Force -ErrorAction Stop
          if ((Get-Item $dest).LastWriteTime -eq (Get-Item $src).LastWriteTime) { Say (Get-Date -Format HH:mm:ss.fff) $msg $(if ($i -gt 1) { "(try $i)" }); return } }
    catch { if ($i -eq $tries) { Say (Get-Date -Format HH:mm:ss.fff) "ERROR copying:" $_.Exception.Message } else { Start-Sleep -Milliseconds 5 } }
  }
}

# Is the file in the game folder one of ours (original or patched)? If not, the game downloaded a new one (update).
function Known { if (-not (Test-Path $dest)) { return $true }
  $t = (Get-Item $dest).LastWriteTime; return ($t -eq (Get-Item $orig).LastWriteTime -or $t -eq (Get-Item $pat).LastWriteTime) }
function Rebuild {
  Say "The game downloaded new texts: rebuilding the patch..."
  $setup = Join-Path $root "setup.ps1"
  # Through Say so the log stays UTF-8 (a plain *>> writes UTF-16 into it)
  if ($Hidden) { & powershell -NoProfile -ExecutionPolicy Bypass -File $setup -Auto *>&1 | ForEach-Object { Say "$_" } }
  else { & powershell -NoProfile -ExecutionPolicy Bypass -File $setup -Auto }
  Say "Rebuilt. Next launch will be translated."
}

$startedAt = Get-Date
$running = $false; $done = $false; $updated = $false; $pos = 0L; $tail = ""; $mpl = 0; $cnt = 0
Say "Watching ($($cfg.Lang)). Start the game whenever you want."
if (Test-Path $dest) {
  if (-not (Known) -and -not (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" })) { Rebuild }
  elseif (Known) { Put $orig "Original in place (game closed)." }
}
while ($true) {
  # The anti-cheat hides the game's path and start time, so look it up by name
  $proc = Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" }
  if (-not $proc) {
    if ($running) {
      Say (Get-Date -Format HH:mm:ss) "Game closed."; $running = $false; Start-Sleep 2
      if (-not (Known)) { $updated = $true }   # the file is not ours any more: the game downloaded a new one
      if ($updated) { Rebuild } else { Put $orig "Original restored." }
      if ($Once) { exit 0 }
    }
    $done = $false; $updated = $false
    if ($Once -and ((Get-Date) - $startedAt).TotalSeconds -gt 120) { exit 0 }   # started with the game but it is gone
    Start-Sleep -Milliseconds 1000; continue   # the game needs ~30 s to reach the check, so 1 s is plenty
  }
  if (-not $running) {
    # About 30 s pass before the check: plenty of time to put the original back
    $running = $true; $t0 = Get-Date; $pos = 0L; $tail = ""; $mpl = 0; $cnt = 0
    Say (Get-Date -Format HH:mm:ss) "Game detected."
    if (Known) { Put $orig "Original in place."; Say (Get-Date -Format HH:mm:ss) "Waiting for the file check..." }
    else { $updated = $true; $done = $true; Say (Get-Date -Format HH:mm:ss) "The game has a newer table than the patch: this session stays in Japanese. Close the game to rebuild the patch." }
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
  $mpl += ([regex]::Matches($new, [regex]::Escape($early))).Count
  foreach ($m in [regex]::Matches($new, "result count : (\d+)")) { $cnt += [int]$m.Groups[1].Value }   # files the game will download
  # Early swap only when nothing is going to be downloaded; otherwise wait for "Checksum" (after the download)
  if (($mpl -ge 2 -and $cnt -eq 0) -or $text.Contains($trigger)) {
    if ($updated) { Say (Get-Date -Format HH:mm:ss) "Game update detected: this session stays in Japanese. Close the game to rebuild the patch." }
    else { Put $pat "Translation in place." 400 }
    $done = $true
  }
  $tail = if ($text.Length -gt 300) { $text.Substring($text.Length - 300) } else { $text }
  Start-Sleep -Milliseconds 15
}
