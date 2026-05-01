param(
    [string]$Root = "c:\flyff\Source\Source",
    [string]$Extensions = ".c,.cc,.cpp,.cxx,.h,.hpp,.inl,.cs",
    [string]$ExcludeDirs = ".git,Output,Resource,Client,Database,node_modules",
    [switch]$WriteChanges,
    [switch]$DryRun,
    [switch]$Offline,
    [switch]$LibreTranslate,
    [string]$Model = "gpt-4o-mini",
    [string]$BaseUrl = "https://api.openai.com/v1",
    [string]$LibreTranslateUrl = "http://127.0.0.1:5000",
    [string]$LibreTranslateApiKey = "",
    [string]$CacheFile = ".korean_comment_translation_cache.json",
    [string]$GlossaryFile = ".korean_glossary_ptbr.json",
    [int]$MaxFiles = 0,
    [int]$SleepMs = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-ApiKey {
    if ($env:OPENAI_API_KEY -and $env:OPENAI_API_KEY.Trim().Length -gt 0) {
        return $env:OPENAI_API_KEY.Trim()
    }
    throw "OPENAI_API_KEY n?o definido."
}

function Get-DefaultOfflineGlossary {
    $g = [ordered]@{}
    $g["무버"] = "mover"
    $g["동작"] = "acao"
    $g["상태"] = "estado"
    $g["플래그"] = "flag"
    $g["대기"] = "espera"
    $g["전진"] = "avanco"
    $g["후진"] = "recuo"
    $g["왼쪽"] = "esquerda"
    $g["오른쪽"] = "direita"
    $g["이동"] = "movimento"
    $g["점프"] = "pulo"
    $g["전투"] = "combate"
    $g["공격"] = "ataque"
    $g["피격"] = "recebendo dano"
    $g["죽음"] = "morte"
    $g["서버"] = "servidor"
    $g["클라이언트"] = "cliente"
    $g["동기화"] = "sincronizacao"
    $g["최대"] = "maximo"
    $g["최소"] = "minimo"
    $g["시간"] = "tempo"
    $g["검사"] = "verificacao"
    $g["실패"] = "falha"
    $g["성공"] = "sucesso"
    $g["아이템"] = "item"
    $g["스킬"] = "skill"
    $g["레벨"] = "nivel"
    $g["경험치"] = "experiencia"
    $g["파티"] = "party"
    $g["몬스터"] = "monstro"
    $g["데미지"] = "dano"
    $g["쿨타임"] = "recarga"
    return $g
}

function Get-OfflineGlossary {
    param([string]$Path)

    $defaultGlossary = Get-DefaultOfflineGlossary

    if (-not (Test-Path $Path)) {
        return $defaultGlossary
    }

    try {
        $raw = Get-Content -Path $Path -Raw -Encoding UTF8
        if (-not $raw) {
            return $defaultGlossary
        }

        $jsonObj = ConvertFrom-Json -InputObject $raw
        if ($null -eq $jsonObj) {
            return $defaultGlossary
        }

        $merged = [ordered]@{}
        foreach ($k in $defaultGlossary.Keys) {
            $merged[$k] = [string]$defaultGlossary[$k]
        }

        foreach ($p in $jsonObj.PSObject.Properties) {
            $merged[[string]$p.Name] = [string]$p.Value
        }

        return $merged
    }
    catch {
        return $defaultGlossary
    }
}

function Test-HasKorean {
    param([string]$Text)
    return [bool]([regex]::IsMatch($Text, "[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]"))
}

function Read-TextWithEncoding {
    param([string]$Path)

    $bytes = [System.IO.File]::ReadAllBytes($Path)

    $encodings = @(
        [System.Text.Encoding]::UTF8,
        [System.Text.Encoding]::GetEncoding(949),
        [System.Text.Encoding]::GetEncoding("euc-kr"),
        [System.Text.Encoding]::GetEncoding(28591)
    )

    foreach ($enc in $encodings) {
        try {
            $text = $enc.GetString($bytes)
            return @{ Text = $text; Encoding = $enc }
        }
        catch {
            continue
        }
    }

    throw "Falha ao detectar encoding em $Path"
}

function Write-TextWithEncoding {
    param(
        [string]$Path,
        [string]$Text,
        [System.Text.Encoding]$Encoding
    )

    [System.IO.File]::WriteAllText($Path, $Text, $Encoding)
}

function Get-Cache {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        return @{}
    }

    try {
        $raw = Get-Content -Path $Path -Raw -Encoding UTF8
        if (-not $raw) { return @{} }
        $obj = ConvertFrom-Json -InputObject $raw
        if ($null -eq $obj) { return @{} }

        $table = @{}
        foreach ($p in $obj.PSObject.Properties) {
            $table[$p.Name] = [string]$p.Value
        }
        return $table
    }
    catch {
        return @{}
    }
}

