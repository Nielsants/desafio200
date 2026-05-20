# GitHub Setup - Guia Rápido

## ⚠️ IMPORTANTE - Leia com atenção!

VS Code está bloqueando o Git, então você precisa executar um script PowerShell **fora do VS Code** para fazer commit e push para GitHub.

## 🚀 Como Fazer Setup do GitHub em 3 Passos

### Passo 1: Feche VS Code
- Feche o VS Code completamente (não minimize)
- Se VS Code abrir novamente sozinho, feche novamente

### Passo 2: Abra PowerShell como Administrador
- Clique com botão direito no ícone do PowerShell
- Selecione "Executar como Administrador"

### Passo 3: Execute o Script de Setup
```powershell
cd c:\Users\Niel\desafio200
.\SETUP_GITHUB_COMPLETO.ps1
```

## ❓ O Script Vai Pedir:

### 1. **GitHub Username**
   - Seu usuário no GitHub (ex: `seu-usuario`)
   - Sem espaços ou caracteres especiais

### 2. **GitHub Token**
   - Link: https://github.com/settings/tokens
   - Clique "Generate new token (classic)"
   - Marque escopos:
     - ✓ `repo` (acesso completo a repositórios)
     - ✓ `workflow` (para ativar GitHub Actions)
   - Clique "Generate token"
   - **COPIE O TOKEN** (aparece apenas uma vez)
   - Cole no script (não será exibido enquanto digita)

## ⏱️ O Que Esperar

O script vai:
1. ✓ Limpar lock files
2. ✓ Fazer commit local
3. ✓ Criar repositório no GitHub
4. ✓ Fazer push (enviar código)
5. ✓ Criar tag `v1.0.1+2`
6. ✓ Ativar GitHub Actions

## 🔄 GitHub Actions Agora

Após o push, GitHub Actions vai:
- Compilar APK no Windows (~10 minutos)
- Compilar IPA no macOS (se configurado, ~15 minutos)
- Criar Release automática com os arquivos
- Downloads disponíveis em: `https://github.com/SEU_USER/desafio200/releases`

## 📥 Baixar APK/IPA Automaticamente

Depois que os builds terminarem, use:
```powershell
.\download-releases-to-onedrive.ps1
```

Isso vai baixar APK e IPA direto para `C:\Users\Niel\OneDrive\Builds\`

## 🔧 Troubleshooting

### "Token inválido"
- Certifique-se de copiar todo o token
- Gere um novo token se expirou

### "Repositório não encontrado"
- Verifique o username do GitHub
- Confirme que tem acesso à internet

### "Erro ao fazer push"
- Feche VS Code novamente
- Execute o script de novo

## 📚 Arquivos de Automação

| Arquivo | Uso |
|---------|-----|
| `SETUP_GITHUB_COMPLETO.ps1` | Setup inicial (este) |
| `build-release.ps1` | Construir APK localmente |
| `update_build_number.ps1` | Incrementar versão |
| `download-releases-to-onedrive.ps1` | Baixar builds do GitHub |
| `.github/workflows/build-apk-ipa.yml` | Configuração dos builds (GitHub Actions) |

## ✅ Próximos Passos

1. Execute o script `SETUP_GITHUB_COMPLETO.ps1`
2. Aguarde confirmação de sucesso
3. Acesse seu repositório GitHub
4. Vá em "Actions" para acompanhar builds
5. Quando terminarem, use `download-releases-to-onedrive.ps1`

---

**Dúvidas?** Verifique os logs do script para detalhes do erro.
