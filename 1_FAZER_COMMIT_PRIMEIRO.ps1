# ===================================================================
# INSTRUÇÕES CRÍTICAS - Leia antes de executar!
# ===================================================================
# 
# 1. FECHE VS CODE COMPLETAMENTE (não minimize, feche mesmo)
# 2. Abra PowerShell como Administrador (clique direito > Executar como Administrador)
# 3. Cole o conteúdo abaixo na nova janela PowerShell e execute
# 
# ===================================================================
# CÓDIGO A EXECUTAR (copie e cole no PowerShell novo)
# ===================================================================

# Navega para o repositório
cd "c:\Users\Niel\desafio200"

# Remove lock file completamente
Remove-Item .git\index.lock -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3

# Faz commit
Write-Host "Fazendo commit..." -ForegroundColor Green
git add .
git commit -m "Initial commit with Flutter project, GitHub Actions workflow for APK and IPA builds"

# Mostra status
Write-Host ""
Write-Host "Status atual:" -ForegroundColor Cyan
git log --oneline -5

Write-Host ""
Write-Host "✓ Commit local concluído!" -ForegroundColor Green
Write-Host ""
Write-Host "Agora execute o comando abaixo:" -ForegroundColor Yellow
Write-Host ".\push-to-github.ps1" -ForegroundColor Magenta

# ===================================================================