function Save-Cache {
    param(
        [string]$Path,
        [hashtable]$Cache
    )

    $json = $Cache | ConvertTo-Json -Depth 4
    Set-Content -Path $Path -Value $json -Encoding UTF8
}

function Invoke-Translate {
    param(
        [string]$Text,
        [string]$ApiKey,
        [string]$Model,
        [string]$BaseUrl
    )

    $uri = "$($BaseUrl.TrimEnd('/'))/chat/completions"
    $headers = @{
        Authorization = "Bearer $ApiKey"
        "Content-Type" = "application/json"
    }

    $bodyObj = @{
        model = $Model
        temperature = 0
        messages = @(
            @{
                role = "system"
                content = "Translate Korean developer comments into Brazilian Portuguese. Preserve identifiers, numbers, punctuation, and technical terms when needed. Return only the translated text."
            },
            @{
                role = "user"
                content = $Text
            }
        )
    }

    $body = $bodyObj | ConvertTo-Json -Depth 8
    $resp = Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -Body $body
    $result = $resp.choices[0].message.content

    if (-not $result) {
        throw "Resposta de tradu??o vazia."
    }

    return $result.Trim()
}

function Invoke-TranslateOffline {
    param(
        [string]$Text,
        [hashtable]$Glossary
    )

    $translated = $Text

    # Replace longer terms first to reduce partial overlap.
    $keys = $Glossary.Keys | Sort-Object { $_.Length } -Descending
    foreach ($k in $keys) {
        $v = [string]$Glossary[$k]
        if ($translated.Contains($k)) {
            $translated = $translated.Replace($k, $v)
        }
    }

    return $translated
}

function Invoke-TranslateLibre {
    param(
        [string]$Text,
        [string]$ServerUrl,
        [string]$ApiKey
    )

    $uri = "$($ServerUrl.TrimEnd('/'))/translate"

    $bodyObj = @{
        q = $Text
        source = "ko"
        target = "pt"
        format = "text"
    }

    if ($ApiKey -and $ApiKey.Trim().Length -gt 0) {
        $bodyObj["api_key"] = $ApiKey.Trim()
    }

    $body = $bodyObj | ConvertTo-Json -Depth 4
    $resp = Invoke-RestMethod -Method Post -Uri $uri -ContentType "application/json" -Body $body

    if ($null -eq $resp -or -not $resp.translatedText) {
        throw "Resposta invalida do LibreTranslate."
    }

    return ([string]$resp.translatedText).Trim()
}

function Split-CoreWhitespace {
    param([string]$Text)

    $left = ([regex]::Match($Text, "^\s*")).Value
    $right = ([regex]::Match($Text, "\s*$")).Value

    $start = $left.Length
    $len = $Text.Length - $left.Length - $right.Length
    if ($len -lt 0) { $len = 0 }

    $core = if ($len -gt 0) { $Text.Substring($start, $len) } else { "" }

    return @{ Left = $left; Core = $core; Right = $right }
}

