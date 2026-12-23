param([string]$EngineRoot = $env:UE_ROOT)
$ErrorActionPreference = 'Stop'
if (-not $EngineRoot) { throw 'Set UE_ROOT to the installed Unreal Engine directory.' }
$uat = Join-Path $EngineRoot 'Engine\Build\BatchFiles\RunUAT.bat'
if (-not (Test-Path $uat)) { throw "RunUAT not found: $uat" }
$version = Join-Path $EngineRoot 'Engine\Build\Build.version'
if (Test-Path $version) { Get-Content $version }
Write-Host "Unreal automation tool found: $uat"
Get-PSDrive -PSProvider FileSystem | Select-Object Name,Free,Used
Write-Host 'Preflight only: no build or installation performed.'
