import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart' as open_filex;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdateManifest {
  const AppUpdateManifest({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.sha256,
    required this.minSupportedBuild,
    required this.forceUpdate,
    required this.notes,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String sha256;
  final int minSupportedBuild;
  final bool forceUpdate;
  final String notes;

  factory AppUpdateManifest.fromJson(Map<String, dynamic> json) {
    return AppUpdateManifest(
      versionCode: (json['versionCode'] as num?)?.toInt() ?? 0,
      versionName: (json['versionName'] ?? '').toString(),
      apkUrl: (json['apkUrl'] ?? '').toString(),
      sha256: (json['sha256'] ?? '').toString().toLowerCase(),
      minSupportedBuild: (json['minSupportedBuild'] as num?)?.toInt() ?? 0,
      forceUpdate: json['forceUpdate'] == true,
      notes: (json['notes'] ?? '').toString(),
    );
  }

  bool get isValid =>
      versionCode > 0 &&
      apkUrl.isNotEmpty &&
      sha256.isNotEmpty &&
      versionName.isNotEmpty;
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentBuild,
    required this.currentVersion,
    required this.manifest,
  });

  final int currentBuild;
  final String currentVersion;
  final AppUpdateManifest manifest;
}

enum AppUpdateInstallResult {
  success,
  invalidConfig,
  noUpdate,
  incompatibleVersion,
  permissionDenied,
  downloadFailed,
  integrityCheckFailed,
  installLaunchFailed,
  unknownError,
}

enum AppUpdateCheckStatus {
  updateAvailable,
  upToDate,
  unsupportedPlatform,
  notConfigured,
  invalidConfig,
  noFilesFound,
  networkError,
  unknownError,
}

class AppUpdateCheckResult {
  const AppUpdateCheckResult._(this.status, {this.info, this.message});

  final AppUpdateCheckStatus status;
  final AppUpdateInfo? info;
  final String? message;

  bool get hasUpdate => info != null;

  factory AppUpdateCheckResult.updateAvailable(AppUpdateInfo info) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.updateAvailable,
      info: info,
    );
  }

  factory AppUpdateCheckResult.upToDate() {
    return const AppUpdateCheckResult._(AppUpdateCheckStatus.upToDate);
  }

  factory AppUpdateCheckResult.unsupportedPlatform([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.unsupportedPlatform,
      message: message,
    );
  }

  factory AppUpdateCheckResult.notConfigured([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.notConfigured,
      message: message,
    );
  }

  factory AppUpdateCheckResult.invalidConfig([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.invalidConfig,
      message: message,
    );
  }

  factory AppUpdateCheckResult.noFilesFound([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.noFilesFound,
      message: message,
    );
  }

  factory AppUpdateCheckResult.networkError([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.networkError,
      message: message,
    );
  }

  factory AppUpdateCheckResult.unknownError([String? message]) {
    return AppUpdateCheckResult._(
      AppUpdateCheckStatus.unknownError,
      message: message,
    );
  }
}

class AppUpdateService {
  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const MethodChannel _channel = MethodChannel(
    'desafio200/update_installer',
  );

  // Configure no --dart-define UPDATE_MANIFEST_URL="https://.../update.json"
  static const String updateManifestUrl = String.fromEnvironment(
    'UPDATE_MANIFEST_URL',
    defaultValue: '',
  );

  // Alternativa ao manifesto: pasta compartilhada no OneDrive com APK e hash.
  // Pode ser sobrescrito em tempo de build com:
  // --dart-define UPDATE_ONEDRIVE_FOLDER_URL="https://1drv.ms/..."
  static const String updateOneDriveFolderUrl = String.fromEnvironment(
    'UPDATE_ONEDRIVE_FOLDER_URL',
    defaultValue:
        'https://1drv.ms/f/c/e35c07ca37764b74/IgAvBGTfHakPQ6AaEYXHT0DKAauqeDM2CFdZiDLq4ijqJbY?e=3NcOUd',
  );

