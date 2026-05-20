# Setup GitHub Actions para APK & IPA

## Pré-requisitos

1. **Repositório GitHub** com o projeto Flutter
2. Acesso ao projeto via terminal local

## Passos de Configuração

### 1. Inicializar Git (se não tiver repositório)

```bash
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/seu-usuario/desafio200.git
git push -u origin main
```

### 2. Criar uma Tag para Iniciar o Build

Quando quiser compilar APK + IPA, crie uma tag:

```bash
git tag v1.0.1+2
git push origin v1.0.1+2
```

Ou manualmente via GitHub: vá em **Releases > Create a new release** e crie uma tag.

### 3. Acompanhar o Build

1. Acesse seu repositório no GitHub
2. Vá em **Actions**
3. Clique no workflow "Build APK & IPA"
4. Acompanhe o progresso (Windows compila APK, macOS compila IPA)

### 4. Baixar os Arquivos

#### Opção A: Manualmente
1. Após o build terminar, vá em **Releases**
2. Encontre a release com a tag
3. Baixe `desafio200-release-*.apk` e `desafio200-release-*.ipa`

#### Opção B: Via Script PowerShell (automático)
1. Altere o script `download-releases-to-onedrive.ps1`:
   ```powershell
   $Owner = "seu-usuario-github"
   ```

2. Execute:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\download-releases-to-onedrive.ps1
   ```

3. Os arquivos serão baixados para `C:\Users\Niel\OneDrive\Builds`

### 5. Usar no Sideloadly

1. Pegue o arquivo `desafio200-release-*.ipa` do OneDrive
2. Abra **Sideloadly**
3. Selecione o `.ipa`
4. Conecte o iPhone
5. Clique em **Start**

## Automação Adicional

### Para compilar automaticamente em cada push:

Altere o workflow em `.github/workflows/build-apk-ipa.yml`:

```yaml
on:
  push:
    branches: [ main ]  # Compila todo push em main
  # ... resto do código
```

### Para atualizar versão automaticamente:

Adicione um passo antes do build que incrementa a versão no `pubspec.yaml`.

## Troubleshooting

- **Build falha no macOS**: Verifique se há erros de compilação no iOS
- **IPA não gerado**: Pode ser necessário assinatura de código (veja configuração de provisioning profiles)
- **Download script não funciona**: Verifique se o `$Owner` está correto

## Próximos Passos

1. Fazer push do código para GitHub
2. Criar uma tag inicial (v1.0.1+2)
3. Acompanhar primeiro build em **Actions**
4. Usar o script para baixar e copiar para OneDrive automaticamente
