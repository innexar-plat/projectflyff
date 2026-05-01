Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$requiredPaths = @(
    '.github/workflows/repo-ci.yml',
    '.github/workflows/self-hosted-build.yml',
    'docs/CONTEXT.md',
    'scripts/Backup-FlyffSql.ps1',
    'scripts/Restore-FlyffSql.ps1',
    'Source/Source/all/all.sln'
)

foreach ($requiredPath in $requiredPaths) {
    if (-not (Test-Path $requiredPath)) {
        throw "Required path missing: $requiredPath"
    }
}

$solutionText = Get-Content 'Source/Source/all/all.sln' -Raw
$projectMatches = [regex]::Matches($solutionText, '"(?<path>\.\.\\[^\"]+\.vcxproj)"')
foreach ($projectMatch in $projectMatches) {
    $projectPath = Join-Path 'Source/Source/all' $projectMatch.Groups['path'].Value
    if (-not (Test-Path $projectPath)) {
        throw "Solution project missing: $projectPath"
    }
}

$trackedFiles = git ls-files
$forbiddenPatterns = @(
    '^Server/error_.*\.log$',
    '^Server/CQuery-LogFile_.*\.txt$',
    '^Server/Program/.*\.(log|txt|exe|dll|pdb)$',
    '^Server/Resource/.*\.(log|exe|dll|pdb)$',
    '^Client/Log/',
    '^Client/.*\.(exe|dll|pdb)$',
    '^backup/sql/',
    '\.(bak|trn|mdf|ldf)$'
)

$forbiddenTracked = foreach ($trackedFile in $trackedFiles) {
    foreach ($pattern in $forbiddenPatterns) {
        if ($trackedFile -match $pattern) {
            $trackedFile
            break
        }
    }
}

if ($forbiddenTracked) {
    throw "Forbidden tracked artifacts found:`n$($forbiddenTracked -join "`n")"
}

Write-Host 'Repository layout validation passed.'
