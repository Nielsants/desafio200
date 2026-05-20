# ===================================================================
# SETUP COMPLETO - Commit + Push para GitHub em um script único
# ===================================================================
#
# INSTRUÇÕES:
# 1. FECHE VS CODE COMPLETAMENTE
# 2. Abra PowerShell como Administrador (clique direito > Executar como Administrador)
# 3. Execute este arquivo:
#    cd c:\Users\Niel\desafio200
#    .\SETUP_GITHUB_COMPLETO.ps1
#
# O script vai pedir:
# - Seu GitHub username
# - Seu token GitHub (gere em https://github.com/settings/tokens)
#
# ===================================================================

param(
    [string]$GitHubUsername,
    [string]$RepositoryName = "desafio200"
)

$repoPath = "C:\Users\Niel\desafio200"
$ErrorActionPreference = "Continue"

Set-Location $repoPath

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "SETUP GITHUB - SCRIPT SIMPLES" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

Write-Host ""
Write-Host "Etapa 1: Limpando lock files" -ForegroundColor Green
if (Test-Path ".git\index.lock") {
    Remove-Item ".git\index.lock" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}

Write-Host "Etapa 2: Verificando commit local" -ForegroundColor Green
$status = git status --porcelain
if ($status) {
    Write-Host "Arquivos para commitar:" 
    Write-Host $status
    git add .
    git commit -m "Initial commit with Flutter project, GitHub Actions workflow for APK and IPA builds"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Falha ao fazer commit local." -ForegroundColor Red
        Read-Host "Pressione Enter para sair"
        exit 1
    }
} else {
    Write-Host "Nenhuma mudanca para commitar." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Etapa 3: Autenticacao GitHub" -ForegroundColor Green
if ([string]::IsNullOrWhiteSpace($GitHubUsername)) {
    $GitHubUsername = Read-Host "Digite seu GitHub username"
}
Write-Host "Username: $GitHubUsername" -ForegroundColor Cyan

Write-Host ""
Write-Host "Gere um token em: https://github.com/settings/tokens" -ForegroundColor Yellow
Write-Host "Marque os escopos: repo e workflow" -ForegroundColor Yellow
$GitHubToken = Read-Host "Cole seu token GitHub"
if ([string]::IsNullOrWhiteSpace($GitHubToken)) {
    Write-Host "Token vazio." -ForegroundColor Red
    Read-Host "Pressione Enter para sair"
    exit 1
}

Write-Host ""
Write-Host "Etapa 4: Validando repositorio remoto" -ForegroundColor Green
Write-Host "Este script nao cria repositorio via API para evitar erro 404 com alguns tipos de token." -ForegroundColor Yellow
Write-Host "Se o repositorio ainda nao existir, crie no navegador: https://github.com/new" -ForegroundColor Yellow
Write-Host "Use o nome: $RepositoryName" -ForegroundColor Yellow

Write-Host ""
Write-Host "Etapa 5: Configurando remote" -ForegroundColor Green
git remote remove origin 2>$null
$remoteUrlWithCreds = "https://${GitHubUsername}:${GitHubToken}@github.com/${GitHubUsername}/${RepositoryName}.git"
git remote add origin $remoteUrlWithCreds
if ($LASTEXITCODE -ne 0) {
    Write-Host "Falha ao configurar remote." -ForegroundColor Red
    Read-Host "Pressione Enter para sair"
    exit 1
}

Write-Host ""
Write-Host "Etapa 6: Fazendo push para GitHub" -ForegroundColor Green
git push -u origin main --force
if ($LASTEXITCODE -ne 0) {
    Write-Host "Falha ao fazer push." -ForegroundColor Red
    Write-Host "Verifique se o repositorio existe: https://github.com/$GitHubUsername/$RepositoryName" -ForegroundColor Yellow
    Write-Host "Se nao existir, crie um repositorio vazio com esse nome e rode o script novamente." -ForegroundColor Yellow
    Read-Host "Pressione Enter para sair"
    exit 1
}

Write-Host ""
Write-Host "Etapa 7: Limpando credenciais locais" -ForegroundColor Green
git remote remove origin 2>$null
git remote add origin "https://github.com/${GitHubUsername}/${RepositoryName}.git"

Write-Host ""
Write-Host "Etapa 8: Criando tag para GitHub Actions" -ForegroundColor Green
$tagName = "v1.0.1+2"
git tag -d $tagName 2>$null
git tag $tagName -m "Initial release - Auto-build APK and IPA"
git push $remoteUrlWithCreds $tagName --force
if ($LASTEXITCODE -ne 0) {
    Write-Host "Falha ao enviar a tag." -ForegroundColor Red
    Read-Host "Pressione Enter para sair"
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "SETUP CONCLUIDO COM SUCESSO" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "1. Abra o repositorio no GitHub" -ForegroundColor Gray
Write-Host "2. Veja a aba Actions" -ForegroundColor Gray
Write-Host "3. Aguarde os builds de APK e IPA" -ForegroundColor Gray

Read-Host "Pressione Enter para sair"
