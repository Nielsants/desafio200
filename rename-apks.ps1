# Script para renomear APKs com a versão do pubspec.yaml
# Uso: .\rename-apks.ps1

# Lê a versão do pubspec.yaml
$pubspeca = Get-Content "pubspec.yaml" | Select-String "^version:" 
if ($pubspeca) {
    $versionLine = $pubspeca.ToString()
    $version = $versionLine -replace "version:\s*", "" -replace "\s*$", ""
    Write-Host "Versão encontrada: $version" -ForegroundColor Green
}
else {
    Write-Host "Erro: Versão não encontrada em pubspec.yaml" -ForegroundColor Red
    exit 1
}

# Renomeia o APK de release
$releaseSource = "build\app\outputs\flutter-apk\app-release.apk"
$releaseNewName = "desafio200-release-v$($version -replace '\+', '_').apk"
if (Test-Path $releaseSource) {
    $releaseTarget = Join-Path (Split-Path $releaseSource) $releaseNewName
    if (Test-Path $releaseTarget) {
        Remove-Item -Path $releaseTarget -Force
    }
    Rename-Item -Path $releaseSource -NewName $releaseNewName -Force
    Write-Host "✓ APK Release renomeado: $releaseNewName" -ForegroundColor Green
}
else {
    Write-Host "Aviso: APK release não encontrado em $releaseSource" -ForegroundColor Yellow
}

# Renomeia o APK de debug
$debugSource = "build\app\outputs\flutter-apk\app-debug.apk"
$debugNewName = "desafio200-debug-v$($version -replace '\+', '_').apk"
if (Test-Path $debugSource) {
    $debugTarget = Join-Path (Split-Path $debugSource) $debugNewName
    if (Test-Path $debugTarget) {
        Remove-Item -Path $debugTarget -Force
    }
    Rename-Item -Path $debugSource -NewName $debugNewName -Force
    Write-Host "✓ APK Debug renomeado: $debugNewName" -ForegroundColor Green
}
else {
    Write-Host "Aviso: APK debug não encontrado em $debugSource" -ForegroundColor Yellow
}

Write-Host "`n✅ APKs renomeados com sucesso!" -ForegroundColor Green
