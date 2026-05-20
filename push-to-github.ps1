# Script para fazer commit e push para GitHub
# Instruções de uso:
# 1. Feche VS Code completamente
# 2. Abra PowerShell como Administrador
# 3. Execute: cd c:\Users\Niel\desafio200
# 4. Execute: .\push-to-github.ps1
# 5. Quando solicitado, insira seu token GitHub (gerar em https://github.com/settings/tokens)

param(
    [string]$GitHubUsername,
    [string]$GitHubToken
)

$repoPath = "c:\Users\Niel\desafio200"
Set-Location $repoPath

Write-Host "=== Setup de Push para GitHub ===" -ForegroundColor Cyan

# 1. Remove lock file se existir
if (Test-Path .git\index.lock) {
    Write-Host "Removendo lock file..." -ForegroundColor Yellow
    Remove-Item .git\index.lock -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
}

# 2. Verifica status
Write-Host "Status do repositório:" -ForegroundColor Cyan
git status

# 3. Se não forneceu username, pede ao usuário
if (-not $GitHubUsername) {
    Write-Host ""
    $GitHubUsername = Read-Host "Digite seu GitHub username (ex: seu-usuario)"
}

# 4. Se não forneceu token, pede ao usuário
if (-not $GitHubToken) {
    Write-Host ""
    Write-Host "Você precisa de um token GitHub:" -ForegroundColor Yellow
    Write-Host "1. Acesse: https://github.com/settings/tokens" -ForegroundColor Gray
    Write-Host "2. Clique em 'Generate new token (classic)'" -ForegroundColor Gray
    Write-Host "3. Selecione escopos: repo, workflow" -ForegroundColor Gray
    Write-Host "4. Copie o token gerado" -ForegroundColor Gray
    Write-Host ""
    $GitHubToken = Read-Host "Cole seu token GitHub aqui" -AsSecureString
    $GitHubToken = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto([System.Runtime.InteropServices.Marshal]::SecureStringToCoTaskMemUnicode($GitHubToken))
}

# 5. Faz commit se houver changes
$status = git status --porcelain
if ($status) {
    Write-Host ""
    Write-Host "Fazendo commit..." -ForegroundColor Cyan
    git add .
    git commit -m "Initial commit with Flutter project, GitHub Actions workflow for APK and IPA builds"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Erro ao fazer commit" -ForegroundColor Red
        exit 1
    }
}

# 6. Cria repositório no GitHub via API REST
$repoName = "desafio200"
Write-Host ""
Write-Host "Criando repositório no GitHub ($repoName)..." -ForegroundColor Cyan

$headers = @{
    "Authorization" = "token $GitHubToken"
    "Accept" = "application/vnd.github.v3+json"
}

$body = @{
    "name" = $repoName
    "description" = "Flutter app with GitHub Actions CI/CD for APK and IPA builds"
    "private" = $false
    "auto_init" = $false
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri "https://api.github.com/user/repos" `
        -Method POST `
        -Headers $headers `
        -Body $body `
        -ErrorAction Stop
    
    $repoUrl = $response.clone_url
    Write-Host "Repositório criado com sucesso!" -ForegroundColor Green
    Write-Host "URL: $repoUrl" -ForegroundColor Green
}
catch {
    if ($_.Exception.Response.StatusCode -eq 422) {
        # Repositório já existe
        Write-Host "Repositório já existe no GitHub" -ForegroundColor Yellow
        $repoUrl = "https://github.com/$GitHubUsername/$repoName.git"
    }
    else {
        Write-Host "Erro ao criar repositório: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

# 7. Configura remote
Write-Host ""
Write-Host "Configurando remote..." -ForegroundColor Cyan

# Verifica se remote já existe
$remoteExists = git remote | Select-String "origin"
if ($remoteExists) {
    git remote remove origin
}

# Cria URL com credentials
$remoteUrl = "https://${GitHubUsername}:${GitHubToken}@github.com/${GitHubUsername}/${repoName}.git"
git remote add origin $remoteUrl

# 8. Faz push
Write-Host ""
Write-Host "Fazendo push para GitHub..." -ForegroundColor Cyan
git push -u origin main
if ($LASTEXITCODE -ne 0) {
    Write-Host "Erro ao fazer push" -ForegroundColor Red
    exit 1
}

# 9. Remove o token da configuração git local (por segurança)
Write-Host ""
Write-Host "Limpando credenciais do git (mantendo token seguro)..." -ForegroundColor Yellow
git remote remove origin
$safeRemoteUrl = "https://github.com/${GitHubUsername}/${repoName}.git"
git remote add origin $safeRemoteUrl

# 10. Cria tag para triggerar GitHub Actions
Write-Host ""
Write-Host "Criando tag v1.0.1+2 para triggerar GitHub Actions..." -ForegroundColor Cyan
git tag v1.0.1+2 -m "Initial release"
git push origin v1.0.1+2

Write-Host ""
Write-Host "✓ Setup completo!" -ForegroundColor Green
Write-Host ""
Write-Host "Próximos passos:" -ForegroundColor Cyan
Write-Host "1. Acesse: https://github.com/$GitHubUsername/$repoName" -ForegroundColor Gray
Write-Host "2. Vá em Actions para ver os builds sendo executados" -ForegroundColor Gray
Write-Host "3. Os builds (APK e IPA) serão criados e adicionados às Releases" -ForegroundColor Gray
Write-Host ""
Write-Host "Download dos builds: https://github.com/$GitHubUsername/$repoName/releases" -ForegroundColor Gray
