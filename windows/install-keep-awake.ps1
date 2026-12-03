# Installs windows/keep-awake.ps1 as a scheduled task that runs at logon, hidden.
# Run from PowerShell on Windows (no elevation needed):
#   powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\home\<you>\llm-lab\windows\install-keep-awake.ps1
# Remove with: Unregister-ScheduledTask -TaskName llm-lab-keep-awake -Confirm:$false

$ErrorActionPreference = 'Stop'
$name = 'llm-lab-keep-awake'
$dir  = Join-Path $env:LOCALAPPDATA 'llm-lab'
$dest = Join-Path $dir 'keep-awake.ps1'

# Copy to a local folder so the task doesn't depend on WSL being up to read the script.
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'keep-awake.ps1') -Destination $dest -Force

$action   = New-ScheduledTaskAction -Execute 'powershell.exe' `
              -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$dest`""
$trigger  = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
              -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew `
              -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)

Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings `
  -Description 'Keeps the PC awake while llama-server has a model loaded (llm-lab).' -Force | Out-Null
Start-ScheduledTask -TaskName $name
Write-Host "Installed and started $name. Log: $dir\keep-awake.log"
