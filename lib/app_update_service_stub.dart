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

class AppUpdateService {
  Future<AppUpdateCheckResult> checkForUpdate() async {
    return AppUpdateCheckResult.unsupportedPlatform(
      'Atualização automática disponível apenas no Android.',
    );
  }

  Future<AppUpdateInstallResult> downloadAndInstall(AppUpdateInfo info) async {
    return AppUpdateInstallResult.unknownError;
  }
}
