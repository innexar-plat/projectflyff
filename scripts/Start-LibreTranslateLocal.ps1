param(
    [string]$ContainerName = "libretranslate-local",
    [int]$Port = 5000
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$docker = Get-Command docker -ErrorAction SilentlyContinue
if ($null -eq $docker) {
    throw "Docker nao encontrado. Instale Docker Desktop para usar LibreTranslate local."
}

$exists = docker ps -a --filter "name=$ContainerName" --format "{{.Names}}"
if ($exists -contains $ContainerName) {
    Write-Host "[info] Container ja existe. Reiniciando..."
    docker start $ContainerName | Out-Null
}
else {
    Write-Host "[info] Criando container $ContainerName na porta $Port..."
    docker run -d --name $ContainerName -p "$Port`:5000" libretranslate/libretranslate | Out-Null
}

Write-Host "[ok] LibreTranslate local ativo em: http://127.0.0.1:$Port"
Write-Host "[ok] Teste rapido: http://127.0.0.1:$Port/languages"
