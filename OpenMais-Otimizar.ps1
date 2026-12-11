# Open Mais Recursos v0.2 - explicit, one-shot optimization.
[CmdletBinding()]
param(
    [ValidateSet('Plan','Optimize','RestorePower')][string]$Mode='Plan',
    [switch]$CloseOptionalApps,
    [ValidatePattern('^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')][string]$PowerPlanGuid,
    [string]$ReportPath=(Join-Path $PSScriptRoot 'optimization-last.json')
)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
function Get-Memory {
    $o=Get-CimInstance Win32_OperatingSystem
    [pscustomobject]@{ totalMiB=[math]::Round($o.TotalVisibleMemorySize/1024,1); availableMiB=[math]::Round($o.FreePhysicalMemory/1024,1) }
}
function Get-PowerGuid {
    $out=powercfg.exe /getactivescheme
    if($LASTEXITCODE -ne 0){throw 'Cannot read active power plan'}
    $m=[regex]::Match(($out -join ' '),'(?i)\b[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\b')
    if(-not $m.Success){throw 'Active plan GUID missing'}
    $m.Value
}
function Set-ExistingPowerPlan([string]$Guid){
    $plans=powercfg.exe /list
    if($LASTEXITCODE -ne 0 -or ($plans -join ' ') -notmatch [regex]::Escape($Guid)){throw 'Power plan does not exist'}
    powercfg.exe /setactive $Guid | Out-Null
    if($LASTEXITCODE -ne 0 -or (Get-PowerGuid) -ne $Guid){throw 'Power plan change not verified'}
}
$before=Get-Memory
$powerBefore=Get-PowerGuid
$session=(Get-Process -Id $PID).SessionId
$allowed=@('WidgetBoard','MicrosoftStartFeedProvider','PhoneExperienceHost')
$targets=@(Get-Process -Name $allowed -ErrorAction SilentlyContinue | Where-Object SessionId -eq $session)
$actions=@()
if($Mode -eq 'RestorePower'){
    if(-not $PowerPlanGuid){throw 'Specify the original power plan GUID'}
    Set-ExistingPowerPlan $PowerPlanGuid
    $actions+=@([pscustomobject]@{action='restore-power';result='verified'})
}
elseif($Mode -eq 'Optimize'){
    if($PowerPlanGuid){
        Set-ExistingPowerPlan $PowerPlanGuid
        $actions+=@([pscustomobject]@{action='set-power';result='verified'})
    }
    if($CloseOptionalApps){
        foreach($p in $targets){
            try {
                # Only non-document optional UI apps in this session;
                # no browser, agent, service, antivirus or remote-access process.
                $p.Refresh()
                if($p.HasExited){continue}
                $name=$p.ProcessName
                $id=$p.Id
                if($name -notin $allowed -or $p.SessionId -ne $session){continue}
                $p.Kill()
                $closed=$p.WaitForExit(1500)
                $actions+=@([pscustomobject]@{action='close-optional';name=$name;pid=$id;result=if($closed){'closed'}else{'not-confirmed'}})
            }catch{$actions+=@([pscustomobject]@{action='close-optional';result='error';detail=$_.Exception.Message})}
        }
    }
}
Start-Sleep -Seconds 2
$after=Get-Memory
$report=[ordered]@{
    version='0.2';mode=$Mode;timestamp=(Get-Date).ToString('o')
    candidates=@($targets|ForEach-Object{[pscustomobject]@{name=$_.ProcessName;pid=$_.Id}})
    before=$before;after=$after;availableDeltaMiB=[math]::Round($after.availableMiB-$before.availableMiB,1)
    powerBefore=$powerBefore;powerAfter=(Get-PowerGuid);actions=$actions
    note='RAM varies naturally. Closing optional apps is temporary; Windows may reopen them. Higher power use may increase temperature; no GPU overclock, no RAM cleaning, no service changes.'
}
$report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $ReportPath -Encoding UTF8
$report|ConvertTo-Json -Depth 6

