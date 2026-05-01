param(
    [string]$Root = "c:\flyff",
    [switch]$Strict
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Copy-Binary {
    param(
        [string]$Source,
        [string]$Destination,
        [bool]$Required = $true
    )

    if (-not (Test-Path $Source)) {
        if ($Required) {
            throw "Arquivo obrigatorio nao encontrado: $Source"
        }

        Write-Host "[warn] Nao encontrado (opcional): $Source"
        return $false
    }

    $destDir = Split-Path -Path $Destination -Parent
    if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }

    Copy-Item -Path $Source -Destination $Destination -Force
    Write-Host "[ok] $Source -> $Destination"
    return $true
}

$rootPath = [string](Resolve-Path -LiteralPath $Root | Select-Object -First 1 -ExpandProperty Path)

$map = @(
    @{ Source = Join-Path $rootPath "Source\Output\AccountServer\Release\AccountServer.exe"; Destination = Join-Path $rootPath "Server\Program\1. Account.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\Certifier\Release\Certifier.exe"; Destination = Join-Path $rootPath "Server\Program\2. Certifier.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\DatabaseServer\Release\DatabaseServer.exe"; Destination = Join-Path $rootPath "Server\Resource\3. Database.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\CoreServer\Release\CoreServer.exe"; Destination = Join-Path $rootPath "Server\Program\4. Core.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\LoginServer\Release\LoginServer.exe"; Destination = Join-Path $rootPath "Server\Program\5. Login.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\CacheServer\Release\CacheServer.exe"; Destination = Join-Path $rootPath "Server\Program\6. Cache.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\WorldServer\Release\WorldServer.exe"; Destination = Join-Path $rootPath "Server\Resource\7. World.exe"; Required = $true },
    @{ Source = Join-Path $rootPath "Source\Output\Neuz\NoGameguard\Neuz.exe"; Destination = Join-Path $rootPath "Client\Neuz.exe"; Required = $true }
)

# Patch client opcional: primeiro executavel encontrado vira Flyff.exe
$patchCandidates = @(
    (Join-Path $rootPath "Source\Output\BetaPatchClient\Release\BetaPatchClient.exe"),
    (Join-Path $rootPath "Source\Output\BetaPatchClient\Debug\BetaPatchClient.exe"),
    (Join-Path $rootPath "Source\Output\NewPatchClient\Release\NewPatchClient.exe"),
    (Join-Path $rootPath "Source\Output\NewPatchClient\Template\NewPatchClient.exe")
)

$changed = 0
foreach ($item in $map) {
    $ok = Copy-Binary -Source $item.Source -Destination $item.Destination -Required $item.Required
    if ($ok) { $changed++ }
}

$patchSource = $null
foreach ($candidate in $patchCandidates) {
    if (Test-Path $candidate) {
        $patchSource = $candidate
        break
    }
}

if ($null -ne $patchSource) {
    $ok = Copy-Binary -Source $patchSource -Destination (Join-Path $rootPath "Client\Flyff.exe") -Required $false
    if ($ok) { $changed++ }
}
else {
    Write-Host "[warn] Nenhum executavel de PatchClient encontrado para copiar como Client\\Flyff.exe"
}

Write-Host ""
Write-Host "[summary]"
Write-Host "arquivos_copiados=$changed"

if ($Strict.IsPresent -and $changed -lt $map.Count) {
    throw "Modo estrito: nem todos os binarios obrigatorios foram copiados."
}