  // Nome padrao de hash para fallback na pasta.
  // Exemplo de arquivo: latest.sha256 contendo "<hash> <nome-do-arquivo.apk>".
  static const String oneDriveShaFileName = String.fromEnvironment(
    'UPDATE_ONEDRIVE_SHA_FILE',
    defaultValue: 'latest.sha256',
  );

  final http.Client _client;

  Map<String, String> get _oneDriveHeaders => const <String, String>{
    'Cache-Control': 'no-cache',
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'pt-BR,pt;q=0.9,en;q=0.8',
  };

  Future<AppUpdateCheckResult> checkForUpdate() async {
    if (kIsWeb || !Platform.isAndroid) {
      return AppUpdateCheckResult.unsupportedPlatform(
        'Atualização automática disponível apenas no Android.',
      );
    }

    try {
      final package = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(package.buildNumber) ?? 0;

      if (updateManifestUrl.isNotEmpty) {
        return _checkFromManifest(
          currentBuild: currentBuild,
          currentVersion: package.version,
        );
      }

      if (updateOneDriveFolderUrl.isNotEmpty) {
        return _checkFromOneDriveFolder(
          currentBuild: currentBuild,
          currentVersion: package.version,
        );
      }

      if (kDebugMode) {
        debugPrint(
          '[Update] Configure UPDATE_MANIFEST_URL ou UPDATE_ONEDRIVE_FOLDER_URL.',
        );
      }
      return AppUpdateCheckResult.notConfigured(
        'Atualização não configurada no servidor.',
      );
    } on SocketException {
      return AppUpdateCheckResult.networkError(
        'Não foi possível acessar o servidor de atualização.',
      );
    } on TimeoutException {
      return AppUpdateCheckResult.networkError(
        'O servidor de atualização demorou demais para responder.',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Update] Falha na verificacao: $e');
      }
      return AppUpdateCheckResult.unknownError(
        'Falha inesperada na verificação de atualização.',
      );
    }
  }

  Future<AppUpdateInstallResult> downloadAndInstall(AppUpdateInfo info) async {
    if (kIsWeb || !Platform.isAndroid) {
      return AppUpdateInstallResult.unknownError;
    }

    if (!info.manifest.isValid) {
      return AppUpdateInstallResult.invalidConfig;
    }

    if (info.manifest.versionCode <= info.currentBuild) {
      return AppUpdateInstallResult.noUpdate;
    }

    if (info.currentBuild < info.manifest.minSupportedBuild) {
      return AppUpdateInstallResult.incompatibleVersion;
    }

    try {
      final canInstall = await _canInstallUnknownApps();
      if (!canInstall) {
        await _openUnknownSourcesSettings();
        return AppUpdateInstallResult.permissionDenied;
      }

      final response = await _client
          .get(Uri.parse(info.manifest.apkUrl))
          .timeout(const Duration(minutes: 3));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return AppUpdateInstallResult.downloadFailed;
      }

      final bytes = response.bodyBytes;
      final hash = sha256.convert(bytes).toString().toLowerCase();
      if (hash != info.manifest.sha256) {
        return AppUpdateInstallResult.integrityCheckFailed;
      }

      final tmpDir = await getTemporaryDirectory();
      final updatesDir = Directory('${tmpDir.path}/updates');
      if (!updatesDir.existsSync()) {
        updatesDir.createSync(recursive: true);
      }

      final apkPath =
          '${updatesDir.path}/desafio200_v${info.manifest.versionCode}.apk';
      final apkFile = File(apkPath);
      await apkFile.writeAsBytes(bytes, flush: true);

      final openResult = await open_filex.OpenFilex.open(
        apkFile.path,
        type: 'application/vnd.android.package-archive',
      );

      if (openResult.type == open_filex.ResultType.done) {
        return AppUpdateInstallResult.success;
      }

      if (kDebugMode) {
        debugPrint('[Update] Falha ao abrir APK: ${openResult.message}');
      }
      return AppUpdateInstallResult.installLaunchFailed;
    } on SocketException {
      return AppUpdateInstallResult.downloadFailed;
    } on TimeoutException {
      return AppUpdateInstallResult.downloadFailed;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Update] Falha no download/instalacao: $e');
      }
      return AppUpdateInstallResult.unknownError;
    }
  }

  Future<bool> _canInstallUnknownApps() async {
    try {
      final allowed = await _channel.invokeMethod<bool>(
        'canRequestPackageInstalls',
      );
      return allowed ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _openUnknownSourcesSettings() async {
    try {
      await _channel.invokeMethod('openUnknownSourcesSettings');
    } catch (_) {
      // Falha silenciosa, o app tratara via mensagem para o usuario.
    }
  }

  Future<AppUpdateCheckResult> _checkFromManifest({
    required int currentBuild,
    required String currentVersion,
  }) async {
    try {
      final response = await _client
          .get(
            Uri.parse(updateManifestUrl),
            headers: {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return AppUpdateCheckResult.invalidConfig(
          'O manifesto de atualização retornou status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return AppUpdateCheckResult.invalidConfig(
          'O manifesto de atualização não possui o formato esperado.',
        );
      }

      final manifest = AppUpdateManifest.fromJson(decoded);
      if (!manifest.isValid) {
        return AppUpdateCheckResult.invalidConfig(
          'O manifesto de atualização está incompleto ou inválido.',
        );
      }

      if (manifest.versionCode <= currentBuild) {
        return AppUpdateCheckResult.upToDate();
      }

      return AppUpdateCheckResult.updateAvailable(
        AppUpdateInfo(
          currentBuild: currentBuild,
          currentVersion: currentVersion,
          manifest: manifest,
        ),
      );
    } on SocketException {
      return AppUpdateCheckResult.networkError(
        'Não foi possível baixar o manifesto de atualização.',
      );
    } on TimeoutException {
      return AppUpdateCheckResult.networkError(
        'Tempo esgotado ao baixar o manifesto de atualização.',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Update] Manifesto inválido: $e');
      }
      return AppUpdateCheckResult.unknownError(
        'Falha ao processar o manifesto de atualização.',
      );
    }
  }

  Future<AppUpdateCheckResult> _checkFromOneDriveFolder({
    required int currentBuild,
    required String currentVersion,
  }) async {
    final files = await _fetchOneDriveFolderItems(updateOneDriveFolderUrl);
    if (files.isEmpty) {
      return AppUpdateCheckResult.noFilesFound(
        'Nenhum arquivo válido foi encontrado na pasta de atualização.',
      );
    }

    final apkCandidates =
        files
            .where(
              (f) =>
                  f.name.toLowerCase().endsWith('.apk') &&
                  f.downloadUrl.isNotEmpty,
            )
            .map(
              (f) => _OneDriveApkCandidate(
                file: f,
                versionCode: _parseVersionCodeFromApkName(f.name),
              ),
            )
            .where((c) => c.versionCode != null)
            .toList()
          ..sort((a, b) => b.versionCode!.compareTo(a.versionCode!));

    if (apkCandidates.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '[Update] Nenhum APK com versao no nome. Use ex: app-v1.2.3+45.apk',
        );
      }
      return AppUpdateCheckResult.invalidConfig(
        'Nenhum APK com versão válida foi encontrado na pasta de atualização.',
      );
    }

    final latest = apkCandidates.first;
    final latestVersionCode = latest.versionCode!;

    if (latestVersionCode <= currentBuild) {
      return AppUpdateCheckResult.upToDate();
    }

    final sha256Value = await _resolveOneDriveSha256(
      files: files,
      apkFileName: latest.file.name,
    );

    if (sha256Value == null || sha256Value.isEmpty) {
      if (kDebugMode) {
        debugPrint('[Update] Hash SHA-256 nao encontrado na pasta OneDrive.');
      }
      return AppUpdateCheckResult.invalidConfig(
        'Hash SHA-256 não encontrado na pasta de atualização.',
      );
    }

    final versionName = _parseVersionNameFromApkName(latest.file.name);

    final manifest = AppUpdateManifest(
      versionCode: latestVersionCode,
      versionName: versionName,
      apkUrl: latest.file.downloadUrl,
      sha256: sha256Value,
      minSupportedBuild: 0,
      forceUpdate: false,
      notes: 'Atualizacao disponivel via pasta OneDrive.',
    );

    return AppUpdateCheckResult.updateAvailable(
      AppUpdateInfo(
        currentBuild: currentBuild,
        currentVersion: currentVersion,
        manifest: manifest,
      ),
    );
  }

  Future<List<_OneDriveFileItem>> _fetchOneDriveFolderItems(
    String sharedUrl,
  ) async {
    final encoded = base64Url
        .encode(utf8.encode(sharedUrl))
        .replaceAll('=', '');
    final uri = Uri.parse(
      'https://api.onedrive.com/v1.0/shares/u!$encoded/root/children',
    );

    final response = await _client
        .get(uri, headers: _oneDriveHeaders)
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return const <_OneDriveFileItem>[];
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return const <_OneDriveFileItem>[];
    }

    final list = decoded['value'];
    if (list is! List) {
      return const <_OneDriveFileItem>[];
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map(_OneDriveFileItem.fromJson)
        .toList();
  }

  Future<String?> _resolveOneDriveSha256({
    required List<_OneDriveFileItem> files,
    required String apkFileName,
  }) async {
    final targetLower = apkFileName.toLowerCase();
    final candidates = <String>[
      '$apkFileName.sha256',
      '${apkFileName.replaceAll(RegExp(r'\.apk$', caseSensitive: false), '')}.sha256',
      oneDriveShaFileName,
      'sha256.txt',
    ].map((e) => e.toLowerCase()).toSet();

    final shaFile = files.firstWhere(
      (f) =>
          candidates.contains(f.name.toLowerCase()) && f.downloadUrl.isNotEmpty,
      orElse: () => const _OneDriveFileItem(name: '', downloadUrl: ''),
    );

    if (shaFile.name.isEmpty) {
      return null;
    }

    final response = await _client
        .get(Uri.parse(shaFile.downloadUrl), headers: _oneDriveHeaders)
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final content = response.body;
    final lines = const LineSplitter().convert(content);

    for (final line in lines) {
      final match = RegExp(r'([A-Fa-f0-9]{64})').firstMatch(line);
      if (match == null) continue;

      final lineLower = line.toLowerCase();
      if (lineLower.contains(targetLower) || !lineLower.contains('.apk')) {
        return match.group(1)!.toLowerCase();
      }
    }

    return null;
  }

  int? _parseVersionCodeFromApkName(String fileName) {
    final name = fileName.toLowerCase();

    final byPlus = RegExp(r'\+(\d+)\.apk$').firstMatch(name);
    if (byPlus != null) {
      return int.tryParse(byPlus.group(1)!);
    }

    final byBuild = RegExp(r'(?:build|b)[-_]?(\d+)\.apk$').firstMatch(name);
    if (byBuild != null) {
      return int.tryParse(byBuild.group(1)!);
    }

    return null;
  }

  String _parseVersionNameFromApkName(String fileName) {
    final versionMatch = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(fileName);
    if (versionMatch != null) {
      return versionMatch.group(1)!;
    }
    return fileName.replaceAll('.apk', '');
  }
}

class _OneDriveFileItem {
  const _OneDriveFileItem({required this.name, required this.downloadUrl});

  final String name;
  final String downloadUrl;

  factory _OneDriveFileItem.fromJson(Map<String, dynamic> json) {
    return _OneDriveFileItem(
      name: (json['name'] ?? '').toString(),
      downloadUrl: (json['@content.downloadUrl'] ?? '').toString(),
    );
  }
}

class _OneDriveApkCandidate {
  const _OneDriveApkCandidate({required this.file, required this.versionCode});

  final _OneDriveFileItem file;
  final int? versionCode;
}
