# Keeps Windows awake while llama-server has a model loaded.
#
# Windows only counts keyboard and mouse input as activity, so chatting from a
# phone over Tailscale doesn't stop the PC from sleeping. This loop checks
# llama-server every minute. While a model is loaded (or loading) it asks
# Windows not to sleep. Once llama-server puts the model to sleep after its idle
# timeout (sleep-idle-seconds in config/models.ini), the request is dropped and
# the normal Windows sleep timer applies again.
#
# Installed and started at logon by windows/install-keep-awake.ps1.
# Log: %LOCALAPPDATA%\llm-lab\keep-awake.log (state changes only).

$ErrorActionPreference = 'Continue'
$api      = 'http://127.0.0.1:8080/v1/models'
$interval = 60
$log      = Join-Path $env:LOCALAPPDATA 'llm-lab\keep-awake.log'

Add-Type -Namespace LlmLab -Name Power -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
'@
$ES_CONTINUOUS      = [uint32]'0x80000000'
$ES_SYSTEM_REQUIRED = [uint32]'0x00000001'

function Write-Log($msg) {
    try {
        if ((Test-Path $log) -and (Get-Item $log).Length -gt 1MB) { Remove-Item $log -Force }
        Add-Content -Path $log -Value ("{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date), $msg)
    } catch {}
}

$awake = $null
Write-Log 'started'
while ($true) {
    $busy = $false
    try {
        $models = (Invoke-RestMethod -Uri $api -TimeoutSec 5).data
        $busy = [bool]($models | Where-Object { $_.status.value -in 'loaded', 'loading' })
    } catch {
        # llama-server not reachable (WSL still starting, stack down): don't hold the PC awake.
    }

    if ($busy) {
        # Same thread every time, so the continuous flag stays in force until cleared.
        [void][LlmLab.Power]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED)
    } elseif ($awake -ne $false) {
        [void][LlmLab.Power]::SetThreadExecutionState($ES_CONTINUOUS)
    }
    if ($busy -ne $awake) {
        Write-Log $(if ($busy) { 'model loaded: keeping PC awake' } else { 'no model loaded: normal sleep allowed' })
        $awake = $busy
    }
    Start-Sleep -Seconds $interval
}
