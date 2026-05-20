param(
    [string]$ProjectPath = $PSScriptRoot,
    [string]$BackupRoot = "$PSScriptRoot",
    [int]$RetentionDays = 30
)

$ErrorActionPreference = "Stop"

function Get-RarExecutable {
    $command = Get-Command "rar.exe" -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    $candidates = @(
        "$env:ProgramFiles\WinRAR\Rar.exe",
        "$env:ProgramFiles(x86)\WinRAR\Rar.exe"
    )

    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }

    throw "WinRAR (rar.exe) nao encontrado. Instale o WinRAR ou adicione rar.exe ao PATH."
}

if (-not (Test-Path $ProjectPath)) {
    throw "Pasta do projeto nao encontrada: $ProjectPath"
}

if (-not (Test-Path $BackupRoot)) {
    New-Item -Path $BackupRoot -ItemType Directory -Force | Out-Null
}

$lockPath = Join-Path $BackupRoot ".backup-running.lock"
if (Test-Path $lockPath) {
    $existingPid = Get-Content $lockPath -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($existingPid -and (Get-Process -Id $existingPid -ErrorAction SilentlyContinue)) {
        Write-Host "Backup ignorado: ja existe uma execucao em andamento (PID $existingPid)."
        exit 0
    }
}

$PID | Set-Content $lockPath

$rarExe = Get-RarExecutable
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$archiveName = "desafio200-$timestamp.rar"
$archivePath = Join-Path $BackupRoot $archiveName

Push-Location $ProjectPath
try {
    $rarArgs = @(
        "a",
        "-ep1",
        "-r",
        "-m5",
        "-ma5",
        "-idq",
        $archivePath,
        ".\\*",
        "-x.\\.git\\*",
        "-x.\\.dart_tool\\*",
        "-x.\\build\\*",
        "-x.\\.idea\\*",
        "-x.\\android\\.gradle\\*",
        "-x.\\android\\build\\*",
        "-x.\\ios\\Pods\\*",
        "-x.\\ios\\Flutter\\ephemeral\\*",
        "-x.\\macos\\Pods\\*"
    )

    & $rarExe @rarArgs | Out-Null

    if (-not (Test-Path $archivePath)) {
        throw "Falha ao gerar arquivo de backup: $archivePath"
    }
}
finally {
    Pop-Location
    if (Test-Path $lockPath) {
        Remove-Item $lockPath -Force -ErrorAction SilentlyContinue
    }
}

if ($RetentionDays -gt 0) {
    $limitDate = (Get-Date).AddDays(-$RetentionDays)
    Get-ChildItem -Path $BackupRoot -Filter "*.rar" -File |
        Where-Object { $_.LastWriteTime -lt $limitDate } |
        Remove-Item -Force -ErrorAction SilentlyContinue
}

$sizeMb = [math]::Round((Get-Item $archivePath).Length / 1MB, 2)
Write-Host "Backup criado com sucesso: $archivePath ($sizeMb MB)"
