param(
    [string]$RunAt = "21:00",
    [string]$TaskName = "Desafio200 Daily RAR Backup",
    [string]$ScriptPath = (Join-Path $PSScriptRoot "backup-daily-rar.ps1")
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $ScriptPath)) {
    throw "Script de backup nao encontrado: $ScriptPath"
}

# Escapa aspas para o /TR do schtasks
$taskCommand = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""

schtasks /Create /F /SC DAILY /ST $RunAt /TN "$TaskName" /TR "$taskCommand" | Out-Null

Write-Host "Tarefa agendada com sucesso."
Write-Host "Nome: $TaskName"
Write-Host "Horario diario: $RunAt"
Write-Host "Script: $ScriptPath"
Write-Host ""
Write-Host "Para rodar agora e testar:"
Write-Host "schtasks /Run /TN `"$TaskName`""
