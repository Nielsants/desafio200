# Script para compilar e renomear o APK de release automaticamente
# Uso: .\build-release.ps1

Write-Host "\nIniciando compilação do APK release..." -ForegroundColor Cyan

Write-Host "\nAtualizando número de build..." -ForegroundColor Cyan
.\update_build_number.ps1

$buildFile = "lib\build_number.dart"
$buildNumber = 1
if (Test-Path $buildFile) {
    $conteudoBuild = Get-Content $buildFile
    foreach ($linha in $conteudoBuild) {
        if ($linha -match 'const int buildNumber = ([0-9]+);') {
            $buildNumber = [int]$matches[1]
            break
        }
    }
}

# Execute flutter build apk --release com build number sincronizado
flutter build apk --release --build-number $buildNumber

if ($LASTEXITCODE -eq 0) {
    Write-Host "\nCompilação concluída com sucesso!" -ForegroundColor Green
    
    # Aguarde um pouco para garantir que o arquivo foi criado
    Start-Sleep -Seconds 2
    
    # Renomeia os APKs
    Write-Host "\nRenomeando APKs..." -ForegroundColor Cyan
    .\rename-apks.ps1
    
    # Lista o APK final
    Write-Host "`nAPK gerado:" -ForegroundColor Green
    Get-ChildItem -Path "build\app\outputs\flutter-apk\desafio200-release-*.apk" -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host ("   -> " + $_.Name) -ForegroundColor Green
    }

    $releaseApk = Get-ChildItem -Path "build\app\outputs\flutter-apk\desafio200-release-*.apk" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if ($releaseApk) {
        # Copia o APK final diretamente para a raiz do OneDrive do usuário
        $onedriveTarget = "C:\Users\Niel\OneDrive"
        Copy-Item -Path $releaseApk.FullName -Destination $onedriveTarget -Force
        Write-Host "`nAPK copiado para OneDrive: $onedriveTarget" -ForegroundColor Green
    }
    else {
        Write-Host "`nAviso: APK renomeado nao encontrado para copia ao OneDrive." -ForegroundColor Yellow
    }
}
else {
    Write-Host "`nErro na compilação!" -ForegroundColor Red
    exit 1
}
