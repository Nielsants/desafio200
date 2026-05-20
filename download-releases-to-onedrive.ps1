# Script para baixar APK e IPA do GitHub e copiar para OneDrive
# Uso: .\download-releases-to-onedrive.ps1

param(
    [string]$Owner = "seu-usuario-github",  # Altere para seu usuário
    [string]$Repo = "desafio200",           # Nome do repositório
    [string]$OneDrivePath = "C:\Users\Niel\OneDrive"
)

Write-Host "Baixando APK e IPA do GitHub..." -ForegroundColor Cyan

$apiUrl = "https://api.github.com/repos/$Owner/$Repo/releases/latest"

try {
    $response = Invoke-RestMethod -Uri $apiUrl -Headers @{"Accept" = "application/vnd.github.v3+json"}
    
    if (-not $response.assets) {
        Write-Host "Nenhuma release encontrada." -ForegroundColor Yellow
        exit 1
    }

    # Encontrar APK e IPA
    $apkAsset = $response.assets | Where-Object { $_.name -match "\.apk$" } | Select-Object -First 1
    $ipaAsset = $response.assets | Where-Object { $_.name -match "\.ipa$" } | Select-Object -First 1

    # Criar pasta de destino
    $targetPath = Join-Path $OneDrivePath "Builds"
    New-Item -ItemType Directory -Force -Path $targetPath | Out-Null

    # Baixar APK
    if ($apkAsset) {
        Write-Host "Baixando APK: $($apkAsset.name)" -ForegroundColor Green
        $apkUrl = $apkAsset.browser_download_url
        $apkDest = Join-Path $targetPath $apkAsset.name
        Invoke-WebRequest -Uri $apkUrl -OutFile $apkDest
        Write-Host "✓ APK salvo: $apkDest" -ForegroundColor Green
    }

    # Baixar IPA
    if ($ipaAsset) {
        Write-Host "Baixando IPA: $($ipaAsset.name)" -ForegroundColor Green
        $ipaUrl = $ipaAsset.browser_download_url
        $ipaDest = Join-Path $targetPath $ipaAsset.name
        Invoke-WebRequest -Uri $ipaUrl -OutFile $ipaDest
        Write-Host "✓ IPA salvo: $ipaDest" -ForegroundColor Green
    }

    if (-not $apkAsset -and -not $ipaAsset) {
        Write-Host "Nenhum APK ou IPA encontrado na release." -ForegroundColor Yellow
    }
    else {
        Write-Host "`n✅ Downloads concluídos em: $targetPath" -ForegroundColor Green
    }
}
catch {
    Write-Host "Erro ao conectar no GitHub: $_" -ForegroundColor Red
    exit 1
}
