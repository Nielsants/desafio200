# desafio200

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Atualizacao de app (APK externo)

O app suporta atualizacao via APK externo com validacao de integridade (SHA-256).

### Fluxo recomendado (manifesto JSON)

1. Gere o APK Android release.
2. Calcule o SHA-256 do APK.
3. Publique o APK e um arquivo de manifesto JSON em URL publica.
4. Execute o app com `--dart-define UPDATE_MANIFEST_URL="https://.../update.json"`.

Exemplo de manifesto: `update_manifest.example.json`.

Campos esperados no manifesto:

- `versionCode`: build numerico do novo APK.
- `versionName`: versao amigavel.
- `apkUrl`: link direto para download do APK.
- `sha256`: hash SHA-256 do APK (64 caracteres hex).
- `minSupportedBuild`: build minimo compativel para atualizar.
- `forceUpdate`: `true` para atualizacao obrigatoria.
- `notes`: texto opcional exibido no dialogo.

### OneDrive

Quando possivel, prefira usar o manifesto em arquivo publico no OneDrive (link direto para arquivo JSON), pois e mais estavel do que listar automaticamente uma pasta compartilhada.

Mesmo assim, o app mantem fallback para leitura de pasta OneDrive, procurando:

- APK com build no nome (ex.: `desafio200-v1.0.2+3.apk` ou `desafio200-build3.apk`).
- Hash em `latest.sha256`, `<nome-do-apk>.sha256` ou `sha256.txt`.

### Verificacao manual no app

Na tela inicial (`Welcome`), ha o botao `Verificar atualizacao agora` para testar o fluxo sem reiniciar o app.
