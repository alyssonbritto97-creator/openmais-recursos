# Open Mais - resource audit, one-shot, no dependencies.
# Read-only by default; never changes services, registry or process state.
param([string]$ReportPath = (Join-Path $PSScriptRoot 'openmais-recursos-ultimo.json'))
$ErrorActionPreference = 'Stop'
function Read-Optional([scriptblock]$Query) {
    try { @(& $Query) } catch { @([pscustomobject]@{ error = $_.Exception.Message }) }
}
function MB($Bytes) { [math]::Round([double]$Bytes / 1MB, 1) }
$os = Get-CimInstance Win32_OperatingSystem
$proc = @(Get-CimInstance Win32_Process)
$cpu = @{}
foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) { $cpu[[int]$p.Id] = $p.CPU }
Start-Sleep -Seconds 1
$cores = [Environment]::ProcessorCount
$rates = @{}
foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
    if ($cpu.ContainsKey([int]$p.Id) -and $null -ne $cpu[[int]$p.Id] -and $null -ne $p.CPU) {
        $rates[[int]$p.Id] = [math]::Round([math]::Max(0,($p.CPU-$cpu[[int]$p.Id])*100/$cores),1)
    }
}
$rows = @($proc | ForEach-Object {
    [pscustomobject]@{ name=$_.Name; pid=$_.ProcessId; parentPid=$_.ParentProcessId; workingSetMB=(MB $_.WorkingSetSize); privateCommitMB=(MB $_.PrivatePageCount); cpuApproxPercent=$rates[[int]$_.ProcessId] }
})
$report = [ordered]@{
    version='0.1'; mode='audit'; timestamp=(Get-Date).ToString('o')
    ram=[ordered]@{ totalMB=(MB ($os.TotalVisibleMemorySize*1KB)); availableMB=(MB ($os.FreePhysicalMemory*1KB)); usedMB=(MB (($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)*1KB)) }
    processes=@($rows | Sort-Object workingSetMB -Descending)
    groups=@($rows | Group-Object name | ForEach-Object { [pscustomobject]@{ name=$_.Name; count=$_.Count; workingSetMB=[math]::Round(($_.Group | Measure-Object workingSetMB -Sum).Sum,1) } } | Sort-Object workingSetMB -Descending)
    services=@(Read-Optional { Get-CimInstance Win32_Service | Where-Object State -eq 'Running' | Select-Object Name,StartMode,ProcessId })
    startup=@(Read-Optional { Get-CimInstance Win32_StartupCommand | Select-Object Name,Location })
    scheduled=@(Read-Optional { Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' } | Select-Object TaskName,TaskPath,State })
    gpuAdapters=@(Read-Optional { Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion })
    gpuMemory=@(Read-Optional { Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUAdapterMemory | Select-Object Name,DedicatedUsage,SharedUsage })
    gpuProcessMemory=@(Read-Optional { Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUProcessMemory | Where-Object { $_.DedicatedUsage -gt 0 -or $_.SharedUsage -gt 0 } | Select-Object Name,DedicatedUsage,SharedUsage })
    gpuEngine=@(Read-Optional { Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine | Where-Object UtilizationPercentage -gt 0 | Select-Object Name,UtilizationPercentage })
    notes=@('Working sets may contain shared pages; group totals are not additive to physical use.','CPU sampled over approximately one second; low use does not prove a task is idle.','GPU counters depend on driver and Windows support. Memory fields from GPU counters are in bytes.')
}
$report | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $ReportPath -Encoding UTF8
[pscustomobject]@{ ram=$report.ram; top=@($report.groups | Select-Object -First 8); gpu=$report.gpuAdapters; gpuMemory=$report.gpuMemory; report=$ReportPath } | ConvertTo-Json -Depth 5
