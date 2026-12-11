# RecursoMax - Windows resource management.
[CmdletBinding()]
param(
    [ValidateSet('Audit','Plan','Optimize','RestorePower')][string]$Mode='Audit',
    [switch]$CloseOptionalApps,
    [string]$PowerPlanGuid
)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root=$PSScriptRoot
if($Mode -eq 'Audit'){
    & (Join-Path $root 'OpenMais-Recursos.ps1') -ReportPath (Join-Path $root 'resource-audit.json')
} else {
    $argsMap=@{Mode=$Mode;ReportPath=(Join-Path $root 'optimization-last.json')}
    if($CloseOptionalApps){$argsMap.CloseOptionalApps=$true}
    if($PowerPlanGuid){$argsMap.PowerPlanGuid=$PowerPlanGuid}
    & (Join-Path $root 'OpenMais-Otimizar.ps1') @argsMap
}
