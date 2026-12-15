' Starts watch.ps1 with no window (used by autostart-on.bat)
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
CreateObject("WScript.Shell").Run "powershell -NoProfile -ExecutionPolicy Bypass -File """ & dir & "\watch.ps1"" -Hidden", 0, False
