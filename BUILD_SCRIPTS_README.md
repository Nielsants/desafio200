# Scripts de Build e Versionamento do Desafio 200

## Descrição

Estes scripts automatizam a compilação do APK, a renomeação com a versão e o backup diário.

## Como usar

### Opção 1: Compilar e renomear

```powershell
.\build-release.ps1
```

O que faz:

- Compila o APK release com `flutter build apk --release`
- Aguarda a conclusão da compilação
- Extrai a versão de `pubspec.yaml`
- Renomeia o APK para `desafio200-release-vX.Y.Z_N.apk`
- Exibe o arquivo final gerado

### Opção 2: Apenas renomear APK existente

```powershell
.\rename-apks.ps1
```

O que faz:

- Extrai a versão de `pubspec.yaml`
- Renomeia `app-release.apk` → `desafio200-release-vX.Y.Z_N.apk`
- Renomeia `app-debug.apk` → `desafio200-debug-vX.Y.Z_N.apk` se existir

### Opção 3: Backup diário automático em .rar

```powershell
.\install_daily_backup_task.ps1
```

O que faz:

- Cria uma tarefa diária no Agendador do Windows
- Executa `backup-daily-rar.ps1` todos os dias, no padrão 21:00
- Gera arquivo em `c:\Users\Niel\desafio200\desafio200-YYYYMMDD-HHMMSS.rar`
- Remove backups antigos, no padrão de 30 dias

Testar imediatamente:

```powershell
schtasks /Run /TN "Desafio200 Daily RAR Backup"
```

Alterar horário, exemplo 20:30:

```powershell
.\install_daily_backup_task.ps1 -RunAt "20:30"
```

## 📁 Localização dos APKs gerados

```text
build/app/outputs/flutter-apk/
└── desafio200-release-v1.0.1_2.apk  APK final pronto para distribuição
```

## 🔄 Fluxo de trabalho recomendado

1. Fazer mudanças no código

   ```dart
   // Editar lib/main.dart e outras mudanças necessárias
   ```

2. Atualizar versão, se necessário

   ```yaml
   # pubspec.yaml
   version: 1.0.2+3  # Incrementar versão
   ```

3. Compilar e renomear

   ```powershell
   .\build-release.ps1
   ```

4. Distribuir

- Encontrar o APK em `build/app/outputs/flutter-apk/desafio200-release-vX.Y.Z_N.apk`
- Enviar para o usuário/dispositivo

## 📝 Versioning Scheme

A versão segue o formato `X.Y.Z+N`.

- `X.Y.Z` = Versão semântica (major.minor.patch)
- `N` = Código de build (incrementa com cada compilação)

Exemplos de nomes gerados:

- `desafio200-release-v1.0.1_2.apk` (versão 1.0.1, build 2)
- `desafio200-release-v1.0.2_3.apk` (versão 1.0.2, build 3)
- `desafio200-release-v2.0.0_5.apk` (versão 2.0.0, build 5)

O símbolo `+` é substituído por `_` para compatibilidade com nomes de arquivo Windows.

## 🔧 Troubleshooting

### Erro: "WinRAR (rar.exe) nao encontrado"

- Instale o WinRAR ou confirme se `rar.exe` está no PATH
- Caminhos aceitos automaticamente:
  - `C:\Program Files\WinRAR\Rar.exe`
  - `C:\Program Files (x86)\WinRAR\Rar.exe`

### Erro: "arquivo não encontrado"

- Certifique-se de estar no diretório raiz do projeto (`c:\Users\Niel\desafio200\`)
- Execute `flutter clean` e tente novamente

### O APK gerado está muito grande

- Normal. APKs de debug são maiores. Para release, recomenda-se usar `build-release.ps1`
- Tamanho típico: 50-60MB

### Versão não foi atualizada

- Edite `pubspec.yaml` e atualize a linha `version:`
- Execute novamente
