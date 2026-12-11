# RecursoMax: optional service demand management.
# References: Windows Service Trigger Events; WinUtil (MIT) design for reversible
# settings; System Informer (MIT) process tree concept. Original implementation.
# No persistent agent, no security/network/remote-access service changes.
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param(
    [ValidateSet('Plan','SetDemand','Start','Restore')][string]$Mode='Plan',
    [ValidateSet('XblAuthManager','XblGameSave','XboxNetApiSvc')][string]$ServiceName,
    [string]$BackupPath=(Join-Path $PSScriptRoot 'demand-backup.json')
)
$ErrorActionPreference='Stop'
$allowed=@('XblAuthManager','XblGameSave','XboxNetApiSvc')
function Get-ServiceInfo([string]$Name) {
    if($Name -notin $allowed){throw 'Service outside the supported list'}
    $row=Get-CimInstance Win32_Service -Filter "Name='$Name'"
    if(-not $row){return}
    $s=Get-Service -Name $Name
    $reg=Get-ItemProperty -LiteralPath ("HKLM:\SYSTEM\CurrentControlSet\Services\"+$Name) -Name DelayedAutoStart -ErrorAction SilentlyContinue
    $triggers=@(sc.exe qtriggerinfo $Name 2>&1 | ForEach-Object { "$_" })
    $triggerExit=$LASTEXITCODE
    [pscustomobject]@{
        name=$Name; state=$row.State; startMode=$row.StartMode
        delayedAuto=($reg.DelayedAutoStart -eq 1)
        dependents=@($s.DependentServices | ForEach-Object Name)
        dependencies=@($s.ServicesDependedOn | ForEach-Object Name)
        triggerQueryExit=$triggerExit; triggerInfo=$triggers
        eligible=($row.State -eq 'Stopped' -and $row.StartMode -eq 'Auto' -and $reg.DelayedAutoStart -ne 1 -and @($s.DependentServices).Count -eq 0)
    }
}
if($Mode -eq 'Plan'){
    $services=@(foreach($n in $allowed){Get-ServiceInfo $n})
    $p=@(Get-CimInstance Win32_Process)
    $map=@{}
    foreach($r in $p){$map[[int]$r.ProcessId]=$r.Name}
    $rows=@($p | ForEach-Object {
        [pscustomobject]@{name=$_.Name;pid=$_.ProcessId;parentPid=$_.ParentProcessId;parent=$map[[int]$_.ParentProcessId];privateMiB=[math]::Round($_.PrivatePageCount/1MB,1)}
    })
    $groups=@($rows|Group-Object name,parentPid|Where-Object Count -gt 1|ForEach-Object{
        [pscustomobject]@{name=$_.Group[0].name;parentPid=$_.Group[0].parentPid;count=$_.Count;privateMiB=[math]::Round(($_.Group|Measure-Object privateMiB -Sum).Sum,1)}
    }|Sort-Object privateMiB -Descending)
    [pscustomobject]@{mode='Plan';services=$services;processGroups=$groups;note='Groups may be normal helper processes, not duplicates. Manual start does not guarantee a native trigger. No changes.'}|ConvertTo-Json -Depth 6
    return
}
if(-not $ServiceName){throw 'Choose an explicit supported service name'}
$info=Get-ServiceInfo $ServiceName
if(-not $info){throw 'Service not installed'}
if($Mode -eq 'SetDemand'){
    if(-not $info.eligible){throw 'Only stopped, automatic, non-delayed services without dependents are eligible'}
    if(Test-Path -LiteralPath $BackupPath){throw 'Backup already exists; use a new path to avoid overwriting it'}
    if($PSCmdlet.ShouldProcess($ServiceName,'Save original startup mode and set Manual')){
        # Save before change; never force-stop a running service.
        $info|ConvertTo-Json -Depth 5|Out-File -LiteralPath $BackupPath -Encoding utf8 -NoClobber
        Set-Service -Name $ServiceName -StartupType Manual
        if((Get-ServiceInfo $ServiceName).startMode -ne 'Manual'){throw 'Change not verified; backup retained'}
        Get-ServiceInfo $ServiceName
    }
} elseif($Mode -eq 'Start'){
    if($info.startMode -eq 'Disabled'){throw 'Disabled service is not changed'}
    if($PSCmdlet.ShouldProcess($ServiceName,'Start explicitly on demand')){
        Start-Service -Name $ServiceName
        Get-ServiceInfo $ServiceName
    }
} elseif($Mode -eq 'Restore'){
    $saved=Get-Content -LiteralPath $BackupPath -Raw|ConvertFrom-Json
    if($saved.name -ne $ServiceName -or $saved.startMode -ne 'Auto' -or $saved.delayedAuto -or -not $saved.eligible){throw 'Backup does not match a supported original state'}
    if($info.startMode -ne 'Manual'){throw 'Current mode changed externally; no restore attempted'}
    if($PSCmdlet.ShouldProcess($ServiceName,'Restore original Automatic startup')){
        Set-Service -Name $ServiceName -StartupType Automatic
        if((Get-ServiceInfo $ServiceName).startMode -ne 'Auto'){throw 'Restore not verified'}
        Get-ServiceInfo $ServiceName
    }
}
