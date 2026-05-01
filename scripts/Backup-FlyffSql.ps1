param(
    [string]$ServerInstance,
    [string]$OutputRoot,
    [string[]]$Databases = @('ACCOUNT_DBF', 'CHARACTER_01_DBF', 'LOGGING_01_DBF'),
    [switch]$UseSqlAuth,
    [string]$SqlUser,
    [string]$SqlPassword
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not $OutputRoot) {
    $OutputRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'backup\sql'
}

function Get-DsnServerInstance {
    $dsnRegistryPaths = @(
        'HKCU:\Software\ODBC\ODBC.INI\login',
        'HKLM:\SOFTWARE\ODBC\ODBC.INI\login',
        'HKLM:\SOFTWARE\WOW6432Node\ODBC\ODBC.INI\login'
    )

    foreach ($registryPath in $dsnRegistryPaths) {
        if (Test-Path $registryPath) {
            $dsn = Get-ItemProperty $registryPath
            if ($dsn.Server) {
                if ($dsn.Server -like 'np:*MSSQL$SQLEXPRESS*') {
                    return '(local)\SQLEXPRESS'
                }

                return $dsn.Server -replace '^np:', ''
            }
        }
    }

    return '(local)\\SQLEXPRESS'
}

function Invoke-SqlText {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Query,
        [string]$Database = 'master'
    )

    $arguments = @('-S', $ServerInstance, '-d', $Database, '-b', '-Q', $Query)
    if ($UseSqlAuth) {
        if (-not $SqlUser -or -not $SqlPassword) {
            throw 'SqlUser and SqlPassword are required when UseSqlAuth is set.'
        }

        $arguments += @('-U', $SqlUser, '-P', $SqlPassword)
    }
    else {
        $arguments += '-E'
    }

    & sqlcmd @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "sqlcmd failed with exit code $LASTEXITCODE"
    }
}

if (-not $ServerInstance) {
    $ServerInstance = Get-DsnServerInstance
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupDirectory = Join-Path $OutputRoot $timestamp
New-Item -ItemType Directory -Force -Path $backupDirectory | Out-Null

foreach ($database in $Databases) {
    $backupPath = Join-Path $backupDirectory ($database + '.bak')
    $sqlBackupPath = $backupPath.Replace("'", "''")
    $sqlDatabase = $database.Replace("]", "]]" )
    $query = "BACKUP DATABASE [$sqlDatabase] TO DISK = N'$sqlBackupPath' WITH COPY_ONLY, INIT, CHECKSUM, STATS = 10;"
    Invoke-SqlText -Query $query
}

$manifestPath = Join-Path $backupDirectory 'manifest.json'
$manifest = [ordered]@{
    createdAt = (Get-Date).ToString('o')
    serverInstance = $ServerInstance
    databases = $Databases
    backupDirectory = $backupDirectory
}
$manifest | ConvertTo-Json | Set-Content -Path $manifestPath -Encoding UTF8

Write-Host "SQL backups created in $backupDirectory"
