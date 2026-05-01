param(
    [Parameter(Mandatory = $true)]
    [string]$BackupDirectory,
    [string]$ServerInstance = '(local)\\SQLEXPRESS',
    [switch]$UseSqlAuth,
    [string]$SqlUser,
    [string]$SqlPassword,
    [switch]$ReplaceExisting
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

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

function Invoke-SqlScalar {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Query,
        [string]$Database = 'master'
    )

    $arguments = @('-S', $ServerInstance, '-d', $Database, '-h', '-1', '-W', '-Q', $Query)
    if ($UseSqlAuth) {
        if (-not $SqlUser -or -not $SqlPassword) {
            throw 'SqlUser and SqlPassword are required when UseSqlAuth is set.'
        }

        $arguments += @('-U', $SqlUser, '-P', $SqlPassword)
    }
    else {
        $arguments += '-E'
    }

    $result = & sqlcmd @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "sqlcmd failed with exit code $LASTEXITCODE"
    }

    return ($result | Select-Object -First 1).Trim()
}

if (-not (Test-Path $BackupDirectory)) {
    throw "Backup directory not found: $BackupDirectory"
}

$dataRoot = Invoke-SqlScalar -Query "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS nvarchar(4000));"
if (-not $dataRoot) {
    throw 'Unable to resolve SQL Server default data path.'
}

$logRoot = Invoke-SqlScalar -Query "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('InstanceDefaultLogPath') AS nvarchar(4000));"
if (-not $logRoot) {
    throw 'Unable to resolve SQL Server default log path.'
}

$replaceClause = if ($ReplaceExisting) { ', REPLACE' } else { '' }
$backupFiles = Get-ChildItem -Path $BackupDirectory -Filter *.bak | Sort-Object Name
if (-not $backupFiles) {
    throw 'No .bak files found in the backup directory.'
}

foreach ($backupFile in $backupFiles) {
    $databaseName = [System.IO.Path]::GetFileNameWithoutExtension($backupFile.Name)
    $sqlBackupPath = $backupFile.FullName.Replace("'", "''")
    $dataFile = (Join-Path $dataRoot ($databaseName + '.mdf')).Replace("'", "''")
    $logFile = (Join-Path $logRoot ($databaseName + '_log.ldf')).Replace("'", "''")

    $restoreQuery = @"
DECLARE @fileList TABLE
(
    LogicalName nvarchar(128),
    PhysicalName nvarchar(260),
    [Type] char(1),
    FileGroupName nvarchar(128),
    [Size] numeric(20,0),
    MaxSize numeric(20,0),
    FileId bigint,
    CreateLSN numeric(25,0),
    DropLSN numeric(25,0),
    UniqueId uniqueidentifier,
    ReadOnlyLSN numeric(25,0),
    ReadWriteLSN numeric(25,0),
    BackupSizeInBytes bigint,
    SourceBlockSize int,
    FileGroupId int,
    LogGroupGUID uniqueidentifier,
    DifferentialBaseLSN numeric(25,0),
    DifferentialBaseGUID uniqueidentifier,
    IsReadOnly bit,
    IsPresent bit,
    TDEThumbprint varbinary(32),
    SnapshotURL nvarchar(360)
);

INSERT INTO @fileList
EXEC('RESTORE FILELISTONLY FROM DISK = N''$sqlBackupPath''');

DECLARE @dataLogical nvarchar(128) = (SELECT TOP 1 LogicalName FROM @fileList WHERE [Type] = 'D' ORDER BY FileId);
DECLARE @logLogical nvarchar(128) = (SELECT TOP 1 LogicalName FROM @fileList WHERE [Type] = 'L' ORDER BY FileId);

IF DB_ID(N'$databaseName') IS NOT NULL
BEGIN
    ALTER DATABASE [$databaseName] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
END;

RESTORE DATABASE [$databaseName]
FROM DISK = N'$sqlBackupPath'
WITH MOVE @dataLogical TO N'$dataFile',
     MOVE @logLogical TO N'$logFile'$replaceClause,
     STATS = 10;

ALTER DATABASE [$databaseName] SET MULTI_USER;
"@

    Invoke-SqlText -Query $restoreQuery
}

Write-Host "SQL restore completed from $BackupDirectory"
