# Gera textClient.inc com texto em ingles real
# Combina textClient.inc (simbolos TID_) com textClient.txt.txt (textos em ingles)

$stringsFile = "c:\flyff\Server\Resource\textClient.txt.txt"
$incFile     = "c:\flyff\Server\Resource\textClient.inc"
$outFile     = "c:\flyff\Client\textClient.inc"

# Carregar mapeamento IDS_ -> texto em ingles
$strings = @{}
foreach ($line in [System.IO.File]::ReadAllLines($stringsFile)) {
    if ($line -match "^(IDS_TEXTCLIENT_INC_\d+)\s+(.+)$") {
        $strings[$Matches[1]] = $Matches[2].Trim()
    } elseif ($line -match "^(IDS_TEXTCLIENT_INC_\d+)\s*$") {
        $strings[$Matches[1]] = ""
    }
}

$incLines = [System.IO.File]::ReadAllLines($incFile)
$sb = New-Object System.Text.StringBuilder
$null = $sb.AppendLine("// textClient.inc : Client text (English)")
$null = $sb.AppendLine("")

$i = 0
while ($i -lt $incLines.Count) {
    $line = $incLines[$i]
    if ($line -match "^(TID_\w+)\s+(0x[0-9a-fA-F]+)") {
        $tidName = $Matches[1]
        $color   = $Matches[2]
        $null = $sb.AppendLine("$tidName $color")
        $i++
        # Pular ate '{'
        while ($i -lt $incLines.Count -and $incLines[$i].Trim() -ne "{") { $i++ }
        $null = $sb.AppendLine("{")
        $i++
        # Ler conteudo entre { }
        $content = ""
        while ($i -lt $incLines.Count -and $incLines[$i].Trim() -ne "}") {
            $t = $incLines[$i].Trim()
            if ($t -ne "") { $content = $t }
            $i++
        }
        # Resolver referencia IDS_ ou usar texto direto
        if ($content -match '^IDS_TEXTCLIENT_INC_(\d+)$') {
            $key = "IDS_TEXTCLIENT_INC_$($Matches[1])"
            if ($strings.ContainsKey($key)) {
                $text = $strings[$key] -replace '"', "'"
                $null = $sb.AppendLine("`t`"$text`"")
            } else {
                $null = $sb.AppendLine("`t`"`"")
            }
        } elseif ($content -match '^"') {
            $content = $content -replace '\\"', "'"
            $null = $sb.AppendLine("`t$content")
        } elseif ($content -ne "") {
            $null = $sb.AppendLine("`t`"$content`"")
        } else {
            $null = $sb.AppendLine("`t`"`"")
        }
        $null = $sb.AppendLine("}")
        $null = $sb.AppendLine("")
        $i++  # pular '}'
    } else {
        $i++
    }
}

# Salvar como ANSI (sem BOM)
$enc = [System.Text.Encoding]::GetEncoding(1252)
[System.IO.File]::WriteAllText($outFile, $sb.ToString(), $enc)

$info = Get-ChildItem $outFile
Write-Host "OK: $($info.Name) ($($info.Length) bytes)"
