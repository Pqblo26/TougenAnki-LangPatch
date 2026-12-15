# Turns the hidden watcher on/off at Windows sign-in (shortcut in your Startup folder, no admin needed).
param([switch]$Off)
$root = $PSScriptRoot
$lnk  = Join-Path ([Environment]::GetFolderPath("Startup")) "TougenAnki-LangPatch.lnk"
if ($Off) {
  Remove-Item $lnk -ErrorAction SilentlyContinue
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*watch.ps1*-Hidden*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
  Start-Sleep 1
  if (-not (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" })) { & (Join-Path $root "restore.ps1") | Out-Null }
  Write-Host "Autostart off. Use watch.bat by hand again."
  exit
}
if (-not (Test-Path (Join-Path $root "config.json"))) { Write-Host "Run setup.bat first."; exit 1 }
$sh = New-Object -ComObject WScript.Shell
$s  = $sh.CreateShortcut($lnk)
$s.TargetPath = "$env:WINDIR\System32\wscript.exe"
$s.Arguments  = '"' + (Join-Path $root "watch-hidden.vbs") + '"'
$s.WorkingDirectory = $root
$s.Description = "TOUGEN ANKI language patch watcher"
$s.Save()
Start-Process "$env:WINDIR\System32\wscript.exe" ('"' + (Join-Path $root "watch-hidden.vbs") + '"')
Write-Host "Autostart on: the watcher is running now (hidden) and will start with Windows."
Write-Host "Just open the game. Messages: watch.log. To turn it off: autostart-off.bat"