function Translate-CommentFragment {
    param(
        [string]$Fragment,
        [string]$ApiKey,
        [string]$Model,
        [string]$BaseUrl,
        [hashtable]$Cache,
        [bool]$Offline,
        [bool]$UseLibreTranslate,
        [string]$LibreTranslateUrl,
        [string]$LibreTranslateApiKey,
        [hashtable]$OfflineGlossary,
        [int]$SleepMs
    )

    # line comment
    if ($Fragment.StartsWith("//")) {
        $prefix = "//"
        $body = $Fragment.Substring(2)
    }
    elseif ($Fragment.StartsWith("/*") -and $Fragment.EndsWith("*/")) {
        $prefix = "/*"
        $suffix = "*/"
        $body = $Fragment.Substring(2, $Fragment.Length - 4)
    }
    else {
        return @{ Text = $Fragment; Changed = $false }
    }

    if (-not (Test-HasKorean -Text $body)) {
        return @{ Text = $Fragment; Changed = $false }
    }

    $parts = Split-CoreWhitespace -Text $body
    $core = $parts.Core

    if (-not $core -or -not (Test-HasKorean -Text $core)) {
        return @{ Text = $Fragment; Changed = $false }
    }

    if ($Cache.ContainsKey($core)) {
        $translated = [string]$Cache[$core]
    }
    else {
        if ($Offline) {
            $translated = Invoke-TranslateOffline -Text $core -Glossary $OfflineGlossary
        }
        elseif ($UseLibreTranslate) {
            $translated = Invoke-TranslateLibre -Text $core -ServerUrl $LibreTranslateUrl -ApiKey $LibreTranslateApiKey
        }
        else {
            $translated = Invoke-Translate -Text $core -ApiKey $ApiKey -Model $Model -BaseUrl $BaseUrl
        }
        $Cache[$core] = $translated
        if ($SleepMs -gt 0) {
            Start-Sleep -Milliseconds $SleepMs
        }
    }

    if ($translated -eq $core) {
        return @{ Text = $Fragment; Changed = $false }
    }

    $newBody = "$($parts.Left)$translated$($parts.Right)"

    if ($prefix -eq "//") {
        return @{ Text = "$prefix$newBody"; Changed = $true }
    }

    return @{ Text = "$prefix$newBody$suffix"; Changed = $true }
}

function Process-File {
    param(
        [string]$Path,
        [string]$ApiKey,
        [string]$Model,
        [string]$BaseUrl,
        [hashtable]$Cache,
        [bool]$Offline,
        [bool]$UseLibreTranslate,
        [string]$LibreTranslateUrl,
        [string]$LibreTranslateApiKey,
        [hashtable]$OfflineGlossary,
        [bool]$Write,
        [int]$SleepMs
    )

    $read = Read-TextWithEncoding -Path $Path
    $text = [string]$read.Text
    $encoding = $read.Encoding

    $commentRegex = [regex]::new("(?ms)/\*.*?\*/|//.*?$")
    $script:__currentTranslatedCount = 0

    $newText = $commentRegex.Replace($text, {
        param($m)
        $res = Translate-CommentFragment -Fragment $m.Value -ApiKey $ApiKey -Model $Model -BaseUrl $BaseUrl -Cache $Cache -Offline $Offline -UseLibreTranslate $UseLibreTranslate -LibreTranslateUrl $LibreTranslateUrl -LibreTranslateApiKey $LibreTranslateApiKey -OfflineGlossary $OfflineGlossary -SleepMs $SleepMs
        if ($res.Changed) {
            $script:__currentTranslatedCount = $script:__currentTranslatedCount + 1
        }
        return $res.Text
    })

    $translatedCount = [int]$script:__currentTranslatedCount
    Remove-Variable -Name __currentTranslatedCount -Scope Script -ErrorAction SilentlyContinue

    $changed = $newText -ne $text
    if ($changed -and $Write) {
        Write-TextWithEncoding -Path $Path -Text $newText -Encoding $encoding
    }

    return @{ Changed = $changed; Count = $translatedCount; Encoding = $encoding.WebName }
}

if ($WriteChanges -and $DryRun) {
    throw "Use apenas um modo: -WriteChanges ou -DryRun"
}

