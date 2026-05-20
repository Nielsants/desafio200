# Script para incrementar o número de build
# Uso: powershell -ExecutionPolicy Bypass -File update_build_number.ps1

$buildFile = "lib/build_number.dart"

if (!(Test-Path $buildFile)) {
    Set-Content $buildFile "// Este arquivo é gerado automaticamente. Não edite manualmente.`nconst int buildNumber = 1;"
    Write-Host "Arquivo build_number.dart criado com buildNumber = 1"
    exit 0
}

$content = Get-Content $buildFile -Raw
$pattern = "const int buildNumber = ([0-9]+);"

if ($content -match $pattern) {
    $newBuildNumber = [int]$Matches[1] + 1
    $content = [regex]::Replace($content, $pattern, "const int buildNumber = $newBuildNumber;")
}
else {
    if ($content.Length -gt 0 -and -not $content.EndsWith("`n")) {
        $content += "`r`n"
    }

    $content += "const int buildNumber = 1;"
}

Set-Content $buildFile $content
Write-Host "build_number.dart atualizado."
