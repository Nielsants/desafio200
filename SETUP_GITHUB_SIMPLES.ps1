# ===================================================================
# SETUP SIMPLES PARA GITHUB - Compatível com PowerShell 5.1
# ===================================================================

$repoPath = "c:\Users\Niel\desafio200"
$RepositoryName = "desafio200"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "SETUP GITHUB - VERSION SIMPLES" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Navega para repo
Set-Location $repoPath

# 2. Remove lock file
Write-Host ""
Write-Host "Etapa 1: Limpando..." -ForegroundColor Green
if (Test-Path .git\index.lock) {
    Remove-Item .git\index.lock -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}

# 3. Faz commit
Write-Host "Etapa 2: Fazendo commit..." -ForegroundColor Green
git add .
git commit -m "Initial commit with Flutter project, GitHub Actions workflow for APK and IPA builds"

# 4. Pede informações
Write-Host ""
Write-Host "Etapa 3: Autenticação" -ForegroundColor Green
$GitHubUsername = Read-Host "Seu GitHub username"

Write-Host ""
Write-Host "Gere token em: https://github.com/settings/tokens" -ForegroundColor Yellow
Write-Host "Clique: Generate new token (classic)" -ForegroundColor Yellow
Write-Host "Escopos: repo, workflow" -ForegroundColor Yellow
Write-Host ""
$GitHubToken = Read-Host "Cole seu token GitHub aqui"

if ([string]::IsNullOrEmpty($GitHubToken)) {
    Write-Host "Token vazio!" -ForegroundColor Red
    exit 1
}

# 5. Criar repositório via API
Write-Host ""
Write-Host "Etapa 4: Criando repositório no GitHub..." -ForegroundColor Green

$headers = @{"Authorization" = "token $GitHubToken"; "Accept" = "application/vnd.github.v3+json"}
$body = @{"name" = $RepositoryName; "description" = "Flutter app - APK and IPA"; "private" = $false; "auto_init" = $false} | ConvertTo-Json

$repoCreated = $false
$repoUrl = ""

$response = Invoke-WebRequest -Uri "https://api.github.com/user/repos" -Method POST -Headers $headers -Body $body -ErrorAction SilentlyContinue
if ($response.StatusCode -eq 201) {
    $repoCreated = $true
    $jsonContent = $response.Content | ConvertFrom-Json
    $repoUrl = $jsonContent.clone_url
    Write-Host "Repositório criado com sucesso!" -ForegroundColor Green
}
else {
    Write-Host "Repositório pode já existir. Continuando..." -ForegroundColor Yellow
    $repoUrl = "https://github.com/$GitHubUsername/$RepositoryName.git"
}

# 6. Configurar remote
Write-Host ""
Write-Host "Etapa 5: Configurando remote..." -ForegroundColor Green
git remote rm origin -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1

$remoteUrlWithCreds = "https://${GitHubUsername}:${GitHubToken}@github.com/${GitHubUsername}/${RepositoryName}.git"
git remote add origin $remoteUrlWithCreds

# 7. Push
Write-Host ""
Write-Host "Etapa 6: Fazendo push..." -ForegroundColor Green
git push -u origin main --force

# 8. Limpar credenciais
Write-Host ""
Write-Host "Etapa 7: Limpando credenciais..." -ForegroundColor Green
git remote rm origin
git remote add origin "https://github.com/$GitHubUsername/$RepositoryName.git"

# 9. Criar tag
Write-Host ""
Write-Host "Etapa 8: Criando tag para GitHub Actions..." -ForegroundColor Green
git tag -d v1.0.1+2 -ErrorAction SilentlyContinue
git tag v1.0.1+2 -m "Initial release"

$remoteUrlWithCreds = "https://${GitHubUsername}:${GitHubToken}@github.com/${GitHubUsername}/${RepositoryName}.git"
git push $remoteUrlWithCreds v1.0.1+2 --force

# 10. Sucesso
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "✓ SETUP CONCLUÍDO COM SUCESSO!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Próximos passos:" -ForegroundColor Yellow
Write-Host "  1. Acesse: https://github.com/$GitHubUsername/$RepositoryName" -ForegroundColor Gray
Write-Host "  2. Vá em 'Actions' para ver os builds" -ForegroundColor Gray
Write-Host "  3. Aguarde 10-15 minutos para APK/IPA ficarem prontos" -ForegroundColor Gray
Write-Host ""

Read-Host "Pressione Enter para sair"