if ($Offline.IsPresent -and $LibreTranslate.IsPresent) {
    throw "Use apenas um modo de traducao: -Offline ou -LibreTranslate"
}

$writeMode = $WriteChanges.IsPresent
if (-not $writeMode -and -not $DryRun.IsPresent) {
    # Safe default
    $DryRun = $true
}

$useLibreTranslate = $LibreTranslate.IsPresent

$apiKey = ""
if (-not $Offline.IsPresent -and -not $useLibreTranslate) {
    $apiKey = Get-ApiKey
}

$rootPath = (Resolve-Path $Root).Path
$extSet = $Extensions.Split(",") | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ -ne "" }
$excludeSet = $ExcludeDirs.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }

$cachePath = if ([System.IO.Path]::IsPathRooted($CacheFile)) { $CacheFile } else { Join-Path $rootPath $CacheFile }
$cache = Get-Cache -Path $cachePath

$glossaryPath = if ([System.IO.Path]::IsPathRooted($GlossaryFile)) { $GlossaryFile } else { Join-Path $rootPath $GlossaryFile }
$offlineGlossary = Get-OfflineGlossary -Path $glossaryPath

$files = @(Get-ChildItem -Path $rootPath -Recurse -File | Where-Object {
    $extOk = $extSet -contains $_.Extension.ToLower()
    if (-not $extOk) { return $false }

    foreach ($ex in $excludeSet) {
        if ($_.FullName -match [regex]::Escape("\\$ex\\")) {
            return $false
        }
    }
    return $true
})

if ($MaxFiles -gt 0) {
    $files = @($files | Select-Object -First $MaxFiles)
}

if (-not $files -or $files.Count -eq 0) {
    Write-Host "[info] Nenhum arquivo encontrado."
    exit 0
}

Write-Host "[info] Arquivos para scan: $($files.Count)"
$modeLabel = if ($writeMode) { "WRITE" } else { "DRY-RUN" }
Write-Host "[info] Modo: $modeLabel"
if ($Offline.IsPresent) {
    Write-Host "[info] Traducao: OFFLINE (sem API)"
}
elseif ($useLibreTranslate) {
    Write-Host "[info] Traducao: LIBRETRANSLATE"
    Write-Host "[info] LibreTranslateUrl: $LibreTranslateUrl"
}
else {
    Write-Host "[info] Traducao: OPENAI"
}

$changedFiles = 0
$totalComments = 0
$errors = 0
$index = 0

foreach ($f in $files) {
    $index++
    try {
        $r = Process-File -Path $f.FullName -ApiKey $apiKey -Model $Model -BaseUrl $BaseUrl -Cache $cache -Offline $Offline.IsPresent -UseLibreTranslate $useLibreTranslate -LibreTranslateUrl $LibreTranslateUrl -LibreTranslateApiKey $LibreTranslateApiKey -OfflineGlossary $offlineGlossary -Write $writeMode -SleepMs $SleepMs
        if ($r.Changed) {
            $changedFiles++
            $totalComments += [int]$r.Count
            Write-Host "[ok] $index/$($files.Count) $($f.FullName) | encoding=$($r.Encoding) | translated_comments=$($r.Count)"
        }
    }
    catch {
        $errors++
        Write-Host "[error] $($f.FullName): $($_.Exception.Message)"
    }
}

Save-Cache -Path $cachePath -Cache $cache

Write-Host ""
Write-Host "[summary]"
Write-Host "changed_files=$changedFiles"
Write-Host "translated_comments=$totalComments"
Write-Host "errors=$errors"
Write-Host "cache=$cachePath"
if ($Offline.IsPresent) {
    Write-Host "glossary=$glossaryPath"
}
if ($useLibreTranslate) {
    Write-Host "libretranslate_url=$LibreTranslateUrl"
}

if (-not $writeMode) {
    Write-Host "[info] Dry-run concluido. Rode com -WriteChanges para aplicar."
}

if ($errors -gt 0) {
    exit 1
}

exit 0
