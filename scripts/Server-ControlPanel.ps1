param(
    [ValidateSet("menu", "start", "stop", "restart", "status", "build-deploy")]
    [string]$Action = "menu",
    [string]$Root = "c:\flyff",
    [string]$Config = "Server\Program\ServerPanel.config.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Resolve-AbsolutePath {
    param([string]$BasePath, [string]$RelativeOrAbsolute)

    if ([System.IO.Path]::IsPathRooted($RelativeOrAbsolute)) {
        return $RelativeOrAbsolute
    }

    return (Join-Path $BasePath $RelativeOrAbsolute)
}

function Load-Config {
    param([string]$RootPath, [string]$ConfigPath)

    $fullPath = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute $ConfigPath
    if (-not (Test-Path $fullPath)) {
        throw "Arquivo de configuracao nao encontrado: $fullPath"
    }

    $json = Get-Content -Path $fullPath -Raw -Encoding UTF8
    $cfg = ConvertFrom-Json -InputObject $json
    if ($null -eq $cfg) {
        throw "Falha ao carregar configuracao: $fullPath"
    }

    return @{ Config = $cfg; Path = $fullPath }
}

function Get-ProcessNameFromPath {
    param([string]$ExePath)
    return [System.IO.Path]::GetFileNameWithoutExtension($ExePath)
}

function Get-RunningProcess {
    param([string]$ExePath)

    $full = [System.IO.Path]::GetFullPath($ExePath)
    $name = Get-ProcessNameFromPath -ExePath $ExePath

    $procs = Get-CimInstance Win32_Process -Filter "Name = '$name.exe'" -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        if ($p.ExecutablePath -and ([System.IO.Path]::GetFullPath($p.ExecutablePath) -ieq $full)) {
            return $p
        }
    }

    return $null
}

function Start-ServiceEntry {
    param(
        [string]$RootPath,
        [object]$Service,
        [int]$DefaultDelaySec
    )

    $exePath = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute ([string]$Service.Path)
    $workDir = if ($Service.WorkingDir) {
        Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute ([string]$Service.WorkingDir)
    }
    else {
        Split-Path -Path $exePath -Parent
    }

    if (-not (Test-Path $exePath)) {
        throw "Executavel nao encontrado para $($Service.Name): $exePath"
    }

    $already = Get-RunningProcess -ExePath $exePath
    if ($null -ne $already) {
        Write-Host "[skip] $($Service.Name) ja esta em execucao (PID=$($already.ProcessId))"
    }
    else {
        $args = if ($Service.Args) { [string]$Service.Args } else { "" }
        if ([string]::IsNullOrWhiteSpace($args)) {
            $proc = Start-Process -FilePath $exePath -WorkingDirectory $workDir -PassThru
        }
        else {
            $proc = Start-Process -FilePath $exePath -WorkingDirectory $workDir -ArgumentList $args -PassThru
        }
        Write-Host "[ok] Iniciado $($Service.Name) (PID=$($proc.Id))"
    }

    $hasDelayProp = $Service.PSObject.Properties.Name -contains 'DelayAfterStartSec'
    $delaySec = if ($hasDelayProp -and $Service.DelayAfterStartSec -ne $null) { [int]$Service.DelayAfterStartSec } else { $DefaultDelaySec }
    if ($delaySec -gt 0) {
        Write-Host "[info] Aguardando $delaySec s apos $($Service.Name)..."
        Start-Sleep -Seconds $delaySec
    }
}

function Stop-ServiceEntry {
    param(
        [string]$RootPath,
        [object]$Service,
        [int]$StopTimeoutSec
    )

    $exePath = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute ([string]$Service.Path)
    $proc = Get-RunningProcess -ExePath $exePath
    if ($null -eq $proc) {
        Write-Host "[skip] $($Service.Name) nao esta em execucao"
        return
    }

    Write-Host "[info] Encerrando $($Service.Name) (PID=$($proc.ProcessId))"
    $psProc = Get-Process -Id $proc.ProcessId -ErrorAction SilentlyContinue
    if ($null -ne $psProc) {
        $null = $psProc.CloseMainWindow()
        $deadline = (Get-Date).AddSeconds($StopTimeoutSec)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
            $probe = Get-Process -Id $proc.ProcessId -ErrorAction SilentlyContinue
            if ($null -eq $probe) {
                Write-Host "[ok] $($Service.Name) finalizado de forma graciosa"
                return
            }
        }

        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
        Write-Host "[warn] $($Service.Name) finalizado com forca"
    }
}

