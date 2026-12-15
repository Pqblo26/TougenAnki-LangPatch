# Starts the watcher automatically every time the game starts, and nothing runs the rest of the time.
# It registers a Windows (WMI) event: "when Tougenanki.exe starts, run watch.ps1 -Once hidden".
# Needs administrator rights once (Windows will ask). autostart-off.bat removes it.
param([switch]$Off)
$root = $PSScriptRoot
$name = "TougenAnkiLangPatch"
$ns   = "root\subscription"

# Re-launch as administrator if needed
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
  $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" + $(if ($Off) { " -Off" } else { "" })
  Start-Process powershell -Verb RunAs -ArgumentList $a -Wait
  exit
}

# Remove any previous registration
Get-CimInstance -Namespace $ns -ClassName __FilterToConsumerBinding | Where-Object { "$($_.Filter)" -like "*$name*" } | Remove-CimInstance
Get-CimInstance -Namespace $ns -ClassName __EventFilter -Filter "Name='$name'" | Remove-CimInstance
Get-CimInstance -Namespace $ns -ClassName CommandLineEventConsumer -Filter "Name='$name'" | Remove-CimInstance
# Old version (Startup shortcut), if present
Remove-Item (Join-Path ([Environment]::GetFolderPath("Startup")) "$name.lnk") -ErrorAction SilentlyContinue

if ($Off) {
  if (-not (Get-Process | Where-Object { $_.ProcessName -match "^tougenanki$" })) { & (Join-Path $root "restore.ps1") | Out-Null }
  Write-Host "Done: the patch no longer starts with the game (watch.bat still works by hand)."
  Start-Sleep 4; exit
}
if (-not (Test-Path (Join-Path $root "config.json"))) { Write-Host "Run setup.bat first."; Start-Sleep 6; exit 1 }

$ps = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
$cmd = "`"$ps`" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $root 'watch.ps1')`" -Hidden -Once"
$filter = New-CimInstance -Namespace $ns -ClassName __EventFilter -Property @{
  Name = $name; EventNamespace = "root\cimv2"; QueryLanguage = "WQL"
  Query = "SELECT * FROM __InstanceCreationEvent WITHIN 1 WHERE TargetInstance ISA 'Win32_Process' AND TargetInstance.Name = 'Tougenanki.exe'"
}
$consumer = New-CimInstance -Namespace $ns -ClassName CommandLineEventConsumer -Property @{
  Name = $name; ExecutablePath = $ps; CommandLineTemplate = $cmd
}
New-CimInstance -Namespace $ns -ClassName __FilterToConsumerBinding -Property @{ Filter = [ref]$filter; Consumer = [ref]$consumer } | Out-Null
Write-Host "Done: from now on the translation is applied by itself every time you open the game."
Write-Host "Messages go to watch.log. To undo: autostart-off.bat"
Start-Sleep 6