function Show-Status {
    param([string]$RootPath, [object]$Services)

    Write-Host ""
    Write-Host "=== Status dos Servicos ==="
    foreach ($svc in $Services) {
        $exePath = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute ([string]$svc.Path)
        $proc = Get-RunningProcess -ExePath $exePath
        if ($null -eq $proc) {
            Write-Host ("[down] {0}" -f $svc.Name)
        }
        else {
            Write-Host ("[up]   {0} (PID={1})" -f $svc.Name, $proc.ProcessId)
        }
    }
}

function Invoke-BuildDeploy {
    param([string]$RootPath, [string]$MsbuildPath, [string]$SolutionPath, [string]$Configuration, [string]$Platform)

    $msbuild = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute $MsbuildPath
    $solution = Resolve-AbsolutePath -BasePath $RootPath -RelativeOrAbsolute $SolutionPath

    if (-not (Test-Path $msbuild)) {
        throw "MSBuild nao encontrado: $msbuild"
    }
    if (-not (Test-Path $solution)) {
        throw "Solution nao encontrada: $solution"
    }

    Write-Host "[info] Compilando servidor..."
    & $msbuild $solution /m /t:Build /p:Configuration=$Configuration /p:Platform=$Platform /nologo
    if ($LASTEXITCODE -ne 0) {
        throw "Falha na compilacao (exitcode=$LASTEXITCODE)"
    }

    Write-Host "[info] Copiando binarios para pastas finais..."
    $deployScript = Join-Path $RootPath "scripts\Deploy-Compiles.ps1"
    & powershell -NoProfile -ExecutionPolicy Bypass -File $deployScript -Root $RootPath
    if ($LASTEXITCODE -ne 0) {
        throw "Falha no deploy de binarios (exitcode=$LASTEXITCODE)"
    }
}

$rootPath = (Resolve-Path $Root).Path
$loaded = Load-Config -RootPath $rootPath -ConfigPath $Config
$cfg = $loaded.Config
$configPath = $loaded.Path

$services = @($cfg.Services)
if ($services.Count -eq 0) {
    throw "Nenhum servico definido em $configPath"
}

$defaultDelaySec = if ($cfg.DefaultDelaySec -ne $null) { [int]$cfg.DefaultDelaySec } else { 0 }
$stopTimeoutSec = if ($cfg.StopTimeoutSec -ne $null) { [int]$cfg.StopTimeoutSec } else { 10 }

function Start-All {
    foreach ($svc in $services | Where-Object { $_.AutoStart -ne $false }) {
        Start-ServiceEntry -RootPath $rootPath -Service $svc -DefaultDelaySec $defaultDelaySec
    }
}

function Stop-All {
    $autoServices = @($services | Where-Object { $_.AutoStart -ne $false })
    [array]::Reverse($autoServices)
    foreach ($svc in $autoServices) {
        Stop-ServiceEntry -RootPath $rootPath -Service $svc -StopTimeoutSec $stopTimeoutSec
    }
}

switch ($Action) {
    "start" {
        Start-All
        Show-Status -RootPath $rootPath -Services $services
    }
    "stop" {
        Stop-All
        Show-Status -RootPath $rootPath -Services $services
    }
    "restart" {
        Stop-All
        Start-All
        Show-Status -RootPath $rootPath -Services $services
    }
    "status" {
        Show-Status -RootPath $rootPath -Services $services
    }
    "build-deploy" {
        Invoke-BuildDeploy -RootPath $rootPath -MsbuildPath ([string]$cfg.Build.MsbuildPath) -SolutionPath ([string]$cfg.Build.SolutionPath) -Configuration ([string]$cfg.Build.Configuration) -Platform ([string]$cfg.Build.Platform)
    }
    "menu" {
        while ($true) {
            Write-Host ""
            Write-Host "=== Painel de Controle Flyff ==="
            Write-Host "1) Status"
            Write-Host "2) Start Servidores"
            Write-Host "3) Stop Servidores"
            Write-Host "4) Restart Servidores"
            Write-Host "5) Build + Deploy"
            Write-Host "0) Sair"
            $opt = Read-Host "Escolha"

            switch ($opt) {
                "1" { Show-Status -RootPath $rootPath -Services $services }
                "2" { Start-All; Show-Status -RootPath $rootPath -Services $services }
                "3" { Stop-All; Show-Status -RootPath $rootPath -Services $services }
                "4" { Stop-All; Start-All; Show-Status -RootPath $rootPath -Services $services }
                "5" { Invoke-BuildDeploy -RootPath $rootPath -MsbuildPath ([string]$cfg.Build.MsbuildPath) -SolutionPath ([string]$cfg.Build.SolutionPath) -Configuration ([string]$cfg.Build.Configuration) -Platform ([string]$cfg.Build.Platform) }
                "0" { break }
                default { Write-Host "Opcao invalida" }
            }

            if ($opt -eq "0") { break }
        }
    }
}
