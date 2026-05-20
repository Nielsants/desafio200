import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'package:image/image.dart' as img;
import 'models.dart';
import 'app_update_service.dart';
import 'animated_achievements_row.dart';
import 'build_number.dart';
import 'google_sign_in_helper.dart';
import 'apple_sign_in_helper.dart';
import 'notification_deposit_gateway.dart';
import 'notification_settings_page.dart';
import 'retention_notifications.dart';

enum _CadastroMetodo { email, telefone }

const String kSemInstituicaoBancaria = 'Sem instituição bancária';

bool get _desafiosCompartilhadosHabilitadosNoDispositivoAtual =>
    !kIsWeb && defaultTargetPlatform != TargetPlatform.windows;

const List<String> kAvatarEmojis = <String>[
  '😀',
  '😎',
  '🚀',
  '🎯',
  '🔥',
  '💎',
  '🌟',
  '👑',
  '🧠',
  '🌈',
  '⚡',
  '🎉',
];

class BankOption {
  const BankOption({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.appUri,
    required this.fallbackUrl,
    required this.accentColor,
  });

  final String id;
  final String name;
  final String logoUrl;
  final String appUri;
  final String fallbackUrl;
  final Color accentColor;
}

const List<BankOption> kBankOptions = <BankOption>[
  BankOption(
    id: 'inter',
    name: 'Inter',
    logoUrl: 'https://logo.clearbit.com/bancointer.com.br',
    appUri: '',
    fallbackUrl: 'https://www.bancointer.com.br',
    accentColor: Color(0xFFF37321),
  ),
  BankOption(
    id: 'nubank',
    name: 'Nubank',
    logoUrl: 'https://logo.clearbit.com/nubank.com.br',
    appUri: '',
    fallbackUrl: 'https://nubank.com.br',
    accentColor: Color(0xFF8A05BE),
  ),
  BankOption(
    id: 'itau',
    name: 'Itaú',
    logoUrl: 'https://logo.clearbit.com/itau.com.br',
    appUri: '',
    fallbackUrl: 'https://www.itau.com.br',
    accentColor: Color(0xFFFF6200),
  ),
  BankOption(
    id: 'bradesco',
    name: 'Bradesco',
    logoUrl: 'https://logo.clearbit.com/bradesco.com.br',
    appUri: '',
    fallbackUrl: 'https://www.bradesco.com.br',
    accentColor: Color(0xFFCC092F),
  ),
  BankOption(
    id: 'santander',
    name: 'Santander',
    logoUrl: 'https://logo.clearbit.com/santander.com.br',
    appUri: '',
    fallbackUrl: 'https://www.santander.com.br',
    accentColor: Color(0xFFE0001B),
  ),
  BankOption(
    id: 'bb',
    name: 'Banco do Brasil',
    logoUrl: 'https://logo.clearbit.com/bb.com.br',
    appUri: '',
    fallbackUrl: 'https://www.bb.com.br',
    accentColor: Color(0xFF0033A0),
  ),
  BankOption(
    id: 'caixa',
    name: 'Caixa',
    logoUrl: 'https://logo.clearbit.com/caixa.gov.br',
    appUri: '',
    fallbackUrl: 'https://www.caixa.gov.br',
    accentColor: Color(0xFFF39200),
  ),
  BankOption(
    id: 'c6',
    name: 'C6 Bank',
    logoUrl: 'https://logo.clearbit.com/c6bank.com.br',
    appUri: '',
    fallbackUrl: 'https://www.c6bank.com.br',
    accentColor: Color(0xFF111111),
  ),
  BankOption(
    id: 'sicredi',
    name: 'Sicredi',
    logoUrl: 'https://logo.clearbit.com/sicredi.com.br',
    appUri: '',
    fallbackUrl: 'https://www.sicredi.com.br',
    accentColor: Color(0xFF009A44),
  ),
  BankOption(
    id: 'sicoob',
    name: 'Sicoob',
    logoUrl: 'https://logo.clearbit.com/sicoob.com.br',
    appUri: '',
    fallbackUrl: 'https://www.sicoob.com.br',
    accentColor: Color(0xFF006341),
  ),
];

BankOption? _obterBancoPorId(String id) {
  if (id.trim().isEmpty) return null;
  for (final banco in kBankOptions) {
    if (banco.id == id) {
      return banco;
    }
  }
  return null;
}

Map<String, dynamic> _camposBancoParaSalvar(BankOption? banco) {
  if (banco == null) {
    return <String, dynamic>{
      'bancoId': '',
      'bancoNome': '',
      'bancoLogoUrl': '',
      'bancoAppUri': '',
      'bancoFallbackUrl': '',
    };
  }

  return <String, dynamic>{
    'bancoId': banco.id,
    'bancoNome': banco.name,
    'bancoLogoUrl': banco.logoUrl,
    'bancoAppUri': banco.appUri,
    'bancoFallbackUrl': banco.fallbackUrl,
  };
}

Map<String, String> _camposBancoDoDocumento(Map<String, dynamic> data) {
  final banco = _obterBancoPorId((data['bancoId'] ?? '').toString().trim());
  return <String, String>{
    'bancoId': (data['bancoId'] ?? banco?.id ?? '').toString().trim(),
    'bancoNome': (data['bancoNome'] ?? banco?.name ?? kSemInstituicaoBancaria)
        .toString()
        .trim(),
    'bancoLogoUrl': (data['bancoLogoUrl'] ?? banco?.logoUrl ?? '')
        .toString()
        .trim(),
    'bancoAppUri': (data['bancoAppUri'] ?? banco?.appUri ?? '')
        .toString()
        .trim(),
    'bancoFallbackUrl': (data['bancoFallbackUrl'] ?? banco?.fallbackUrl ?? '')
        .toString()
        .trim(),
  };
}

String _contentTypeImagemPorBytes(Uint8List bytes) {
  if (bytes.length >= 4 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }

  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }

  if (bytes.length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    return 'image/jpeg';
  }

  return 'image/jpeg';
}

String _fotoPerfilDataUri(Uint8List bytes, String contentType) {
  return 'data:$contentType;base64,${base64Encode(bytes)}';
}

ImageProvider<Object>? _fotoPerfilImageProvider(String? fotoPerfilUrl) {
  final valor = (fotoPerfilUrl ?? '').trim();
  if (valor.isEmpty) return null;

  if (valor.startsWith('data:')) {
    final match = RegExp(r'^data:([^;]+);base64,(.+)$').firstMatch(valor);
    if (match != null) {
      try {
        final bytes = base64Decode(match.group(2)!);
        return MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }
  }

  return NetworkImage(valor);
}

Widget _secaoFormulario(
  BuildContext context, {
  required String titulo,
  String? subtitulo,
  required Widget child,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titulo,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitulo != null && subtitulo.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitulo,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
        ] else
          const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

InputDecoration _campoFormulario(
  BuildContext context, {
  required String label,
  String? hintText,
  required IconData icon,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  OutlineInputBorder buildBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
  }

  return InputDecoration(
    labelText: label,
    hintText: hintText,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: colorScheme.surfaceVariant.withOpacity(0.18),
    border: buildBorder(colorScheme.outlineVariant),
    enabledBorder: buildBorder(colorScheme.outlineVariant),
    focusedBorder: buildBorder(colorScheme.primary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  );
}

Future<String> _fotoPerfilPadraoPerfilTeste(_PerfilUsuarioTeste perfil) async {
  return '';
}

class MedalhaStyle {
  const MedalhaStyle({
    required this.principal,
    required this.secundario,
    required this.emoji,
  });

  final Color principal;
  final Color secundario;
  final String emoji;
}

MedalhaStyle _estiloMedalha(int nivelMedalha) {
  if (nivelMedalha >= 5) {
    return const MedalhaStyle(
      principal: Color(0xFFB8860B),
      secundario: Color(0xFFFFD54F),
      emoji: '🏆',
    );
  }
  if (nivelMedalha >= 4) {
    return const MedalhaStyle(
      principal: Color(0xFFB8860B),
      secundario: Color(0xFFFFD54F),
      emoji: '🥇',
    );
  }
  if (nivelMedalha >= 3) {
    return const MedalhaStyle(
      principal: Color(0xFF90A4AE),
      secundario: Color(0xFFE0E0E0),
      emoji: '🥈',
    );
  }
  if (nivelMedalha >= 2) {
    return const MedalhaStyle(
      principal: Color(0xFFB87333),
      secundario: Color(0xFFE0A96D),
      emoji: '🥉',
    );
  }

  return const MedalhaStyle(
    principal: Color(0xFF616161),
    secundario: Color(0xFFBDBDBD),
    emoji: '🎖️',
  );
}

Widget _buildAvatarMedalha({
  required String fotoPerfilUrl,
  required String avatarEmoji,
  required int nivelMedalha,
  required double radius,
  VoidCallback? onTapFotoPerfil,
  AlignmentGeometry badgeAlignment = Alignment.bottomRight,
  Offset badgeOffset = const Offset(-4, -4),
  double badgeSize = 18.0,
  double badgeFontSize = 10.0,
  double badgeBorderWidth = 1.5,
}) {
  final estilo = _estiloMedalha(nivelMedalha);
  final avatarImage = _fotoPerfilImageProvider(fotoPerfilUrl);

  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTapFotoPerfil,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [estilo.principal, estilo.secundario],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: estilo.principal.withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundImage: avatarImage,
            backgroundColor: const Color(0xFFF4F6FA),
            child: avatarImage == null
                ? Text(
                    avatarEmoji.isEmpty ? '🙂' : avatarEmoji,
                    style: TextStyle(fontSize: radius * 0.95),
                  )
                : null,
          ),
        ),
        Positioned.fill(
          child: Align(
            alignment: badgeAlignment,
            child: Transform.translate(
              offset: badgeOffset,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: estilo.principal,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: badgeBorderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  estilo.emoji,
                  style: TextStyle(fontSize: badgeFontSize),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

const String kDarkModePreferenceKey = 'dark_mode_preference';
const String kTempLoginTimestamp = 'temp_login_timestamp';
const String kTempLoginExpiresAt = 'temp_login_expires_at';
const String kTempLoginTrustedNow = 'temp_login_trusted_now';
const String kTempLoginTrustedDeviceNow = 'temp_login_trusted_device_now';
const String kTempLoginEmProgressoKey = 'temp_login_em_progresso';
const String kAnonSoftLogoutKey = 'anon_soft_logout';
const String kAnonDeviceSessionIdKey = 'anon_device_session_id';
const String kPerfilTesteAtivoKey = 'perfil_teste_ativo';
const Duration kTempLoginDuration = Duration(hours: 24);

const Color _kFinancePrimary = Color(0xFF1F7A63);
const Color _kFinanceSecondary = Color(0xFF2D6CDF);
const Color _kFinanceAccent = Color(0xFFC9A227);
const Color _kFinanceError = Color(0xFFE74C3C);
const Color _kFinanceDarkSurface = Color(0xFF121212);
const Color _kFinanceDarkCard = Color(0xFF1E1E1E);
const Color _kFinanceLightSurface = Color(0xFFF5F7FA);

Future<void> _mostrarOnboardingPrimeiroAcesso(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String mensagem,
  List<String> destaques = const [],
}) async {
  final prefs = await SharedPreferences.getInstance();
  final chaveNormalizada = 'onboarding_seen_${chave.trim()}';
  if (prefs.getBool(chaveNormalizada) == true) return;

  await prefs.setBool(chaveNormalizada, true);
  if (!context.mounted) return;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;

        return AlertDialog(
          title: Text(titulo),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mensagem),
                if (destaques.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ...destaques.map(
                    (destaque) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              destaque,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendi'),
            ),
          ],
        );
      },
    );
  });
}

final Set<String> _onboardingPrimeiroAcessoDisparados = <String>{};

void _dispararOnboardingPrimeiroAcesso(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String mensagem,
  List<String> destaques = const [],
}) {
  final chaveNormalizada = chave.trim();
  if (chaveNormalizada.isEmpty) return;
  if (!_onboardingPrimeiroAcessoDisparados.add(chaveNormalizada)) return;

  unawaited(
    _mostrarOnboardingPrimeiroAcesso(
      context,
      chave: chaveNormalizada,
      titulo: titulo,
      mensagem: mensagem,
      destaques: destaques,
    ),
  );
}

ThemeData _buildFinanceTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final seedColor = isDark ? const Color(0xFF2ECC71) : _kFinancePrimary;
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ).copyWith(
        primary: seedColor,
        secondary: _kFinanceSecondary,
        tertiary: _kFinanceAccent,
        error: _kFinanceError,
        surface: isDark ? _kFinanceDarkCard : Colors.white,
        onSurface: isDark ? Colors.white : const Color(0xFF121212),
      );

  final baseTheme = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: isDark
        ? _kFinanceDarkSurface
        : _kFinanceLightSurface,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? _kFinanceDarkSurface : _kFinanceLightSurface,
      foregroundColor: isDark ? Colors.white : const Color(0xFF121212),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: isDark ? _kFinanceDarkCard : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.55)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: isDark ? _kFinanceDarkCard : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? _kFinanceDarkCard : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colorScheme.outlineVariant.withOpacity(0.55),
      thickness: 1,
    ),
    iconTheme: IconThemeData(color: colorScheme.primary),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colorScheme.primary,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark
          ? const Color(0xFF1B2633)
          : const Color(0xFF0B1F3A),
      contentTextStyle: const TextStyle(color: Colors.white),
      actionTextColor: _kFinanceAccent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(color: colorScheme.primary.withOpacity(0.55)),
        foregroundColor: colorScheme.primary,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF161B22) : const Color(0xFFF7FAFC),
      labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      hintStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withOpacity(0.75),
      ),
      prefixIconColor: colorScheme.primary,
      suffixIconColor: colorScheme.primary,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: isDark
          ? const Color(0xFF1B2633)
          : const Color(0xFFEAF3F0),
      side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.7)),
      labelStyle: TextStyle(color: colorScheme.onSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );

  return baseTheme.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(baseTheme.textTheme).apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    ),
    primaryTextTheme: GoogleFonts.manropeTextTheme(baseTheme.primaryTextTheme)
        .apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        ),
  );
}

String _idSessaoPerfilTeste(String perfilId) {
  final idLimpo = perfilId.trim();
  return 'test_profile_$idLimpo';
}

String _senhaPerfilUsuarioTeste(String perfilId) {
  final idLimpo = perfilId.trim();
  return 'perfil_teste_${idLimpo.isEmpty ? 'default' : idLimpo}_200';
}

bool _falhaAutenticacaoRecuperavel(
  String code, {
  bool incluirEmailInvalido = false,
  bool aceitarErroDesconhecido = false,
}) {
  if (code == 'wrong-password' ||
      code == 'user-not-found' ||
      code == 'invalid-credential' ||
      code == 'invalid-login-credentials' ||
      (aceitarErroDesconhecido && code == 'unknown-error')) {
    return true;
  }

  return incluirEmailInvalido && code == 'invalid-email';
}

bool _falhaCriacaoPerfilTesteRecuperavel(String code) {
  return code == 'email-already-in-use' ||
      code == 'credential-already-in-use' ||
      code == 'unknown-error';
}

String _idBackupDocumento(String path) {
  return base64Url.encode(utf8.encode(path)).replaceAll('=', '');
}

String _substituirUidNoPath(String path, String uidAntigo, String uidNovo) {
  if (path.isEmpty || uidAntigo.isEmpty || uidAntigo == uidNovo) return path;
  final segmentos = path.split('/');
  return segmentos
      .map((segmento) => segmento == uidAntigo ? uidNovo : segmento)
      .join('/');
}

dynamic _substituirUidEmDados(dynamic valor, String uidAntigo, String uidNovo) {
  if (uidAntigo.isEmpty || uidAntigo == uidNovo) return valor;

  if (valor is Map) {
    final resultado = <String, dynamic>{};
    valor.forEach((chave, subvalor) {
      final chaveString = chave.toString();
      final chaveTexto = chaveString.toLowerCase();
      if (chaveTexto.endsWith('uid') && subvalor is String) {
        resultado[chaveString] = subvalor == uidAntigo ? uidNovo : subvalor;
      } else {
        resultado[chaveString] = _substituirUidEmDados(
          subvalor,
          uidAntigo,
          uidNovo,
        );
      }
    });
    return resultado;
  }

  if (valor is List) {
    return valor
        .map((item) => _substituirUidEmDados(item, uidAntigo, uidNovo))
        .toList();
  }

  if (valor is String && valor == uidAntigo) return uidNovo;

  return valor;
}

Future<bool> _perfilTesteEstaAtivo() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(kPerfilTesteAtivoKey) ?? false) return true;

  final sessionId = prefs.getString(kAnonDeviceSessionIdKey)?.trim() ?? '';
  if (sessionId.startsWith('test_profile_')) {
    await prefs.setBool(kPerfilTesteAtivoKey, true);
    return true;
  }

  return false;
}

Future<void> _definirPerfilTesteAtivo(bool ativo) async {
  final prefs = await SharedPreferences.getInstance();
  if (ativo) {
    await prefs.setBool(kPerfilTesteAtivoKey, true);
  } else {
    await prefs.remove(kPerfilTesteAtivoKey);
  }
}

int _nivelMedalhaParaDepositos(int depositosMarcados) {
  if (depositosMarcados >= 200) return 5;
  if (depositosMarcados >= 150) return 4;
  if (depositosMarcados >= 100) return 3;
  if (depositosMarcados >= 50) return 2;
  return 1;
}

Future<DateTime?> _obterIssuedAtConfiavel(User user) async {
  try {
    final tokenResult = await user.getIdTokenResult(true);
    final DateTime? issuedAtValue = tokenResult.issuedAtTime;
    if (issuedAtValue != null) {
      return issuedAtValue;
    }

    final DateTime? authTimeValue = tokenResult.authTime;
    if (authTimeValue != null) {
      return authTimeValue;
    }
  } catch (_) {}

  final metadata = user.metadata;
  return metadata.creationTime ?? metadata.lastSignInTime;
}

Future<void> _minimizarAppAndroid() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
}

Widget _logoBanco(String logoUrl, {double size = 32, double radius = 8}) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      width: size,
      height: size,
      child: logoUrl.isEmpty
          ? Container(
              color: Colors.grey.shade200,
              child: const Icon(Icons.account_balance, size: 18),
            )
          : Image.network(
              logoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.account_balance, size: 18),
              ),
            ),
    ),
  );
}

Widget _secaoBancoEdicao({
  required BuildContext context,
  required bool usarBanco,
  required BankOption bancoAtual,
  required ValueChanged<bool> onUsarBancoChanged,
  required ValueChanged<BankOption> onBancoChanged,
}) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: usarBanco,
            title: const Text('Usar instituição bancária'),
            subtitle: const Text(
              'Seleciona um banco para destacar o desafio e os depósitos.',
            ),
            onChanged: onUsarBancoChanged,
          ),
          if (usarBanco) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<BankOption>(
              value: bancoAtual,
              decoration: const InputDecoration(
                labelText: 'Banco',
                border: OutlineInputBorder(),
              ),
              items: kBankOptions
                  .map(
                    (banco) => DropdownMenuItem<BankOption>(
                      value: banco,
                      child: Text(banco.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                onBancoChanged(value);
              },
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bancoAtual.accentColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: bancoAtual.accentColor.withOpacity(0.24),
                ),
              ),
              child: Row(
                children: [
                  _logoBanco(bancoAtual.logoUrl, size: 40, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Instituição bancária selecionada',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          bancoAtual.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: bancoAtual.accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class CodigoCompartilhamentoTile extends StatelessWidget {
  const CodigoCompartilhamentoTile({super.key, required this.codigo});

  final String codigo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.link),
          title: const Text('Código de compartilhamento'),
          subtitle: SelectableText(
            codigo,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: IconButton(
            tooltip: 'Copiar código',
            icon: const Icon(Icons.copy),
            onPressed: codigo.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: codigo));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Código copiado.')),
                    );
                  },
          ),
        ),
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await RetentionNotifications.instance.initialize(
    firestore: FirebaseFirestore.instance,
    analytics: FirebaseAnalytics.instance,
  );
  runApp(const MyApp());
}

class SessionManager {
  SessionManager();

  static const Duration _inactivityTimeout = Duration(minutes: 5);

  Timer? _inactivityTimer;
  VoidCallback? _onTimeoutCallback;

  void start(VoidCallback onTimeout) {
    _onTimeoutCallback = onTimeout;
    _resetTimer();
  }

  void resetOnUserInteraction() {
    _resetTimer();
  }

  void _resetTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_inactivityTimeout, () {
      _onTimeoutCallback?.call();
    });
  }

  void stop() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
    _onTimeoutCallback = null;
  }
}

class CurrencyPtBrInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final value = int.parse(digits);
    final reais = value ~/ 100;
    final centavos = value % 100;
    final texto =
        'R\$ ${_formatarInteiroComPontos(reais)},${centavos.toString().padLeft(2, '0')}';

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }

  String _formatarInteiroComPontos(int valor) {
    final texto = valor.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < texto.length; i++) {
      final idx = texto.length - i;
      buffer.write(texto[i]);
      if (idx > 1 && idx % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.labelText,
    this.hintText,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscureText,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: IconButton(
          tooltip: _obscureText ? 'Mostrar senha' : 'Ocultar senha',
          icon: Icon(
            _obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscureText = !_obscureText),
        ),
      ),
    );
  }
}

Future<bool> isTempLoginValid({
  FirebaseAuth? auth,
  FirebaseFirestore? firestore,
  SharedPreferences? prefs,
  Future<DocumentSnapshot<Map<String, dynamic>>> Function(
    FirebaseFirestore firestore,
    String uid,
  )?
  loadSessionDocument,
}) async {
  final authInstance = auth ?? FirebaseAuth.instance;
  final firestoreInstance = firestore ?? FirebaseFirestore.instance;
  final prefsInstance = prefs ?? await SharedPreferences.getInstance();
  final user = authInstance.currentUser;
  if (user == null || !user.isAnonymous) return false;

  final expiresAt = prefsInstance.getInt(kTempLoginExpiresAt);
  if (expiresAt == null) return false;

  if (DateTime.now().millisecondsSinceEpoch >= expiresAt) return false;

  try {
    final snapshot = loadSessionDocument != null
        ? await loadSessionDocument(firestoreInstance, user.uid)
        : await firestoreInstance
              .collection('temp_login_sessions')
              .doc(user.uid)
              .get();
    if (!snapshot.exists) return false;

    final data = snapshot.data() ?? <String, dynamic>{};
    final expiresAtServidor = _dataHoraDoCampo(data['expiresAt']);
    if (expiresAtServidor == null) return false;

    return expiresAtServidor.isAfter(DateTime.now());
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied' || e.code == 'not-found') {
      return false;
    }
    return true;
  } catch (_) {
    return true;
  }
}

Future<Duration> obterTempoRestanteLoginTemporario({
  bool refreshFromServer = false,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || !user.isAnonymous) return Duration.zero;

  final prefs = await SharedPreferences.getInstance();
  final expiresAt = prefs.getInt(kTempLoginExpiresAt);
  if (expiresAt == null) return Duration.zero;

  var limiteExpiracaoMs = expiresAt;

  if (refreshFromServer) {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('temp_login_sessions')
          .doc(user.uid)
          .get();
      if (!snapshot.exists) return Duration.zero;

      final data = snapshot.data() ?? <String, dynamic>{};
      final expiresAtServidor = _dataHoraDoCampo(data['expiresAt']);
      if (expiresAtServidor == null) return Duration.zero;

      limiteExpiracaoMs = min(
        limiteExpiracaoMs,
        expiresAtServidor.millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  final restanteMs = limiteExpiracaoMs - DateTime.now().millisecondsSinceEpoch;
  return Duration(milliseconds: restanteMs > 0 ? restanteMs : 0);
}

Future<void> _garantirEstadoSegurancaLoginTemporario() async {
  final prefs = await SharedPreferences.getInstance();
  final timestamp = prefs.getInt(kTempLoginTimestamp);
  final expiresAt = prefs.getInt(kTempLoginExpiresAt);

  if (timestamp != null && expiresAt == null) {
    await prefs.setInt(
      kTempLoginExpiresAt,
      timestamp + kTempLoginDuration.inMilliseconds,
    );
  }
}

Future<void> _encerrarLoginTemporarioComLimpeza(User user) async {
  try {
    await _limparDadosUsuarioNoFirebase(
      user: user,
      firestore: FirebaseFirestore.instance,
    );
  } catch (_) {}

  try {
    await user.delete();
  } catch (_) {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}

Future<void> _limparSubcolecao(
  CollectionReference<Map<String, dynamic>> subcolecao,
) async {
  final snapshot = await subcolecao.get();
  if (snapshot.docs.isEmpty) return;

  final batch = FirebaseFirestore.instance.batch();
  for (final doc in snapshot.docs) {
    batch.delete(doc.reference);
  }
  await batch.commit();
}

Future<void> _notificarUsuarioDoApp({
  required String uid,
  required String titulo,
  required String mensagem,
  required String tipo,
  Map<String, dynamic>? payload,
}) async {
  await FirebaseFirestore.instance
      .collection('usuarios')
      .doc(uid)
      .collection('notificacoes')
      .add({
        'titulo': titulo,
        'mensagem': mensagem,
        'tipo': tipo,
        'payload': payload ?? <String, dynamic>{},
        'lida': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
}

DateTime? _dataHoraDoCampo(dynamic valor) {
  if (valor is Timestamp) return valor.toDate();
  if (valor is DateTime) return valor;
  if (valor is int) return DateTime.fromMillisecondsSinceEpoch(valor);
  if (valor is String) return DateTime.tryParse(valor);
  return null;
}

Future<String?> _obterIdSessaoDispositivoExistente() async {
  final prefs = await SharedPreferences.getInstance();
  final existente = prefs.getString(kAnonDeviceSessionIdKey)?.trim();
  if (existente == null || existente.isEmpty) return null;
  final perfilTesteAtivo = prefs.getBool(kPerfilTesteAtivoKey) ?? false;
  if (!perfilTesteAtivo && existente.startsWith('test_profile_')) {
    return null;
  }
  return existente;
}

Future<String> _obterOuCriarIdSessaoDispositivo() async {
  final existente = await _obterIdSessaoDispositivoExistente();
  if (existente != null) return existente;

  final prefs = await SharedPreferences.getInstance();
  final novoId =
      'dev_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
  await prefs.setString(kAnonDeviceSessionIdKey, novoId);
  return novoId;
}

Future<void> _salvarBackupDadosAnonimosDoDispositivo({
  required FirebaseAuth auth,
  required FirebaseFirestore firestore,
}) async {
  Future<void> logDiagnostico(
    String etapa,
    String deviceSessionId,
    String uid, [
    Object? extra,
  ]) async {
    if (kDebugMode) {
      debugPrint(
        '[perfil_teste][backup] etapa=$etapa session=$deviceSessionId uid=$uid extra=${extra ?? ''}',
      );
    }
  }

  final user = auth.currentUser;
  if (user == null || !user.isAnonymous) return;

  final deviceSessionId = await _obterOuCriarIdSessaoDispositivo();

  final sessionRef = firestore
      .collection('anon_device_sessions')
      .doc(deviceSessionId);
  await logDiagnostico('iniciando_backup', deviceSessionId, user.uid);

  final usuarioRef = firestore.collection('usuarios').doc(user.uid);
  final usuarioSnap = await usuarioRef.get();
  final desafiosSnap = await usuarioRef.collection('desafios').get();
  final notificacoesSnap = await usuarioRef.collection('notificacoes').get();
  final documentosPayloadRef = sessionRef.collection('documents');

  await sessionRef.set({
    'ultimoAnonUid': user.uid,
    'updatedAt': FieldValue.serverTimestamp(),
    'temUsuario': usuarioSnap.exists,
  }, SetOptions(merge: true));
  await logDiagnostico('backup_set_session', deviceSessionId, user.uid, {
    'temUsuario': usuarioSnap.exists,
  });

  if (usuarioSnap.exists) {
    await sessionRef
        .collection('payload')
        .doc('usuario')
        .set(usuarioSnap.data() ?? <String, dynamic>{});
    await logDiagnostico('backup_usuario_payload', deviceSessionId, user.uid);
  }

  final desafiosPayloadRef = sessionRef.collection('desafios');
  final antigos = await desafiosPayloadRef.get();
  if (antigos.docs.isNotEmpty) {
    final batchDelete = firestore.batch();
    for (final doc in antigos.docs) {
      batchDelete.delete(doc.reference);
    }
    await batchDelete.commit();
  }

  await _limparSubcolecao(documentosPayloadRef);

  if (desafiosSnap.docs.isNotEmpty) {
    final batchSet = firestore.batch();
    for (final doc in desafiosSnap.docs) {
      batchSet.set(desafiosPayloadRef.doc(doc.id), doc.data());
    }
    await batchSet.commit();
    await logDiagnostico('backup_desafios_payload', deviceSessionId, user.uid, {
      'qtd': desafiosSnap.docs.length,
    });
  }

  final caminhosSalvos = <String>{};

  Future<void> salvarDocumentoNoBackup(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) async {
    final data = snapshot.data();
    if (data == null) return;

    final path = snapshot.reference.path;
    if (!caminhosSalvos.add(path)) return;

    await documentosPayloadRef.doc(_idBackupDocumento(path)).set({
      'path': path,
      'data': data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await logDiagnostico('backup_documento', deviceSessionId, user.uid, {
      'path': path,
    });
  }

  for (final doc in notificacoesSnap.docs) {
    await salvarDocumentoNoBackup(doc);
  }

  for (final desafioDoc in desafiosSnap.docs) {
    final historicoDepositosSnap = await desafioDoc.reference
        .collection('historico_depositos')
        .get();
    for (final historicoDoc in historicoDepositosSnap.docs) {
      await salvarDocumentoNoBackup(historicoDoc);
    }
  }

  final desafiosCompartilhadosSnapshot =
      <QueryDocumentSnapshot<Map<String, dynamic>>>{};
  for (final campo in ['ownerUid', 'desafioOrigemUid']) {
    final snapshot = await firestore
        .collection('desafios_compartilhados')
        .where(campo, isEqualTo: user.uid)
        .get();

    desafiosCompartilhadosSnapshot.addAll(snapshot.docs);
  }

  for (final doc in desafiosCompartilhadosSnapshot) {
    await salvarDocumentoNoBackup(doc);

    final participantesSnap = await doc.reference
        .collection('participantes')
        .get();
    for (final participanteDoc in participantesSnap.docs) {
      await salvarDocumentoNoBackup(participanteDoc);
    }
  }

  final participacoesSnapshot = await firestore
      .collectionGroup('participantes')
      .where('uid', isEqualTo: user.uid)
      .get();

  for (final participanteDoc in participacoesSnapshot.docs) {
    await salvarDocumentoNoBackup(participanteDoc);
  }
  await logDiagnostico('backup_finalizado', deviceSessionId, user.uid);
}

Map<String, dynamic> mesclarDadosUsuarioBackupParaRestore({
  required Map<String, dynamic> dadosBackup,
  required Map<String, dynamic> dadosAtuais,
}) {
  final dadosMesclados = Map<String, dynamic>.from(dadosBackup);
  final depositosBackup = (dadosBackup['depositosMarcados'] as num?)?.toInt();
  final depositosAtuais = (dadosAtuais['depositosMarcados'] as num?)?.toInt();
  final fonteBackup = (dadosBackup['depositosMarcadosFonte'] ?? '')
      .toString()
      .trim();
  final fonteAtual = (dadosAtuais['depositosMarcadosFonte'] ?? '')
      .toString()
      .trim();
  final depositosRestaurados = max(depositosBackup ?? 0, depositosAtuais ?? 0);

  dadosMesclados['depositosMarcados'] = depositosRestaurados;
  if (depositosRestaurados > 0 ||
      fonteBackup == _kResumoDepositosFonteDireta ||
      fonteAtual == _kResumoDepositosFonteDireta) {
    dadosMesclados['depositosMarcadosFonte'] = _kResumoDepositosFonteDireta;
  }
  dadosMesclados['nivelMedalha'] = _nivelMedalhaParaDepositos(
    depositosRestaurados,
  );
  return dadosMesclados;
}

Future<void> _aguardarPersistenciaBackup(FirebaseFirestore firestore) async {
  try {
    await firestore.waitForPendingWrites().timeout(const Duration(seconds: 8));
  } catch (_) {}
}

Future<void> sincronizarBackupPerfilTesteAnonimo({
  required FirebaseAuth auth,
  required FirebaseFirestore firestore,
}) async {
  final user = auth.currentUser;
  if (user == null || !user.isAnonymous) return;
  if (!await _perfilTesteEstaAtivo()) return;

  try {
    await _salvarBackupDadosAnonimosDoDispositivo(
      auth: auth,
      firestore: firestore,
    );
    await _aguardarPersistenciaBackup(firestore);
  } catch (_) {}
}

Future<String?> _obterDeviceSessionIdDaSessaoTemporaria({
  required FirebaseFirestore firestore,
  required String uid,
}) async {
  try {
    final snapshot = await firestore
        .collection('temp_login_sessions')
        .doc(uid)
        .get();
    final data = snapshot.data();
    final deviceSessionId = (data?['deviceSessionId'] ?? '').toString().trim();
    if (deviceSessionId.isNotEmpty) return deviceSessionId;
  } catch (_) {}

  return _obterIdSessaoDispositivoExistente();
}

Future<void> _registrarSessaoLoginTemporario({
  required FirebaseFirestore firestore,
  required String uid,
  required String deviceSessionId,
  required DateTime expiresAt,
}) async {
  await firestore.collection('temp_login_sessions').doc(uid).set({
    'uid': uid,
    'deviceSessionId': deviceSessionId,
    'status': 'active',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'expiresAt': Timestamp.fromDate(expiresAt),
  }, SetOptions(merge: true));
}

Future<void> _removerNotificacoesUsuario(
  FirebaseFirestore firestore,
  String uid,
) async {
  final snapshot = await firestore
      .collection('usuarios')
      .doc(uid)
      .collection('notificacoes')
      .get();
  if (snapshot.docs.isEmpty) return;

  final batch = firestore.batch();
  for (final doc in snapshot.docs) {
    batch.delete(doc.reference);
  }
  await batch.commit();
}

Future<void> _removerDesafiosUsuario(
  FirebaseFirestore firestore,
  String uid,
) async {
  final desafiosSnapshot = await firestore
      .collection('usuarios')
      .doc(uid)
      .collection('desafios')
      .get();

  for (final desafioDoc in desafiosSnapshot.docs) {
    await _limparSubcolecao(
      desafioDoc.reference.collection('historico_depositos'),
    );
    await desafioDoc.reference.delete();
  }
}

Future<void> _removerParticipacoesUsuarioEmDesafiosCompartilhados(
  FirebaseFirestore firestore,
  String uid,
) async {
  final referencias = <String, DocumentReference<Map<String, dynamic>>>{};

  final participantesPorUid = await firestore
      .collectionGroup('participantes')
      .where('uid', isEqualTo: uid)
      .get();

  final participantesPorUidLegado = await firestore
      .collectionGroup('participantes')
      .where('participanteUid', isEqualTo: uid)
      .get();

  for (final participanteDoc in participantesPorUid.docs) {
    referencias[participanteDoc.reference.path] = participanteDoc.reference;
  }
  for (final participanteDoc in participantesPorUidLegado.docs) {
    referencias[participanteDoc.reference.path] = participanteDoc.reference;
  }

  for (final referencia in referencias.values) {
    try {
      await referencia.delete();
    } on FirebaseException catch (e) {
      final podeIgnorar =
          e.code == 'permission-denied' || e.code == 'not-found';
      if (!podeIgnorar) rethrow;
    }
  }
}

Future<void> _removerDesafiosCompartilhadosCriados(
  FirebaseFirestore firestore,
  String uid,
) async {
  final referencias = <String, DocumentReference<Map<String, dynamic>>>{};

  for (final campo in ['ownerUid', 'desafioOrigemUid']) {
    final snapshot = await firestore
        .collection('desafios_compartilhados')
        .where(campo, isEqualTo: uid)
        .get();

    for (final doc in snapshot.docs) {
      referencias[doc.id] = doc.reference;
    }
  }

  for (final referencia in referencias.values) {
    await _limparSubcolecao(referencia.collection('participantes'));
    await referencia.delete();
  }
}

Future<void> _removerSessaoAnonimaDoDispositivo({
  required FirebaseFirestore firestore,
  String? deviceSessionId,
}) async {
  final id = deviceSessionId ?? await _obterIdSessaoDispositivoExistente();
  if (id == null || id.isEmpty) return;

  final sessionRef = firestore.collection('anon_device_sessions').doc(id);
  await _limparSubcolecao(sessionRef.collection('payload'));
  await _limparSubcolecao(sessionRef.collection('desafios'));
  await _limparSubcolecao(sessionRef.collection('documents'));

  try {
    await sessionRef.delete();
  } catch (_) {}
}

Future<void> _limparDadosUsuarioNoFirebase({
  required User user,
  required FirebaseFirestore firestore,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final deviceSessionId = await _obterDeviceSessionIdDaSessaoTemporaria(
    firestore: firestore,
    uid: user.uid,
  );

  try {
    await _removerNotificacoesUsuario(firestore, user.uid);
  } catch (_) {}
  try {
    await _removerDesafiosUsuario(firestore, user.uid);
  } catch (_) {}
  try {
    await _removerParticipacoesUsuarioEmDesafiosCompartilhados(
      firestore,
      user.uid,
    );
  } catch (_) {}
  try {
    await _removerDesafiosCompartilhadosCriados(firestore, user.uid);
  } catch (_) {}

  try {
    await firestore.collection('temp_login_sessions').doc(user.uid).delete();
  } catch (_) {}

  await _removerSessaoAnonimaDoDispositivo(
    firestore: firestore,
    deviceSessionId: deviceSessionId,
  );

  try {
    await firestore.collection('usuarios').doc(user.uid).delete();
  } catch (_) {}

  try {
    await FirebaseStorage.instance
        .ref()
        .child('perfil_fotos')
        .child('${user.uid}.jpg')
        .delete();
  } catch (_) {}

  await prefs.remove(kTempLoginTimestamp);
  await prefs.remove(kTempLoginExpiresAt);
  await prefs.remove(kTempLoginTrustedNow);
  await prefs.remove(kTempLoginTrustedDeviceNow);
  await prefs.remove(kTempLoginEmProgressoKey);
  await prefs.remove(kAnonSoftLogoutKey);
  await prefs.remove(kAnonDeviceSessionIdKey);
}

Future<List<DesafioResumo>> _carregarDesafiosCompartilhadosVisiveisParaUsuario({
  required FirebaseFirestore firestore,
  required String uid,
  required String emailAtual,
  required String nomeAtual,
}) async {
  final uidLimpo = uid.trim();
  if (uidLimpo.isEmpty) return const [];
  if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) {
    return const [];
  }

  try {
    const getOptionsServidor = GetOptions(source: Source.server);
    final perfilUsuarioSnap = await firestore
        .collection('usuarios')
        .doc(uidLimpo)
        .get();
    final perfilUsuarioData = perfilUsuarioSnap.data() ?? <String, dynamic>{};
    final emailResolvido = _primeiroTextoNaoVazio([
      emailAtual,
      perfilUsuarioData['email'],
    ]);
    final nomeResolvido = _primeiroTextoNaoVazio([
      nomeAtual,
      perfilUsuarioData['nome'],
    ]);
    final emailNormalizado = emailResolvido.trim().toLowerCase();
    final nomeNormalizado = nomeResolvido.trim().toLowerCase();
    final codigosCompartilhados = <String, String>{};

    String? statusMaisPermissivo(Iterable<String> status) {
      var temPending = false;
      var temRejected = false;

      for (final valor in status) {
        final atual = valor.trim().toLowerCase();
        if (atual == 'accepted') return 'accepted';
        if (atual == 'pending') temPending = true;
        if (atual == 'rejected') temRejected = true;
      }

      if (temPending) return 'pending';
      if (temRejected) return 'rejected';
      return null;
    }

    void adicionarCodigoCompartilhado(
      String codigoCompartilhado,
      String statusParticipante,
    ) {
      final codigo = codigoCompartilhado.trim();
      if (codigo.isEmpty) return;

      final statusCandidato = statusParticipante.trim().toLowerCase();
      final statusAtual = codigosCompartilhados[codigo];
      final statusResolvido = statusMaisPermissivo([
        ?statusAtual,
        if (statusCandidato.isNotEmpty) statusCandidato,
      ]);

      codigosCompartilhados[codigo] =
          statusResolvido ??
          (statusCandidato.isNotEmpty ? statusCandidato : 'pending');
    }

    try {
      final desafiosLocaisSnap = await firestore
          .collection('usuarios')
          .doc(uidLimpo)
          .collection('desafios')
          .where('desafioCompartilhado', isEqualTo: true)
          .get();

      final dadosLocaisPorCodigo = <String, Map<String, dynamic>>{};

      for (final doc in desafiosLocaisSnap.docs) {
        final data = doc.data();
        final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
            .toString()
            .trim();
        if (codigoCompartilhado.isEmpty) continue;
        dadosLocaisPorCodigo.putIfAbsent(codigoCompartilhado, () => data);

        final origemId = _primeiroTextoNaoVazio([
          data['desafioOrigemId'],
          data['codigoIdentificacao'],
          doc.id,
        ]).trim();
        if (origemId == _HomePageState.desafioPadraoId) {
          continue;
        }

        final ownerUid = _primeiroTextoNaoVazio([
          data['desafioOrigemUid'],
          data['ownerUid'],
        ]);
        final statusLocal = _primeiroTextoNaoVazio([
          data['statusParticipante'],
          data['status'],
        ]).toString();

        adicionarCodigoCompartilhado(
          codigoCompartilhado,
          ownerUid == uidLimpo ? 'accepted' : statusLocal,
        );
      }
    } catch (_) {}

    for (final campo in ['ownerUid', 'desafioOrigemUid']) {
      try {
        final snapshot = await firestore
            .collection('desafios_compartilhados')
            .where(campo, isEqualTo: uidLimpo)
            .get(getOptionsServidor);

        for (final doc in snapshot.docs) {
          final origemId = _primeiroTextoNaoVazio([
            doc.data()['desafioOrigemId'],
            doc.data()['codigoIdentificacao'],
            doc.id,
          ]).trim();
          if (origemId == _HomePageState.desafioPadraoId) {
            continue;
          }
          adicionarCodigoCompartilhado(doc.id, 'accepted');
        }
      } catch (_) {
        continue;
      }
    }

    await _adicionarCodigosCompartilhadosDasNotificacoes(
      firestore: firestore,
      uid: uidLimpo,
      adicionarCodigoCompartilhado: adicionarCodigoCompartilhado,
    );

    Future<QuerySnapshot<Map<String, dynamic>>?> consultarParticipantes(
      Future<QuerySnapshot<Map<String, dynamic>>> future,
    ) async {
      try {
        return await future;
      } catch (_) {
        return null;
      }
    }

    final consultasParticipantes =
        <Future<QuerySnapshot<Map<String, dynamic>>?>>[
          consultarParticipantes(
            firestore
                .collectionGroup('participantes')
                .where('uid', isEqualTo: uidLimpo)
                .get(getOptionsServidor),
          ),
          consultarParticipantes(
            firestore
                .collectionGroup('participantes')
                .where('participanteUid', isEqualTo: uidLimpo)
                .get(getOptionsServidor),
          ),
        ];

    if (emailNormalizado.isNotEmpty) {
      consultasParticipantes.add(
        consultarParticipantes(
          firestore
              .collectionGroup('participantes')
              .where('email', isEqualTo: emailAtual.trim())
              .get(getOptionsServidor),
        ),
      );

      if (emailNormalizado != emailAtual.trim()) {
        consultasParticipantes.add(
          consultarParticipantes(
            firestore
                .collectionGroup('participantes')
                .where('email', isEqualTo: emailNormalizado)
                .get(getOptionsServidor),
          ),
        );
      }
    }

    if (nomeNormalizado.isNotEmpty) {
      consultasParticipantes.add(
        consultarParticipantes(
          firestore
              .collectionGroup('participantes')
              .where('nome', isEqualTo: nomeAtual.trim())
              .get(getOptionsServidor),
        ),
      );

      if (nomeNormalizado != nomeAtual.trim()) {
        consultasParticipantes.add(
          consultarParticipantes(
            firestore
                .collectionGroup('participantes')
                .where('nome', isEqualTo: nomeNormalizado)
                .get(getOptionsServidor),
          ),
        );
      }
    }

    final participantesSnapshots = await Future.wait(consultasParticipantes);
    for (final snapshot in participantesSnapshots) {
      if (snapshot == null) continue;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final participanteUid = _primeiroTextoNaoVazio([
          data['uid'],
          data['participanteUid'],
          doc.id,
        ]).trim();
        final emailDoc = (data['email'] ?? '').toString().trim().toLowerCase();
        final nomeDoc = (data['nome'] ?? '').toString().trim().toLowerCase();
        final correspondeAoUsuario =
            participanteUid == uidLimpo ||
            (emailNormalizado.isNotEmpty && emailDoc == emailNormalizado) ||
            (nomeNormalizado.isNotEmpty && nomeDoc == nomeNormalizado);
        if (!correspondeAoUsuario) continue;

        final partes = doc.reference.path.split('/');
        if (partes.length < 4) continue;

        final codigoCompartilhado = partes[1].trim();
        if (codigoCompartilhado.isEmpty) continue;

        final statusParticipante = (data['status'] ?? '').toString().trim();
        final statusCandidato = statusParticipante.isNotEmpty
            ? statusParticipante
            : 'pending';
        final statusAtual = codigosCompartilhados[codigoCompartilhado];
        final statusResolvido = statusMaisPermissivo([
          ?statusAtual,
          statusCandidato,
        ]);

        adicionarCodigoCompartilhado(
          codigoCompartilhado,
          statusResolvido ?? statusCandidato,
        );
      }
    }

    if (codigosCompartilhados.isEmpty) return const [];

    final dadosLocaisPorCodigo = <String, Map<String, dynamic>>{};
    final idsLocaisPorCodigo = <String, String>{};
    try {
      final desafiosLocaisSnap = await firestore
          .collection('usuarios')
          .doc(uidLimpo)
          .collection('desafios')
          .where('desafioCompartilhado', isEqualTo: true)
          .get(getOptionsServidor);

      int totalMarcado(Map<String, dynamic> dados) {
        final lista = List.of(
          dados['listaDepositos'] ?? dados['depositos'] ?? const <dynamic>[],
        );
        if (lista.isNotEmpty) {
          return lista.where((valor) => valor == true).length;
        }
        return (dados['total'] as num?)?.toInt() ?? 0;
      }

      for (final doc in desafiosLocaisSnap.docs) {
        final data = doc.data();
        final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
            .toString()
            .trim();
        if (codigoCompartilhado.isEmpty) continue;

        final dadosExistentes = dadosLocaisPorCodigo[codigoCompartilhado];
        if (dadosExistentes == null) {
          dadosLocaisPorCodigo[codigoCompartilhado] = data;
          idsLocaisPorCodigo[codigoCompartilhado] = doc.id;
          continue;
        }

        final totalAtual = totalMarcado(data);
        final totalExistente = totalMarcado(dadosExistentes);
        final deveSubstituir = totalAtual > totalExistente;

        if (deveSubstituir) {
          dadosLocaisPorCodigo[codigoCompartilhado] = data;
          idsLocaisPorCodigo[codigoCompartilhado] = doc.id;
        }
      }
    } catch (_) {}

    final desafiosVisiveis = <DesafioResumo>[];
    for (final entrada in codigosCompartilhados.entries) {
      final codigoCompartilhado = entrada.key;
      final statusParticipante = entrada.value.trim().toLowerCase();
      final compartilhadoRef = firestore
          .collection('desafios_compartilhados')
          .doc(codigoCompartilhado);
      late final DocumentSnapshot<Map<String, dynamic>> compartilhadoSnap;
      try {
        compartilhadoSnap = await compartilhadoRef.get(getOptionsServidor);
      } catch (_) {
        continue;
      }

      if (!compartilhadoSnap.exists) continue;

      final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
      final dadosLocais = dadosLocaisPorCodigo[codigoCompartilhado];
      final listaBruta = List.of(
        compartilhadoData['listaDepositos'] ??
            compartilhadoData['depositos'] ??
            const <dynamic>[],
      );
      final mergeResult = mergeSharedChallengeDeposits(
        quantidadeLocal:
            (dadosLocais?['quantidadeDepositos'] as num?)?.toInt() ??
            List.of(
              dadosLocais?['listaDepositos'] ??
                  dadosLocais?['depositos'] ??
                  const <dynamic>[],
            ).length,
        listaLocal: List<bool>.from(
          List.of(
            dadosLocais?['listaDepositos'] ??
                dadosLocais?['depositos'] ??
                const <dynamic>[],
          ).map((valor) => valor == true),
        ),
        quantidadeRemota: (compartilhadoData['quantidadeDepositos'] as num?)
            ?.toInt(),
        listaRemotaRaw: listaBruta,
      );
      final total = mergeResult.total;
      final quantidadeDepositos = mergeResult.quantidadeDepositos;
      final bancoFields = _camposBancoDoDocumento(compartilhadoData);
      final ownerUid = _primeiroTextoNaoVazio([
        compartilhadoData['desafioOrigemUid'],
        compartilhadoData['ownerUid'],
      ]);

      final participantesUnicos = <String>{};
      if (ownerUid.trim().isNotEmpty) {
        participantesUnicos.add(ownerUid.trim());
      }

      void contabilizarParticipantes(
        QuerySnapshot<Map<String, dynamic>> participantesSnap,
      ) {
        for (final doc in participantesSnap.docs) {
          final data = doc.data();
          final status = (data['status'] ?? '').toString().trim().toLowerCase();
          if (status.isNotEmpty && status != 'accepted') continue;

          final participanteId = _primeiroTextoNaoVazio([
            data['uid'],
            data['participanteUid'],
            doc.id,
          ]).trim();
          if (participanteId.isEmpty) continue;
          participantesUnicos.add(participanteId);
        }
      }

      try {
        final participantesSnap = await compartilhadoRef
            .collection('participantes')
            .get(getOptionsServidor);
        contabilizarParticipantes(participantesSnap);
      } catch (_) {
        try {
          final participantesSnap = await compartilhadoRef
              .collection('participantes')
              .get();
          contabilizarParticipantes(participantesSnap);
        } catch (_) {}
      }
      final quantidadeParticipantes = participantesUnicos.length;

      final idLocalDoDesafio = (idsLocaisPorCodigo[codigoCompartilhado] ?? '')
          .trim();

      desafiosVisiveis.add(
        DesafioResumo(
          id: idLocalDoDesafio.isNotEmpty
              ? idLocalDoDesafio
              : codigoCompartilhado,
          nome: (compartilhadoData['nome'] ?? 'Desafio compartilhado')
              .toString(),
          quantidadeDepositos: quantidadeDepositos,
          total: total,
          isPadrao: false,
          desafioCompartilhado: true,
          ownerUid: ownerUid,
          desafioOrigemUid: ownerUid,
          codigoCompartilhado: codigoCompartilhado,
          codigoIdentificacao: _primeiroTextoNaoVazio([
            compartilhadoData['codigoIdentificacao'],
            compartilhadoData['desafioOrigemId'],
            codigoCompartilhado,
            codigoCompartilhado,
          ]),
          bancoId: bancoFields['bancoId'].toString(),
          bancoNome: bancoFields['bancoNome'].toString(),
          bancoLogoUrl: bancoFields['bancoLogoUrl'].toString(),
          bancoAppUri: bancoFields['bancoAppUri'].toString(),
          quantidadeParticipantes: quantidadeParticipantes,
          statusParticipante: statusParticipante.isNotEmpty
              ? statusParticipante
              : 'pending',
        ),
      );
    }

    return desafiosVisiveis;
  } catch (erro) {
    if (kDebugMode) {
      debugPrint('Falha ao carregar desafios compartilhados visíveis: $erro');
    }
    return const [];
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _darkMode = false;
  bool _isOffline = false;
  late final AppUpdateService _appUpdateService;
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<dynamic>? _connectivitySubscription;
  StreamSubscription<User?>? _authSubscription;
  bool _cleanupAnonSessionScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appUpdateService = AppUpdateService();
    _carregarPreferencias();
    _iniciarMonitoramentoConectividade();
    _iniciarMonitoramentoAutenticacao();
    _verificarAtualizacaoNaInicializacao();
    RetentionNotifications.instance.setLaunchHandler(
      _abrirFluxoDepositoDaNotificacao,
    );
    unawaited(
      RetentionNotifications.instance.configureUserSession(
        FirebaseAuth.instance.currentUser,
      ),
    );
  }

  Future<void> _verificarAtualizacaoManual() async {
    final result = await _appUpdateService.checkForUpdate();
    if (!mounted) return;
    if (result.hasUpdate) {
      await _mostrarDialogoAtualizacao(result.info!);
      return;
    }

    final mensagem = switch (result.status) {
      AppUpdateCheckStatus.upToDate => 'Seu app já está atualizado.',
      AppUpdateCheckStatus.unsupportedPlatform =>
        result.message ??
            'Atualização automática indisponível nesta plataforma.',
      AppUpdateCheckStatus.notConfigured =>
        result.message ?? 'Atualização não configurada no servidor.',
      AppUpdateCheckStatus.invalidConfig =>
        result.message ?? 'Configuração de atualização inválida.',
      AppUpdateCheckStatus.noFilesFound =>
        result.message ?? 'Nenhum arquivo de atualização foi encontrado.',
      AppUpdateCheckStatus.networkError =>
        result.message ?? 'Não foi possível verificar atualizações agora.',
      AppUpdateCheckStatus.unknownError =>
        result.message ?? 'Não foi possível verificar atualizações agora.',
      AppUpdateCheckStatus.updateAvailable => 'Nova atualização disponível.',
    };

    if (result.status != AppUpdateCheckStatus.updateAvailable) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagem)));
    }
  }

  Future<void> _verificarAtualizacaoNaInicializacao() async {
    final result = await _appUpdateService.checkForUpdate();
    if (!mounted || !result.hasUpdate) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mostrarDialogoAtualizacao(result.info!);
    });
  }

  void _iniciarMonitoramentoAutenticacao() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      unawaited(_tratarSessaoAnonima(user));
      unawaited(RetentionNotifications.instance.configureUserSession(user));
    });
  }

  Future<void> _tratarSessaoAnonima(User? user) async {
    if (await _perfilTesteEstaAtivo()) {
      _cleanupAnonSessionScheduled = false;
      return;
    }

    if (user == null || !user.isAnonymous) {
      _cleanupAnonSessionScheduled = false;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final loginEmProgresso = prefs.getBool(kTempLoginEmProgressoKey) ?? false;
    if (loginEmProgresso) {
      _cleanupAnonSessionScheduled = false;
      return;
    }

    final sessaoValida = await isTempLoginValid();
    if (!mounted) return;

    if (sessaoValida) {
      _cleanupAnonSessionScheduled = false;
      return;
    }

    if (_cleanupAnonSessionScheduled) return;
    _cleanupAnonSessionScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final loginEmProgresso =
            prefs.getBool(kTempLoginEmProgressoKey) ?? false;
        if (loginEmProgresso) {
          return;
        }

        final sessaoValida = await isTempLoginValid();
        if (sessaoValida) {
          return;
        }

        await _encerrarLoginTemporarioComLimpeza(user);
      } catch (_) {
      } finally {
        _cleanupAnonSessionScheduled = false;
      }
    });
  }

  Future<void> _mostrarDialogoAtualizacao(AppUpdateInfo info) async {
    final manifest = info.manifest;
    final escolha = await showDialog<String>(
      context: context,
      barrierDismissible: !manifest.forceUpdate,
      builder: (_) => AlertDialog(
        title: const Text('Atualizacao disponivel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nova versao: ${manifest.versionName} (${manifest.versionCode})',
            ),
            const SizedBox(height: 6),
            Text(
              'Sua versao atual: ${info.currentVersion} (${info.currentBuild})',
            ),
            if (manifest.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(manifest.notes),
            ],
          ],
        ),
        actions: [
          if (!manifest.forceUpdate)
            TextButton(
              onPressed: () => Navigator.pop(context, 'later'),
              child: const Text('Atualizar depois'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'now'),
            child: const Text('Atualizar agora'),
          ),
        ],
      ),
    );

    if (escolha != 'now' || !mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Baixando atualizacao...')));

    final result = await _appUpdateService.downloadAndInstall(info);
    if (!mounted) return;

    String mensagem;
    switch (result) {
      case AppUpdateInstallResult.success:
        mensagem = 'Download concluido. Confirme a instalacao do APK.';
        break;
      case AppUpdateInstallResult.permissionDenied:
        mensagem =
            'Permita a instalacao de fontes desconhecidas para concluir a atualizacao.';
        break;
      case AppUpdateInstallResult.downloadFailed:
        mensagem =
            'Falha no download. Verifique sua internet e tente novamente.';
        break;
      case AppUpdateInstallResult.integrityCheckFailed:
        mensagem =
            'Falha de seguranca: o arquivo baixado nao passou na validacao.';
        break;
      case AppUpdateInstallResult.incompatibleVersion:
        mensagem =
            'Esta atualizacao nao e compativel com a versao atual do app.';
        break;
      case AppUpdateInstallResult.installLaunchFailed:
        mensagem =
            'O APK foi baixado, mas nao foi possivel iniciar o instalador automaticamente.';
        break;
      case AppUpdateInstallResult.invalidConfig:
        mensagem = 'Configuracao de atualizacao invalida no servidor.';
        break;
      case AppUpdateInstallResult.noUpdate:
        mensagem = 'Seu app ja esta atualizado.';
        break;
      case AppUpdateInstallResult.unknownError:
        mensagem = 'Nao foi possivel concluir a atualizacao agora.';
        break;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  int? _sugerirValorRapidoDoDesafio(
    Map<String, dynamic> data, {
    int? fallbackCentavos,
  }) {
    if (fallbackCentavos != null && fallbackCentavos > 0) {
      return fallbackCentavos;
    }

    final listaBruta = List.of(
      data['listaDepositos'] ?? data['depositos'] ?? const <dynamic>[],
    );
    final listaDepositos = List<bool>.from(
      listaBruta.map((valor) => valor == true),
    );

    final proximoIndice = listaDepositos.indexWhere((deposito) => !deposito);
    if (proximoIndice < 0) return null;
    return (proximoIndice + 1) * 100;
  }

  NotificationDepositTarget _converterDesafioEmAlvoNotificacao(
    DesafioResumo desafio,
    Map<String, dynamic> data, {
    int? suggestedAmountCentavos,
  }) {
    final bancoFields = _camposBancoDoDocumento(data);
    final bancoId = bancoFields['bancoId'].toString();
    final banco = _obterBancoPorId(bancoId);
    final total = desafio.quantidadeDepositos <= 0 ? 0 : desafio.total;
    final progressPercent = desafio.quantidadeDepositos <= 0
        ? 0.0
        : total / desafio.quantidadeDepositos;

    return NotificationDepositTarget(
      challengeId: desafio.id,
      challengeName: desafio.nome,
      completedDeposits: total,
      totalDeposits: desafio.quantidadeDepositos,
      progressPercent: progressPercent,
      suggestedAmountCentavos: suggestedAmountCentavos ??
          _sugerirValorRapidoDoDesafio(data),
        bankName: ((bancoFields['bancoNome'] ?? '').toString().isEmpty)
          ? desafio.nome
          : (bancoFields['bancoNome'] ?? '').toString(),
      bankAccentColor: banco?.accentColor ?? ThemeData.light().colorScheme.primary,
      isShared: desafio.desafioCompartilhado,
    );
  }

  Future<List<NotificationDepositTarget>> _carregarAlvosAtivosDaNotificacao(
    String uid,
  ) async {
    final firestore = FirebaseFirestore.instance;
    final snap = await firestore
        .collection('usuarios')
        .doc(uid)
        .collection('desafios')
        .get(const GetOptions(source: Source.server));

    final alvos = <NotificationDepositTarget>[];
    for (final doc in snap.docs) {
      final desafio = DesafioResumo.fromDoc(doc);
      if (desafio.quantidadeDepositos <= 0) continue;
      if (desafio.total >= desafio.quantidadeDepositos) continue;
      alvos.add(
        _converterDesafioEmAlvoNotificacao(
          desafio,
          doc.data(),
        ),
      );
    }

    alvos.sort((a, b) => b.progressPercent.compareTo(a.progressPercent));
    return alvos;
  }

  Future<void> _abrirDesafioParaNotificacao(
    NotificationDepositTarget target, {
    required NotificationLaunchRequest request,
    bool abrirChoqueRapido = true,
  }) async {
    final navigator = RetentionNotifications.navigatorKey.currentState;
    if (navigator == null) return;

    final challengeId = target.challengeId.trim();
    if (challengeId.isEmpty) return;

    await navigator.push(
      MaterialPageRoute(
        builder: (_) => ChallengePage(
          desafioId: challengeId,
          nomeInicial: target.challengeName,
          quantidadeDepositosInicial: target.totalDeposits,
          auth: FirebaseAuth.instance,
          firestore: FirebaseFirestore.instance,
          abrirFluxoDepositoAoAbrir: abrirChoqueRapido,
          sugestaoValorCentavos: request.suggestedAmountCentavos ??
              target.suggestedAmountCentavos,
        ),
      ),
    );
  }

  Future<void> _abrirFluxoDepositoDaNotificacao(
    NotificationLaunchRequest request,
  ) async {
    if (request.isCancelAction) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    await RetentionNotifications.instance.onNotificationOpened(
      request: request,
      uid: user.uid,
    );

    final alvos = await _carregarAlvosAtivosDaNotificacao(user.uid);
    if (alvos.isEmpty) return;

    NotificationDepositTarget? alvoEscolhido;
    final challengeIdSolicitado = request.challengeId?.trim() ?? '';
    if (challengeIdSolicitado.isNotEmpty) {
      for (final alvo in alvos) {
        if (alvo.challengeId == challengeIdSolicitado) {
          alvoEscolhido = alvo;
          break;
        }
      }
    }

    if (alvoEscolhido == null && alvos.length == 1) {
      alvoEscolhido = alvos.first;
    }

    final navigator = RetentionNotifications.navigatorKey.currentState;
    if (navigator == null) return;

    if (alvoEscolhido != null) {
      await _abrirDesafioParaNotificacao(
        alvoEscolhido,
        request: request,
      );
      return;
    }

    await navigator.push(
      MaterialPageRoute(
        builder: (_) => NotificationDepositGatewayPage(
          targets: alvos,
          onOpenTarget: (target) async {
            final nav = RetentionNotifications.navigatorKey.currentState;
            if (nav == null) return;
            nav.pop();
            await _abrirDesafioParaNotificacao(
              target,
              request: request,
            );
          },
        ),
      ),
    );
  }

  Future<void> _iniciarMonitoramentoConectividade() async {
    final resultadoInicial = await _connectivity.checkConnectivity();
    _atualizarStatusConectividade(resultadoInicial);

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _atualizarStatusConectividade,
    );
  }

  bool _estaSemConexao(dynamic resultado) {
    if (resultado is List<ConnectivityResult>) {
      if (resultado.isEmpty) return true;
      return resultado.every((tipo) => tipo == ConnectivityResult.none);
    }

    if (resultado is ConnectivityResult) {
      return resultado == ConnectivityResult.none;
    }

    return false;
  }

  void _atualizarStatusConectividade(dynamic resultado) {
    final semConexao = _estaSemConexao(resultado);
    if (_isOffline == semConexao || !mounted) return;

    setState(() {
      _isOffline = semConexao;
    });
  }

  Widget _buildBannerSemInternet() {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.orange.shade700,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.18),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sem comunicação com a internet',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _carregarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _darkMode = prefs.getBool(kDarkModePreferenceKey) ?? false;
    });
  }

  Future<void> alternarTema() async {
    final novoValor = !_darkMode;
    setState(() {
      _darkMode = novoValor;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kDarkModePreferenceKey, novoValor);
    } catch (_) {}
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _authSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Remove lógica antiga de deletar usuário anônimo ao pausar
    // Agora o controle é feito por tempo de sessão temporária
  }

  @override
  Widget build(BuildContext context) {
    final lightTheme = _buildFinanceTheme(Brightness.light);
    final darkTheme = _buildFinanceTheme(Brightness.dark);

    return MaterialApp(
      navigatorKey: RetentionNotifications.navigatorKey,
      title: 'Desafio 200',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            IgnorePointer(
              ignoring: true,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _isOffline
                    ? _buildBannerSemInternet()
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        );
      },
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data ?? FirebaseAuth.instance.currentUser;

          if (user == null) {
            return WelcomePage(
              onThemeToggle: alternarTema,
              onCheckUpdate: _verificarAtualizacaoManual,
            );
          }

          if (user.isAnonymous) {
            return FutureBuilder<List<bool>>(
              future: Future.wait([
                isTempLoginValid(),
                SharedPreferences.getInstance().then(
                  (prefs) => prefs.getBool(kAnonSoftLogoutKey) ?? false,
                ),
                _perfilTesteEstaAtivo(),
                SharedPreferences.getInstance().then(
                  (prefs) => prefs.getBool(kTempLoginEmProgressoKey) ?? false,
                ),
              ]),
              builder: (context, validSnapshot) {
                if (validSnapshot.connectionState == ConnectionState.waiting) {
                  return HomePage();
                }
                final sessaoValida = (validSnapshot.data?[0] ?? false);
                final saiuTemporariamente = (validSnapshot.data?[1] ?? false);
                final perfilTesteAtivo = (validSnapshot.data?[2] ?? false);
                final loginEmProgresso = (validSnapshot.data?[3] ?? false);

                if (loginEmProgresso) {
                  return HomePage();
                }

                if (perfilTesteAtivo) {
                  return HomePage();
                }

                if (sessaoValida && !saiuTemporariamente) {
                  return HomePage();
                }

                if (saiuTemporariamente) {
                  return WelcomePage(
                    onThemeToggle: alternarTema,
                    onCheckUpdate: _verificarAtualizacaoManual,
                  );
                }

                return WelcomePage(
                  onThemeToggle: alternarTema,
                  onCheckUpdate: _verificarAtualizacaoManual,
                );
              },
            );
          }

          return HomePage();
        },
      ),
    );
  }
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, this.onThemeToggle, this.onCheckUpdate});

  final VoidCallback? onThemeToggle;
  final Future<void> Function()? onCheckUpdate;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  static const String _kLastSeenVersion = 'app.last_seen_version';
  static const String _kLastUpdateTimestamp = 'app.last_update_timestamp';

  String _ultimaAtualizacao = 'Carregando...';
  String _versaoAtual = 'Carregando...';

  @override
  void initState() {
    super.initState();
    _carregarUltimaAtualizacao();
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'welcome',
      titulo: 'Bem-vindo ao Desafio 200',
      mensagem:
          'A tela inicial explica o app, mostra a versão ativa e leva você para o login ou para o acesso de teste.',
      destaques: const [
        'Aqui você decide entre entrar, criar conta ou testar sem login.',
        'O atalho de tema permite alternar entre claro e escuro a qualquer momento.',
        'A área de atualização informa a versão instalada antes de seguir.',
      ],
    );
  }

  String _formatarDataHora(DateTime data) {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year} ${dois(data.hour)}:${dois(data.minute)}';
  }

  Future<void> _carregarUltimaAtualizacao() async {
    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();

    final versaoAtual = 'v${info.version} (build $buildNumber)';
    final agora = DateTime.now();

    final versaoSalva = prefs.getString(_kLastSeenVersion);
    var timestamp = prefs.getInt(_kLastUpdateTimestamp);
    if (versaoSalva != versaoAtual || timestamp == null) {
      timestamp = agora.millisecondsSinceEpoch;
      await prefs.setString(_kLastSeenVersion, versaoAtual);
      await prefs.setInt(_kLastUpdateTimestamp, timestamp);
    }

    final data = DateTime.fromMillisecondsSinceEpoch(timestamp);
    if (!mounted) return;
    setState(() {
      _versaoAtual = versaoAtual;
      _ultimaAtualizacao = '${_formatarDataHora(data)}  •  $versaoAtual';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF0B1F3A),
              colorScheme.primary,
              const Color(0xFF0F766E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: 'Alternar tema',
                                onPressed: widget.onThemeToggle,
                                icon: const Icon(
                                  Icons.dark_mode,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          const Text(
                            'Desafio dos 200 Depósitos',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color.fromRGBO(255, 255, 255, 0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color.fromRGBO(
                                  255,
                                  255,
                                  255,
                                  0.18,
                                ),
                              ),
                            ),
                            child: Text(
                              'Versão $_versaoAtual',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Complete 200 depósitos e alcance R\$20.100 de economia.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Card(
                            color: const Color.fromRGBO(255, 255, 255, 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Como funciona',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '1) Crie sua conta e faça login\n2) Toque nos depósitos concluídos\n3) Acompanhe seu progresso',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const SizedBox(height: 24),
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color.fromRGBO(255, 255, 255, 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color.fromRGBO(
                                  255,
                                  255,
                                  255,
                                  0.22,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.system_update_alt,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Compilação ativa: $_ultimaAtualizacao',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.onCheckUpdate != null)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(
                                  color: Color.fromRGBO(255, 255, 255, 0.7),
                                ),
                                minimumSize: const Size.fromHeight(44),
                              ),
                              onPressed: widget.onCheckUpdate,
                              icon: const Icon(Icons.system_update),
                              label: const Text('Verificar atualizacao agora'),
                            ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginPage(),
                                ),
                              );
                            },
                            child: const Text(
                              'Começar',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _PerfilUsuarioTeste {
  const _PerfilUsuarioTeste({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.avatarEmoji,
    required this.sexo,
    required this.idade,
    required this.pais,
    required this.estado,
    required this.cidade,
    required this.profissao,
    required this.rendaMedia,
    required this.nivelMedalha,
    required this.depositosMarcados,
  });

  final String id;
  final String nome;
  final String email;
  final String telefone;
  final String avatarEmoji;
  final String sexo;
  final String idade;
  final String pais;
  final String estado;
  final String cidade;
  final String profissao;
  final String rendaMedia;
  final int nivelMedalha;
  final int depositosMarcados;

  Map<String, dynamic> toFirestoreData() {
    return <String, dynamic>{
      'perfilTesteId': id,
      'nome': nome,
      'email': email,
      'telefone': telefone,
      'fotoPerfilUrl': '',
      'avatarEmoji': avatarEmoji,
      'sexo': sexo,
      'idade': idade,
      'pais': pais,
      'estado': estado,
      'cidade': cidade,
      'profissao': profissao,
      'rendaMedia': rendaMedia,
      'nivelMedalha': nivelMedalha,
      'depositosMarcados': depositosMarcados,
      'depositosMarcadosFonte': _kResumoDepositosFonteDireta,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

const List<_PerfilUsuarioTeste> _perfisUsuarioTeste = <_PerfilUsuarioTeste>[
  _PerfilUsuarioTeste(
    id: '1',
    nome: '1',
    email: 'perfil1fixo@teste.local',
    telefone: '+55 11 98801-0101',
    avatarEmoji: '😀',
    sexo: 'Masculino',
    idade: '22',
    pais: 'Brasil',
    estado: 'SP',
    cidade: 'São Paulo',
    profissao: 'Estudante',
    rendaMedia: 'R\$ 1.500,00',
    nivelMedalha: 1,
    depositosMarcados: 0,
  ),
  _PerfilUsuarioTeste(
    id: '2',
    nome: '2',
    email: 'perfil2@teste.local',
    telefone: '+55 21 97702-0202',
    avatarEmoji: '🌟',
    sexo: 'Feminino',
    idade: '34',
    pais: 'Brasil',
    estado: 'RJ',
    cidade: 'Rio de Janeiro',
    profissao: 'Analista de marketing',
    rendaMedia: 'R\$ 6.800,00',
    nivelMedalha: 3,
    depositosMarcados: 87,
  ),
  _PerfilUsuarioTeste(
    id: '3',
    nome: '3',
    email: 'perfil3@teste.local',
    telefone: '+55 31 96603-0303',
    avatarEmoji: '🚀',
    sexo: 'Prefiro não informar',
    idade: '49',
    pais: 'Brasil',
    estado: 'MG',
    cidade: 'Belo Horizonte',
    profissao: 'Autônomo',
    rendaMedia: 'R\$ 4.200,00',
    nivelMedalha: 2,
    depositosMarcados: 153,
  ),
];

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final senha = TextEditingController();
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;
  int _tentativasLoginFalhasConsecutivas = 0;
  String? _mensagemErroLogin;
  bool _enviandoRecuperacaoSenha = false;

  static const String _mensagemLoginInvalido = 'E-mail ou senha inválidos';

  bool get _mostrarRecuperacaoSenha => _tentativasLoginFalhasConsecutivas >= 3;

  @override
  void initState() {
    super.initState();
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'login',
      titulo: 'Entradas do aplicativo',
      mensagem:
          'Use e-mail, telefone, Google, Apple ou perfis de teste para acessar o sistema.',
      destaques: const [
        'Os perfis de teste simulam cenários reais sem exigir cadastro.',
        'Se houver erro de senha, a recuperação aparece após algumas tentativas.',
        'A autenticação é o primeiro passo antes de acessar seus desafios.',
      ],
    );
  }

  Future<String> _obterOuCriarIdSessaoDispositivo() async {
    final prefs = await SharedPreferences.getInstance();
    final existente = prefs.getString(kAnonDeviceSessionIdKey);
    if (existente != null && existente.isNotEmpty) return existente;

    final novoId =
        'dev_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
    await prefs.setString(kAnonDeviceSessionIdKey, novoId);
    return novoId;
  }

  Future<void> _backupDadosAnonimosDoDispositivo() async {
    try {
      await _salvarBackupDadosAnonimosDoDispositivo(
        auth: auth,
        firestore: firestore,
      );
      await _aguardarPersistenciaBackup(firestore);
    } catch (_) {}
  }

  void _registrarFalhaLogin() {
    if (!mounted) return;
    setState(() {
      _tentativasLoginFalhasConsecutivas += 1;
      _mensagemErroLogin = _mensagemLoginInvalido;
      senha.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(_mensagemLoginInvalido)));
  }

  void _resetarFalhasLogin() {
    if (!mounted) return;
    setState(() {
      _tentativasLoginFalhasConsecutivas = 0;
      _mensagemErroLogin = null;
    });
  }

  Future<void> _recuperarSenha() async {
    if (_enviandoRecuperacaoSenha) return;

    final emailController = TextEditingController(text: email.text.trim());
    final emailInformado = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Recuperar senha'),
        content: TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail',
            hintText: 'seu@email.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, emailController.text.trim()),
            child: const Text('Enviar link'),
          ),
        ],
      ),
    );

    final emailLimpo = (emailInformado ?? '').trim();
    if (emailLimpo.isEmpty) return;

    if (!emailLimpo.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um e-mail válido.')),
      );
      return;
    }

    setState(() {
      _enviandoRecuperacaoSenha = true;
    });

    try {
      await auth.sendPasswordResetEmail(email: emailLimpo);
    } catch (_) {
      // Não expõe se o e-mail existe ou não.
    }

    if (!mounted) {
      _enviandoRecuperacaoSenha = false;
      return;
    }

    setState(() {
      _enviandoRecuperacaoSenha = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Se o e-mail puder receber mensagens, um link de redefinição será enviado.',
        ),
      ),
    );
  }

  Future<bool> _restaurarDadosAnonimosDoDispositivo({
    bool permitirUsuarioNaoAnonimo = false,
  }) async {
    Future<void> logDiagnostico(
      String etapa,
      String deviceSessionId,
      String uid, [
      Object? extra,
    ]) async {
      if (kDebugMode) {
        debugPrint(
          '[perfil_teste][restore] etapa=$etapa session=$deviceSessionId uid=$uid extra=${extra ?? ''}',
        );
      }
    }

    final user = auth.currentUser;
    if (user == null || (!user.isAnonymous && !permitirUsuarioNaoAnonimo)) {
      return false;
    }

    try {
      final deviceSessionId = await _obterOuCriarIdSessaoDispositivo();
      final sessionRef = firestore
          .collection('anon_device_sessions')
          .doc(deviceSessionId);
      await logDiagnostico('iniciando_restore', deviceSessionId, user.uid);
      final sessionSnap = await sessionRef.get();
      if (!sessionSnap.exists) {
        await logDiagnostico(
          'restore_falha_session_nao_existe',
          deviceSessionId,
          user.uid,
        );
        return false;
      }

      final sessionData = sessionSnap.data() ?? <String, dynamic>{};
      final ultimoAnonUid = (sessionData['ultimoAnonUid'] ?? '').toString();
      var restaurouAlgo = false;

      if (ultimoAnonUid == user.uid) {
        await logDiagnostico('restore_uid_igual', deviceSessionId, user.uid);
        return false;
      }

      final destinoUsuarioRef = firestore.collection('usuarios').doc(user.uid);
      final destinoDesafiosRef = destinoUsuarioRef.collection('desafios');
      final destinoDesafiosSnap = await destinoDesafiosRef.get();
      final prefs = await SharedPreferences.getInstance();
      final loginEmProgresso = prefs.getBool(kTempLoginEmProgressoKey) ?? false;
      final perfilTesteAtivo = prefs.getBool(kPerfilTesteAtivoKey) ?? false;

      if (destinoDesafiosSnap.docs.isNotEmpty) {
        final permitirRestauracaoForcada = loginEmProgresso || perfilTesteAtivo;

        if (!permitirRestauracaoForcada) {
          await sessionRef.set({
            'ultimoAnonUid': user.uid,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          await logDiagnostico(
            'restore_bloqueado_por_dados_existentes',
            deviceSessionId,
            user.uid,
          );
          return false;
        }

        for (final desafioDoc in destinoDesafiosSnap.docs) {
          await _limparSubcolecao(
            desafioDoc.reference.collection('historico_depositos'),
          );
          await desafioDoc.reference.delete();
        }
        await logDiagnostico(
          'restore_limpeza_dados_existentes',
          deviceSessionId,
          user.uid,
          {'qtd': destinoDesafiosSnap.docs.length},
        );
      }

      final usuarioPayloadSnap = await sessionRef
          .collection('payload')
          .doc('usuario')
          .get();
      if (usuarioPayloadSnap.exists) {
        final dadosUsuario = Map<String, dynamic>.from(
          usuarioPayloadSnap.data() ?? <String, dynamic>{},
        );
        final dadosUsuarioAtuais =
            (await destinoUsuarioRef.get()).data() ?? <String, dynamic>{};
        await destinoUsuarioRef.set(
          mesclarDadosUsuarioBackupParaRestore(
            dadosBackup:
                _substituirUidEmDados(dadosUsuario, ultimoAnonUid, user.uid)
                    as Map<String, dynamic>,
            dadosAtuais: dadosUsuarioAtuais,
          ),
          SetOptions(merge: true),
        );
        restaurouAlgo = true;
        await logDiagnostico(
          'restore_usuario_payload',
          deviceSessionId,
          user.uid,
        );
      }

      final desafiosPayloadSnap = await sessionRef.collection('desafios').get();
      if (desafiosPayloadSnap.docs.isNotEmpty) {
        for (final doc in desafiosPayloadSnap.docs) {
          final dadosDesafio =
              _substituirUidEmDados(
                    Map<String, dynamic>.from(doc.data()),
                    ultimoAnonUid,
                    user.uid,
                  )
                  as Map<String, dynamic>;
          await destinoDesafiosRef.doc(doc.id).set(dadosDesafio);
          restaurouAlgo = true;
        }
        await logDiagnostico(
          'restore_desafios_payload',
          deviceSessionId,
          user.uid,
          {'qtd': desafiosPayloadSnap.docs.length},
        );
      }

      final documentosBackupSnap = await sessionRef
          .collection('documents')
          .get();

      Future<Map<String, dynamic>> mesclarDepositosDoBackupSeNecessario(
        String pathDestino,
        Map<String, dynamic> dadosBackup,
      ) async {
        final segmentos = pathDestino.split('/');
        final ehDesafioLocal =
            segmentos.length >= 4 &&
            segmentos[0] == 'usuarios' &&
            segmentos[2] == 'desafios';
        final ehDesafioCompartilhadoRaiz =
            segmentos.length == 2 && segmentos[0] == 'desafios_compartilhados';

        if (!ehDesafioLocal && !ehDesafioCompartilhadoRaiz) {
          return dadosBackup;
        }

        final listaBackupBruta = List.of(
          dadosBackup['listaDepositos'] ??
              dadosBackup['depositos'] ??
              const <dynamic>[],
        );
        if (listaBackupBruta.isEmpty &&
            dadosBackup['quantidadeDepositos'] == null) {
          return dadosBackup;
        }

        final snapshotAtual = await firestore.doc(pathDestino).get();
        final dadosAtuais = snapshotAtual.data();
        if (dadosAtuais == null) {
          return dadosBackup;
        }

        final listaAtualBruta = List.of(
          dadosAtuais['listaDepositos'] ??
              dadosAtuais['depositos'] ??
              const <dynamic>[],
        );

        final mergeResult = mergeSharedChallengeDeposits(
          quantidadeLocal:
              (dadosAtuais['quantidadeDepositos'] as num?)?.toInt() ??
              listaAtualBruta.length,
          listaLocal: List<bool>.from(
            listaAtualBruta.map((valor) => valor == true),
          ),
          quantidadeRemota: (dadosBackup['quantidadeDepositos'] as num?)
              ?.toInt(),
          listaRemotaRaw: listaBackupBruta,
        );

        final dadosMesclados = Map<String, dynamic>.from(dadosBackup);
        dadosMesclados['quantidadeDepositos'] = mergeResult.quantidadeDepositos;
        dadosMesclados['listaDepositos'] = mergeResult.listaDepositos;
        dadosMesclados['depositos'] = mergeResult.listaDepositos;
        dadosMesclados['total'] = mergeResult.total;
        return dadosMesclados;
      }

      for (final doc in documentosBackupSnap.docs) {
        final dadosBackup = doc.data();
        final pathOriginal = (dadosBackup['path'] ?? '').toString().trim();
        final dadosOriginais = dadosBackup['data'];
        if (pathOriginal.isEmpty || dadosOriginais is! Map) continue;

        final pathDestino = _substituirUidNoPath(
          pathOriginal,
          ultimoAnonUid,
          user.uid,
        );
        final dadosDestino = _substituirUidEmDados(
          Map<String, dynamic>.from(dadosOriginais),
          ultimoAnonUid,
          user.uid,
        );

        final dadosDestinoMesclados =
            await mesclarDepositosDoBackupSeNecessario(
              pathDestino,
              Map<String, dynamic>.from(dadosDestino),
            );

        await firestore.doc(pathDestino).set(dadosDestinoMesclados);
        restaurouAlgo = true;
        await logDiagnostico('restore_documento', deviceSessionId, user.uid, {
          'path': pathDestino,
        });
      }

      await sessionRef.set({
        'ultimoAnonUid': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await logDiagnostico('restore_finalizado', deviceSessionId, user.uid, {
        'restaurouAlgo': restaurouAlgo,
      });
      return restaurouAlgo;
    } catch (e) {
      debugPrint('Falha ao restaurar backup anônimo do dispositivo: $e');
      return false;
    }
  }

  Future<void> _sincronizarDesafiosCompartilhadosAusentes(String uid) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;

    int inteiroOuPadrao(dynamic valor, {int padrao = 0}) {
      if (valor is num) return valor.toInt();
      return int.tryParse(valor?.toString() ?? '') ?? padrao;
    }

    List<bool> listaBooleana(dynamic valor, int tamanhoPadrao) {
      if (valor is List) {
        return valor.map((item) => item == true).toList(growable: false);
      }
      return List<bool>.filled(tamanhoPadrao, false);
    }

    try {
      final desafiosLocaisSnap = await firestore
          .collection('usuarios')
          .doc(uidLimpo)
          .collection('desafios')
          .where('desafioCompartilhado', isEqualTo: true)
          .get();

      final dadosLocaisPorCodigo = <String, Map<String, dynamic>>{};
      final referenciasLocaisPorCodigo =
          <String, DocumentReference<Map<String, dynamic>>>{};

      for (final desafioDoc in desafiosLocaisSnap.docs) {
        final codigoCompartilhado =
            (desafioDoc.data()['codigoCompartilhado'] ?? '').toString().trim();
        if (codigoCompartilhado.isEmpty) continue;
        referenciasLocaisPorCodigo.putIfAbsent(
          codigoCompartilhado,
          () => desafioDoc.reference,
        );
        dadosLocaisPorCodigo.putIfAbsent(
          codigoCompartilhado,
          () => desafioDoc.data(),
        );
      }

      final participacoesSnap = await firestore
          .collectionGroup('participantes')
          .where('uid', isEqualTo: uidLimpo)
          .get();

      final userAtual = auth.currentUser;
      final emailAtual = (userAtual?.email ?? '').trim();
      final nomeAtual = (userAtual?.displayName ?? '').trim();

      for (final participanteDoc in participacoesSnap.docs) {
        final compartilhadoRef = participanteDoc.reference.parent.parent;
        if (compartilhadoRef == null) continue;

        final codigoCompartilhado = compartilhadoRef.id.trim();
        if (codigoCompartilhado.isEmpty) continue;

        final compartilhadoSnap = await compartilhadoRef.get();
        if (!compartilhadoSnap.exists) continue;

        final compartilhadoData =
            compartilhadoSnap.data() ?? <String, dynamic>{};
        final participanteData = participanteDoc.data();
        final dadosLocais =
            dadosLocaisPorCodigo[codigoCompartilhado] ??
            const <String, dynamic>{};
        final statusLocal = _primeiroTextoNaoVazio([
          participanteData['status'],
          participanteData['statusParticipante'],
        ]).toString().trim().toLowerCase();
        final statusResolvido = await _obterStatusParticipanteCompartilhado(
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: uidLimpo,
          fallbackStatus: statusLocal,
          participanteEmail: (participanteData['email'] ?? emailAtual)
              .toString()
              .trim(),
          participanteNome: (participanteData['nome'] ?? nomeAtual)
              .toString()
              .trim(),
          statusQuandoAusente: statusLocal.isEmpty ? 'pending' : statusLocal,
        );

        final referenciaLocal =
            referenciasLocaisPorCodigo[codigoCompartilhado] ??
            firestore
                .collection('usuarios')
                .doc(uidLimpo)
                .collection('desafios')
                .doc();

        final camposBanco = <String, dynamic>{};
        for (final campo in [
          'bancoId',
          'bancoNome',
          'bancoLogoUrl',
          'bancoAppUri',
          'bancoFallbackUrl',
        ]) {
          final valor = compartilhadoData[campo] ?? participanteData[campo];
          if (valor != null) camposBanco[campo] = valor;
        }

        final mergeLocal = mergeSharedChallengeDeposits(
          quantidadeLocal: inteiroOuPadrao(
            dadosLocais['quantidadeDepositos'] ??
                participanteData['quantidadeDepositos'],
          ),
          listaLocal: List<bool>.from(
            List.of(
              dadosLocais['listaDepositos'] ??
                  dadosLocais['depositos'] ??
                  participanteData['listaDepositos'] ??
                  participanteData['depositos'] ??
                  const <dynamic>[],
            ).map((item) => item == true),
          ),
        );
        final mergeFinal = mergeSharedChallengeDeposits(
          quantidadeLocal: mergeLocal.quantidadeDepositos,
          listaLocal: mergeLocal.listaDepositos,
          quantidadeRemota: inteiroOuPadrao(
            compartilhadoData['quantidadeDepositos'] ??
                participanteData['quantidadeDepositos'],
          ),
          listaRemotaRaw: List.of(
            compartilhadoData['listaDepositos'] ??
                compartilhadoData['depositos'] ??
                const <dynamic>[],
          ),
        );

        final dadosLocal = <String, dynamic>{
          'nome':
              (compartilhadoData['nome'] ??
                      participanteData['nome'] ??
                      'Desafio compartilhado')
                  .toString(),
          'quantidadeDepositos': mergeFinal.quantidadeDepositos,
          'listaDepositos': mergeFinal.listaDepositos,
          'total': mergeFinal.total,
          'excedenteCentavos': inteiroOuPadrao(
            compartilhadoData['excedenteCentavos'] ??
                participanteData['excedenteCentavos'],
          ),
          'isPadrao': false,
          'desafioCompartilhado': true,
          'codigoCompartilhado': codigoCompartilhado,
          'desafioOrigemId':
              (compartilhadoData['desafioOrigemId'] ??
                      participanteData['desafioOrigemId'] ??
                      '')
                  .toString(),
          'desafioOrigemUid':
              (compartilhadoData['desafioOrigemUid'] ??
                      participanteData['desafioOrigemUid'] ??
                      '')
                  .toString(),
          'ownerUid':
              (compartilhadoData['ownerUid'] ??
                      participanteData['ownerUid'] ??
                      '')
                  .toString(),
          'ownerNome':
              (compartilhadoData['ownerNome'] ??
                      participanteData['ownerNome'] ??
                      '')
                  .toString(),
          'entradaDiretaCodigo':
              (compartilhadoData['entradaDiretaCodigo'] ??
                      participanteData['entradaDiretaCodigo'] ??
                      '')
                  .toString(),
          'senhaSaque':
              (compartilhadoData['senhaSaque'] ??
                      participanteData['senhaSaque'] ??
                      '')
                  .toString(),
          ...camposBanco,
          'statusParticipante': statusResolvido.isNotEmpty
              ? statusResolvido
              : (statusLocal.isNotEmpty ? statusLocal : 'pending'),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (!referenciasLocaisPorCodigo.containsKey(codigoCompartilhado)) {
          dadosLocal['createdAt'] =
              compartilhadoData['createdAt'] ?? FieldValue.serverTimestamp();
        }

        await referenciaLocal.set(dadosLocal, SetOptions(merge: true));
        referenciasLocaisPorCodigo[codigoCompartilhado] = referenciaLocal;
      }
    } catch (erro) {
      if (kDebugMode) {
        debugPrint(
          'Falha ao sincronizar desafios compartilhados ausentes: $erro',
        );
      }
    }
  }

  Future<String> _obterStatusParticipanteCompartilhado({
    required String codigoCompartilhado,
    required String participanteUid,
    required String fallbackStatus,
    String participanteEmail = '',
    String participanteNome = '',
    String statusQuandoAusente = 'pending',
  }) async {
    final codigo = codigoCompartilhado.trim();
    final uid = participanteUid.trim();
    if (codigo.isEmpty || uid.isEmpty) {
      final fallback = fallbackStatus.trim().toLowerCase();
      return fallback.isNotEmpty ? fallback : statusQuandoAusente;
    }

    final participanteEmailLimpo = participanteEmail.trim();
    final participanteEmailNormalizado = participanteEmailLimpo.toLowerCase();
    final participanteNomeLimpo = participanteNome.trim();
    final participanteNomeNormalizado = participanteNomeLimpo.toLowerCase();

    try {
      const getOptionsServidor = GetOptions(source: Source.server);
      final participantesRef = firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .collection('participantes');

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorEmail = participanteEmailLimpo.isNotEmpty
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorEmailNormalizado =
          participanteEmailNormalizado.isNotEmpty &&
              participanteEmailNormalizado != participanteEmailLimpo
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailNormalizado)
                .get(getOptionsServidor)
          : null;
      final participantePorNome = participanteNomeLimpo.isNotEmpty
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorNomeNormalizado =
          participanteNomeNormalizado.isNotEmpty &&
              participanteNomeNormalizado != participanteNomeLimpo
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeNormalizado)
                .get(getOptionsServidor)
          : null;

      final candidatos = <QueryDocumentSnapshot<Map<String, dynamic>>>{
        ...participantePorUid.docs,
        ...participantePorUidLegado.docs,
        if (participantePorEmail != null) ...participantePorEmail.docs,
        if (participantePorEmailNormalizado != null)
          ...participantePorEmailNormalizado.docs,
        if (participantePorNome != null) ...participantePorNome.docs,
        if (participantePorNomeNormalizado != null)
          ...participantePorNomeNormalizado.docs,
      };

      final statusCandidatos = <String>[];
      for (final doc in candidatos) {
        final data = doc.data();
        final uidDoc = (data['uid'] ?? '').toString().trim();
        final uidLegadoDoc = (data['participanteUid'] ?? '').toString().trim();
        final emailDoc = (data['email'] ?? '').toString().trim().toLowerCase();
        final nomeDoc = (data['nome'] ?? '').toString().trim().toLowerCase();
        final correspondeUid =
            doc.id == uid || uidDoc == uid || uidLegadoDoc == uid;
        final correspondeEmail =
            participanteEmailNormalizado.isNotEmpty &&
            emailDoc == participanteEmailNormalizado;
        final correspondeNome =
            participanteNomeNormalizado.isNotEmpty &&
            nomeDoc == participanteNomeNormalizado;
        if (!(correspondeUid || correspondeEmail || correspondeNome)) continue;

        statusCandidatos.add((data['status'] ?? '').toString());
      }

      final statusResolvido = _statusParticipanteMaisPermissivo(
        statusCandidatos,
      );
      if (statusResolvido != null) return statusResolvido;

      final fallback = fallbackStatus.trim().toLowerCase();
      return fallback.isNotEmpty ? fallback : statusQuandoAusente;
    } catch (_) {
      final fallback = fallbackStatus.trim().toLowerCase();
      return fallback.isNotEmpty ? fallback : statusQuandoAusente;
    }
  }

  String? _statusParticipanteMaisPermissivo(Iterable<String> status) {
    var temPending = false;
    var temRejected = false;

    for (final valor in status) {
      final atual = valor.trim().toLowerCase();
      if (atual == 'accepted') return 'accepted';
      if (atual == 'pending') temPending = true;
      if (atual == 'rejected') temRejected = true;
    }

    if (temPending) return 'pending';
    if (temRejected) return 'rejected';
    return null;
  }

  Future<void> _aplicarPerfilUsuarioTeste(
    User user,
    _PerfilUsuarioTeste perfil,
  ) async {
    final nomeLimpo = perfil.nome.trim();
    if (nomeLimpo.isEmpty) return;

    final usuarioRef = firestore.collection('usuarios').doc(user.uid);
    final dadosPerfil = perfil.toFirestoreData();

    String fotoPadrao = '';
    try {
      fotoPadrao = await _fotoPerfilPadraoPerfilTeste(perfil);
    } catch (e) {
      debugPrint('Falha ao gerar foto padrão do perfil ${perfil.id}: $e');
    }

    try {
      if ((user.displayName ?? '').trim() != nomeLimpo) {
        await user.updateDisplayName(nomeLimpo);
      }
    } catch (_) {}

    try {
      final snapshotAtual = await usuarioRef.get();
      final dadosAtuais = snapshotAtual.data();

      if (dadosAtuais != null) {
        final fotoAtual = (dadosAtuais['fotoPerfilUrl'] ?? '')
            .toString()
            .trim();
        if (fotoAtual.isNotEmpty) {
          dadosPerfil['fotoPerfilUrl'] = fotoAtual;
        } else if (fotoPadrao.isNotEmpty) {
          dadosPerfil['fotoPerfilUrl'] = fotoPadrao;
        }

        final avatarAtual = (dadosAtuais['avatarEmoji'] ?? '')
            .toString()
            .trim();
        if (avatarAtual.isNotEmpty) {
          dadosPerfil['avatarEmoji'] = avatarAtual;
        }

        final nivelAtual = (dadosAtuais['nivelMedalha'] as num?)?.toInt();
        if (nivelAtual != null && nivelAtual > 0) {
          dadosPerfil['nivelMedalha'] = nivelAtual;
        }

        final depositosAtuais = (dadosAtuais['depositosMarcados'] as num?)
            ?.toInt();
        if (depositosAtuais != null) {
          dadosPerfil['depositosMarcados'] = depositosAtuais;
        }
      } else if (fotoPadrao.isNotEmpty) {
        dadosPerfil['fotoPerfilUrl'] = fotoPadrao;
      }
    } catch (_) {
      if (fotoPadrao.isNotEmpty) {
        dadosPerfil['fotoPerfilUrl'] = fotoPadrao;
      }
    }

    try {
      await usuarioRef.set(dadosPerfil, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Falha ao salvar perfil teste ${perfil.id} em Firestore: $e');
    }
  }

  Future<void> _entrarComPerfilTeste(_PerfilUsuarioTeste perfil) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kTempLoginEmProgressoKey, true);

    try {
      final deviceSessionId = _idSessaoPerfilTeste(perfil.id);
      final emailPerfil = perfil.email.trim();
      final senhaPerfil = _senhaPerfilUsuarioTeste(perfil.id);
      final currentUser = auth.currentUser;

      if (currentUser != null && currentUser.isAnonymous) {
        await _backupDadosAnonimosDoDispositivo();
      }

      if (currentUser != null) {
        await auth.signOut();
      }

      await prefs.setString(kAnonDeviceSessionIdKey, deviceSessionId);
      await _definirPerfilTesteAtivo(true);

      Future<void> aplicarPerfilAtual() async {
        try {
          await _restaurarDadosAnonimosDoDispositivo(
            permitirUsuarioNaoAnonimo: true,
          );
        } catch (erro) {
          debugPrint(
            'Falha ao restaurar perfil de teste ${perfil.nome}: $erro',
          );
        }

        final userAtual = auth.currentUser;
        if (userAtual == null) {
          throw FirebaseAuthException(
            code: 'user-null',
            message: 'Não foi possível preparar o perfil de teste.',
          );
        }

        await _aplicarPerfilUsuarioTeste(userAtual, perfil);
        await _sincronizarDesafiosCompartilhadosAusentes(userAtual.uid);
      }

      try {
        final credential = await auth.signInWithEmailAndPassword(
          email: emailPerfil,
          password: senhaPerfil,
        );
        final userAtual = credential.user;
        if (userAtual == null) {
          throw FirebaseAuthException(
            code: 'user-null',
            message: 'Não foi possível entrar no perfil de teste.',
          );
        }

        await aplicarPerfilAtual();
      } on FirebaseAuthException catch (e) {
        final precisaCriarConta = _falhaAutenticacaoRecuperavel(
          e.code,
          incluirEmailInvalido: true,
          aceitarErroDesconhecido: true,
        );

        if (!precisaCriarConta) rethrow;

        try {
          final credential = await auth.createUserWithEmailAndPassword(
            email: emailPerfil,
            password: senhaPerfil,
          );
          final userAtual = credential.user;
          if (userAtual == null) {
            throw FirebaseAuthException(
              code: 'user-null',
              message: 'Não foi possível criar o perfil de teste.',
            );
          }

          await aplicarPerfilAtual();
        } on FirebaseAuthException catch (createError) {
          if (!_falhaCriacaoPerfilTesteRecuperavel(createError.code)) {
            rethrow;
          }

          final credential = await auth.signInWithEmailAndPassword(
            email: emailPerfil,
            password: senhaPerfil,
          );
          if (credential.user == null) {
            throw FirebaseAuthException(
              code: 'user-null',
              message: 'Não foi possível entrar no perfil de teste.',
            );
          }

          await aplicarPerfilAtual();
        }
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomePage()),
      );
    } catch (e) {
      try {
        await _definirPerfilTesteAtivo(false);
        await prefs.remove(kAnonDeviceSessionIdKey);
      } catch (_) {}

      final currentUser = auth.currentUser;
      if (currentUser != null) {
        try {
          await auth.signOut();
        } catch (_) {}
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro no perfil de teste: $e')));
    } finally {
      await prefs.remove(kTempLoginEmProgressoKey);
    }
  }

  Widget _botaoUsuarioTeste({
    required _PerfilUsuarioTeste perfil,
    required IconData icon,
    required Color corFundo,
  }) {
    return ElevatedButton.icon(
      onPressed: () => unawaited(_entrarComPerfilTeste(perfil)),
      icon: Icon(icon),
      label: Text('Entrar como ${perfil.nome}'),
      style: ElevatedButton.styleFrom(
        backgroundColor: corFundo,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Future<void> entrar() async {
    try {
      final identificador = email.text.trim();
      if (_identificadorEhTelefone(identificador)) {
        await loginComTelefone(identificador);
        return;
      }

      await _backupDadosAnonimosDoDispositivo();
      await _definirPerfilTesteAtivo(false);
      await auth.signInWithEmailAndPassword(
        email: identificador,
        password: senha.text,
      );
      _resetarFalhasLogin();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomePage()),
      );
    } on FirebaseAuthException catch (e) {
      if (_falhaAutenticacaoRecuperavel(e.code, incluirEmailInvalido: true)) {
        _registrarFalhaLogin();
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível entrar no momento.')),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível entrar no momento.')),
      );
    }
  }

  Future<void> registrar() async {
    await criarContaEmail();
  }

  Future<void> criarContaEmail() async {
    await _abrirTelaCadastroCompleto(metodoInicial: _CadastroMetodo.email);
  }

  Future<void> criarContaTelefone() async {
    await _abrirTelaCadastroCompleto(metodoInicial: _CadastroMetodo.telefone);
  }

  Future<void> _abrirTelaCadastroCompleto({
    required _CadastroMetodo metodoInicial,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _CadastroCompletoPage(
          metodoInicial: metodoInicial,
          backupDadosAnonimos: _backupDadosAnonimosDoDispositivo,
          restaurarDadosAnonimos: _restaurarDadosAnonimosDoDispositivo,
        ),
      ),
    );
  }

  String? _verificationId;

  String _formatarTelefone(String telefone) {
    final limpo = telefone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (limpo.isEmpty) return '';
    if (limpo.startsWith('+55')) return limpo;
    if (limpo.startsWith('55')) return '+$limpo';
    return '+55$limpo';
  }

  Future<void> loginComTelefone([String? telefoneInicial]) async {
    final telefoneController = TextEditingController(
      text: telefoneInicial ?? '',
    );

    final telefoneInformado = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Login com Telefone'),
        content: TextField(
          controller: telefoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Número de telefone',
            hintText: '11 98765-4321 (ou +55 11 98765-4321)',
            helperText: '+55 será adicionado automaticamente',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, telefoneController.text),
            child: const Text('Enviar SMS'),
          ),
        ],
      ),
    );

    if (telefoneInformado == null || telefoneInformado.isEmpty) return;

    final telefoneFmt = _formatarTelefone(telefoneInformado);
    if (telefoneFmt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Número de telefone inválido')),
      );
      return;
    }

    try {
      await _backupDadosAnonimosDoDispositivo();
      await _definirPerfilTesteAtivo(false);
      await auth.verifyPhoneNumber(
        phoneNumber: telefoneFmt,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await auth.signInWithCredential(credential);
          await _restaurarDadosAnonimosDoDispositivo();
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => HomePage()),
          );
        },
        verificationFailed: (FirebaseAuthException e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro na verificação: ${e.message}')),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _mostrarDialogoCodigoSMS();
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao enviar SMS: $e')));
    }
  }

  bool _identificadorEhTelefone(String valor) {
    final limpo = valor.trim();
    if (limpo.isEmpty || limpo.contains('@')) return false;
    final apenasDigitos = limpo.replaceAll(RegExp(r'[^0-9]'), '');
    return apenasDigitos.length >= 10;
  }

  Future<void> google() async {
    await _backupDadosAnonimosDoDispositivo();
    await _definirPerfilTesteAtivo(false);
    await signInWithGoogle(
      onSuccess: (user) async {
        await _restaurarDadosAnonimosDoDispositivo();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        );
      },
      onError: (msg) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no login com Google: $msg')),
        );
      },
    );
  }

  Future<void> apple() async {
    await _backupDadosAnonimosDoDispositivo();
    await _definirPerfilTesteAtivo(false);
    await signInWithApple(
      onSuccess: (user) async {
        await _restaurarDadosAnonimosDoDispositivo();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        );
      },
      onError: (msg) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no login com Apple: $msg')),
        );
      },
    );
  }

  Future<void> _mostrarDialogoCodigoSMS() async {
    final codigoController = TextEditingController();

    final codigoInformado = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Verificar Código'),
        content: TextField(
          controller: codigoController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Código de 6 dígitos'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, codigoController.text),
            child: const Text('Verificar'),
          ),
        ],
      ),
    );

    if (codigoInformado == null || _verificationId == null) return;

    try {
      await _backupDadosAnonimosDoDispositivo();
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: codigoInformado,
      );
      await auth.signInWithCredential(credential);
      await _restaurarDadosAnonimosDoDispositivo();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomePage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Código inválido: $e')));
    }
  }

  Future<void> acessoTemporario({
    _PerfilUsuarioTeste? perfilUsuarioTeste,
  }) async {
    if (perfilUsuarioTeste != null) {
      await _entrarComPerfilTeste(perfilUsuarioTeste);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kTempLoginEmProgressoKey, true);

    try {
      final agoraMs = DateTime.now().millisecondsSinceEpoch;
      await _definirPerfilTesteAtivo(false);
      final timestampSalvo = prefs.getInt(kTempLoginTimestamp);
      final expiresAtSalvo = prefs.getInt(kTempLoginExpiresAt);
      final sessaoAnteriorAtiva =
          timestampSalvo != null &&
          expiresAtSalvo != null &&
          agoraMs < expiresAtSalvo;

      final currentUser = auth.currentUser;
      if (currentUser != null &&
          currentUser.isAnonymous &&
          sessaoAnteriorAtiva) {
        await prefs.remove(kAnonSoftLogoutKey);
        try {
          await _restaurarDadosAnonimosDoDispositivo();
        } catch (_) {}
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        );
        return;
      }

      if (currentUser != null && currentUser.isAnonymous) {
        await _backupDadosAnonimosDoDispositivo();
      }

      if (currentUser != null) {
        await auth.signOut();
      }

      await auth.signInAnonymously();

      // Registra expiração com base em tempo emitido pelo backend (token).
      final anonUser = auth.currentUser;
      final issuedAt = anonUser == null
          ? null
          : await _obterIssuedAtConfiavel(anonUser);
      final deviceSessionId = await _obterOuCriarIdSessaoDispositivo();

      final int issuedMs;
      final DateTime expiresAt;
      if (timestampSalvo != null &&
          expiresAtSalvo != null &&
          agoraMs < expiresAtSalvo) {
        issuedMs = timestampSalvo;
        expiresAt = DateTime.fromMillisecondsSinceEpoch(expiresAtSalvo);
      } else {
        issuedMs = issuedAt?.millisecondsSinceEpoch ?? agoraMs;
        expiresAt = DateTime.fromMillisecondsSinceEpoch(
          issuedMs,
        ).add(kTempLoginDuration);
      }

      if (sessaoAnteriorAtiva) {
        try {
          await _restaurarDadosAnonimosDoDispositivo();
        } catch (_) {}
      } else {
        try {
          await _removerSessaoAnonimaDoDispositivo(
            firestore: firestore,
            deviceSessionId: deviceSessionId,
          );
        } catch (_) {}
      }

      await prefs.setInt(kTempLoginTimestamp, issuedMs);
      await prefs.setInt(kTempLoginExpiresAt, expiresAt.millisecondsSinceEpoch);

      // Atualiza timestamps confiáveis para sincronização
      await prefs.setInt(kTempLoginTrustedNow, issuedMs);
      await prefs.setInt(
        kTempLoginTrustedDeviceNow,
        DateTime.now().millisecondsSinceEpoch,
      );
      await prefs.remove(kAnonSoftLogoutKey);

      if (anonUser != null) {
        await _registrarSessaoLoginTemporario(
          firestore: firestore,
          uid: anonUser.uid,
          deviceSessionId: deviceSessionId,
          expiresAt: expiresAt,
        );
      }

      await _garantirEstadoSegurancaLoginTemporario();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomePage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro no acesso temporario: $e')));
    } finally {
      await prefs.remove(kTempLoginEmProgressoKey);
    }
  }

  @override
  void dispose() {
    email.dispose();
    senha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final suportaGoogle =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final suportaApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Login / Cadastro'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const WelcomePage()),
            );
          },
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF0B1F3A),
              colorScheme.primary,
              const Color(0xFF0F766E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Bem-vindo',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Login com e-mail/telefone, Google, Apple ou perfis rápidos sem senha',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      if (_mensagemErroLogin != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _mensagemErroLogin!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: email,
                        decoration: InputDecoration(
                          labelText: 'E-mail / Telefone',
                          hintText: 'seu@email.com ou (11) 98765-4321',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PasswordField(
                        controller: senha,
                        labelText: 'Senha',
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => unawaited(entrar()),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: entrar,
                        child: const Text('Entrar'),
                      ),
                      if (_mostrarRecuperacaoSenha) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color.fromRGBO(255, 193, 7, 0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color.fromRGBO(255, 193, 7, 0.55),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.lock_reset, color: Colors.amber),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Muitas tentativas com erro. Use a recuperação de senha.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: _enviandoRecuperacaoSenha
                                    ? null
                                    : _recuperarSenha,
                                icon: const Icon(Icons.lock_reset),
                                label: Text(
                                  _enviandoRecuperacaoSenha
                                      ? 'Enviando link...'
                                      : 'Recuperar senha',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: registrar,
                        child: const Text('Criar conta'),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Perfis de teste sem senha',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Cada perfil traz dados diferentes para simular casos reais.',
                              ),
                              const SizedBox(height: 12),
                              _botaoUsuarioTeste(
                                perfil: _perfisUsuarioTeste[0],
                                icon: Icons.filter_1,
                                corFundo: Colors.teal.shade700,
                              ),
                              const SizedBox(height: 8),
                              _botaoUsuarioTeste(
                                perfil: _perfisUsuarioTeste[1],
                                icon: Icons.filter_2,
                                corFundo: Colors.indigo.shade700,
                              ),
                              const SizedBox(height: 8),
                              _botaoUsuarioTeste(
                                perfil: _perfisUsuarioTeste[2],
                                icon: Icons.filter_3,
                                corFundo: Colors.deepOrange.shade700,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ExpansionTile(
                          leading: const Icon(Icons.login),
                          title: const Text(
                            'Entre com',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'E-mail/telefone e perfis de teste',
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!suportaGoogle || !suportaApple)
                                  Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color.fromRGBO(
                                        13,
                                        71,
                                        161,
                                        0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color.fromRGBO(
                                          13,
                                          71,
                                          161,
                                          0.2,
                                        ),
                                      ),
                                    ),
                                    child: const Text(
                                      'No Windows, use e-mail/telefone ou perfis de teste. Google e Apple ficam disponíveis apenas em plataformas compatíveis.',
                                    ),
                                  ),
                                if (suportaGoogle) ...[
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.login),
                                    label: const Text('Continuar com Google'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                    ),
                                    onPressed: google,
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                if (suportaApple) ...[
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.apple),
                                    label: const Text('Continuar com Apple'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.black,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: apple,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: acessoTemporario,
                        child: const Text('Entrar sem login (teste)'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CadastroCompletoPage extends StatefulWidget {
  const _CadastroCompletoPage({
    required this.metodoInicial,
    required this.backupDadosAnonimos,
    required this.restaurarDadosAnonimos,
  });

  final _CadastroMetodo metodoInicial;
  final Future<void> Function() backupDadosAnonimos;
  final Future<void> Function() restaurarDadosAnonimos;

  @override
  State<_CadastroCompletoPage> createState() => _CadastroCompletoPageState();
}

class _CadastroCompletoPageState extends State<_CadastroCompletoPage> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();
  final TextEditingController _confirmarSenhaController =
      TextEditingController();
  final TextEditingController _idadeController = TextEditingController();
  final TextEditingController _paisController = TextEditingController();
  final TextEditingController _estadoController = TextEditingController();
  final TextEditingController _cidadeController = TextEditingController();
  final TextEditingController _profissaoController = TextEditingController();
  final TextEditingController _rendaMediaController = TextEditingController();

  _CadastroMetodo _metodo = _CadastroMetodo.email;
  String _sexoSelecionado = 'Prefiro não informar';
  String _avatarEmoji = '🙂';
  bool _salvando = false;
  String? _verificationId;

  @override
  void initState() {
    super.initState();
    _metodo = widget.metodoInicial;
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'cadastro_completo',
      titulo: 'Cadastro guiado',
      mensagem:
          'Complete seus dados básicos para manter o perfil sincronizado entre dispositivos e desafios.',
      destaques: const [
        'E-mail ou telefone podem ser usados como método principal.',
        'O cadastro rápido com Google ou Apple evita preencher tudo manualmente.',
        'As informações de perfil ajudam o app a personalizar conquistas e notificações.',
      ],
    );
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    _idadeController.dispose();
    _paisController.dispose();
    _estadoController.dispose();
    _cidadeController.dispose();
    _profissaoController.dispose();
    _rendaMediaController.dispose();
    super.dispose();
  }

  String _formatarTelefone(String telefone) {
    final limpo = telefone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (limpo.isEmpty) return '';
    if (limpo.startsWith('+55')) return limpo;
    if (limpo.startsWith('55')) return '+$limpo';
    return '+55$limpo';
  }

  String _nomeExibicaoPadrao(User user) {
    final nome = _nomeController.text.trim();
    if (nome.isNotEmpty) return nome;

    final displayName = (user.displayName ?? '').trim();
    if (displayName.isNotEmpty) return displayName;

    final email = (user.email ?? '').trim();
    if (email.isNotEmpty) return email.split('@').first;

    return 'Novo usuário';
  }

  Future<void> _salvarPerfilBase(
    User user, {
    required String email,
    required String telefone,
  }) async {
    final nome = _nomeExibicaoPadrao(user);
    final documento = _firestore.collection('usuarios').doc(user.uid);

    String? fotoPerfilUrl;

    try {
      final snapshot = await documento.get();
      final fotoSalva = (snapshot.data()?['fotoPerfilUrl'] ?? '')
          .toString()
          .trim();
      if (fotoSalva.isNotEmpty) {
        fotoPerfilUrl = fotoSalva;
      }
    } catch (_) {}

    if ((fotoPerfilUrl ?? '').isEmpty) {
      final fotoAuth = (user.photoURL ?? '').toString().trim();
      if (fotoAuth.isNotEmpty) {
        fotoPerfilUrl = fotoAuth;
      }
    }

    final dadosPerfil = <String, dynamic>{
      'nome': nome,
      'email': email,
      'telefone': telefone,
      'avatarEmoji': _avatarEmoji,
      'sexo': _sexoSelecionado,
      'idade': _idadeController.text.trim(),
      'pais': _paisController.text.trim(),
      'estado': _estadoController.text.trim(),
      'cidade': _cidadeController.text.trim(),
      'profissao': _profissaoController.text.trim(),
      'rendaMedia': _rendaMediaController.text.trim(),
      'nivelMedalha': 1,
      'depositosMarcados': 0,
      'depositosMarcadosFonte': _kResumoDepositosFonteDireta,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if ((fotoPerfilUrl ?? '').isNotEmpty) {
      dadosPerfil['fotoPerfilUrl'] = fotoPerfilUrl;
    }

    await documento.set(dadosPerfil, SetOptions(merge: true));

    await user.updateDisplayName(nome);
  }

  Future<void> _criarContaComEmail() async {
    final email = _emailController.text.trim();
    final senha = _senhaController.text;
    final confirmarSenha = _confirmarSenhaController.text;
    final telefone = _formatarTelefone(_telefoneController.text);

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um e-mail válido.')),
      );
      return;
    }

    if (senha.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A senha precisa ter pelo menos 6 caracteres.'),
        ),
      );
      return;
    }

    if (senha != confirmarSenha) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('As senhas não conferem.')));
      return;
    }

    setState(() {
      _salvando = true;
    });

    try {
      await widget.backupDadosAnonimos();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: senha,
      );
      final user = credential.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-null',
          message: 'Não foi possível criar o usuário.',
        );
      }

      await user.sendEmailVerification();
      await user.reload();
      await widget.restaurarDadosAnonimos();
      await _salvarPerfilBase(user, email: email, telefone: telefone);

      if (!mounted) return;
      setState(() {
        _salvando = false;
      });

      final confirmou = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Confirme seu e-mail'),
          content: Text(
            'Enviamos um link de verificação para $email. Abra a caixa de entrada e confirme antes de continuar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Já confirmei'),
            ),
          ],
        ),
      );

      if (confirmou != true) {
        await _auth.signOut();
        return;
      }

      await user.reload();
      if (_auth.currentUser?.emailVerified == true) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
          (_) => false,
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('O e-mail ainda não foi confirmado.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao criar conta: ${e.message ?? e.code}')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao criar conta: $e')));
    }
  }

  Future<void> _criarContaComTelefone() async {
    final telefoneFormato = _formatarTelefone(_telefoneController.text);

    if (telefoneFormato.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um telefone válido.')),
      );
      return;
    }

    setState(() {
      _salvando = true;
    });

    try {
      await widget.backupDadosAnonimos();
      await _auth.verifyPhoneNumber(
        phoneNumber: telefoneFormato,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final result = await _auth.signInWithCredential(credential);
            final user = result.user;
            if (user == null) return;
            await widget.restaurarDadosAnonimos();
            await _salvarPerfilBase(
              user,
              email: _emailController.text.trim(),
              telefone: telefoneFormato,
            );
            if (!mounted) return;
            setState(() {
              _salvando = false;
            });
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => HomePage()),
              (_) => false,
            );
          } catch (_) {
            if (!mounted) return;
            setState(() {
              _salvando = false;
            });
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() {
            _salvando = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro na verificação: ${e.message}')),
          );
        },
        codeSent: (String verificationId, int? resendToken) async {
          _verificationId = verificationId;
          final codigo = await _solicitarCodigoSms('Confirmar telefone');
          if (codigo == null || _verificationId == null) {
            if (!mounted) return;
            setState(() {
              _salvando = false;
            });
            return;
          }

          try {
            final credential = PhoneAuthProvider.credential(
              verificationId: _verificationId!,
              smsCode: codigo,
            );
            final result = await _auth.signInWithCredential(credential);
            final user = result.user;
            if (user == null) {
              throw FirebaseAuthException(
                code: 'user-null',
                message: 'Usuário não encontrado após validar telefone.',
              );
            }

            await widget.restaurarDadosAnonimos();
            await _salvarPerfilBase(
              user,
              email: _emailController.text.trim(),
              telefone: telefoneFormato,
            );

            if (!mounted) return;
            setState(() {
              _salvando = false;
            });
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => HomePage()),
              (_) => false,
            );
          } catch (e) {
            if (!mounted) return;
            setState(() {
              _salvando = false;
            });
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Código inválido: $e')));
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao enviar SMS: $e')));
    }
  }

  Future<void> _entrarComGoogle() async {
    if (!mounted) return;
    setState(() {
      _salvando = true;
    });

    await widget.backupDadosAnonimos();
    await signInWithGoogle(
      onSuccess: (user) async {
        if (_nomeController.text.trim().isEmpty &&
            (user.displayName ?? '').trim().isNotEmpty) {
          _nomeController.text = user.displayName!.trim();
        }
        if (_emailController.text.trim().isEmpty &&
            (user.email ?? '').trim().isNotEmpty) {
          _emailController.text = user.email!.trim();
        }

        await widget.restaurarDadosAnonimos();
        await _salvarPerfilBase(
          user,
          email: _emailController.text.trim().isNotEmpty
              ? _emailController.text.trim()
              : (user.email ?? '').trim(),
          telefone: _formatarTelefone(_telefoneController.text),
        );

        if (!mounted) return;
        setState(() {
          _salvando = false;
        });
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
          (_) => false,
        );
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _salvando = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no login com Google: $msg')),
        );
      },
    );

    if (mounted && _salvando) {
      setState(() {
        _salvando = false;
      });
    }
  }

  Future<void> _entrarComApple() async {
    if (!mounted) return;
    setState(() {
      _salvando = true;
    });

    await widget.backupDadosAnonimos();
    await signInWithApple(
      onSuccess: (user) async {
        if (_nomeController.text.trim().isEmpty &&
            (user.displayName ?? '').trim().isNotEmpty) {
          _nomeController.text = user.displayName!.trim();
        }
        if (_emailController.text.trim().isEmpty &&
            (user.email ?? '').trim().isNotEmpty) {
          _emailController.text = user.email!.trim();
        }

        await widget.restaurarDadosAnonimos();
        await _salvarPerfilBase(
          user,
          email: _emailController.text.trim().isNotEmpty
              ? _emailController.text.trim()
              : (user.email ?? '').trim(),
          telefone: _formatarTelefone(_telefoneController.text),
        );

        if (!mounted) return;
        setState(() {
          _salvando = false;
        });
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
          (_) => false,
        );
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _salvando = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no login com Apple: $msg')),
        );
      },
    );

    if (mounted && _salvando) {
      setState(() {
        _salvando = false;
      });
    }
  }

  Future<String?> _solicitarCodigoSms(String titulo) async {
    final codigoController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: codigoController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Código de 6 dígitos'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, codigoController.text),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0B1F3A),
            colorScheme.primary,
            const Color(0xFF0F766E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.25),
            blurRadius: 18,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.rocket_launch_rounded,
            color: Colors.white,
            size: 34,
          ),
          const SizedBox(height: 16),
          const Text(
            'Crie sua conta completa',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Escolha e-mail ou telefone para entrar, preencha seu perfil e mantenha seus dados sincronizados entre dispositivos.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _BadgeTexto(label: 'Google e Apple'),
              _BadgeTexto(label: 'Validação segura'),
              _BadgeTexto(label: 'Perfil completo'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceChip(String label, _CadastroMetodo valor) {
    final selecionado = _metodo == valor;
    return ChoiceChip(
      label: Text(label),
      selected: selecionado,
      onSelected: (_) {
        setState(() {
          _metodo = valor;
        });
      },
    );
  }

  Widget _buildSexoChip(String valor) {
    final selecionado = _sexoSelecionado == valor;
    return ChoiceChip(
      label: Text(valor),
      selected: selecionado,
      onSelected: (_) {
        setState(() {
          _sexoSelecionado = valor;
        });
      },
    );
  }

  Widget _buildAvatarChip(String emoji) {
    final selecionado = _avatarEmoji == emoji;
    return ChoiceChip(
      label: Text(emoji, style: const TextStyle(fontSize: 22)),
      selected: selecionado,
      onSelected: (_) {
        setState(() {
          _avatarEmoji = emoji;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool cadastroPorEmail = _metodo == _CadastroMetodo.email;
    final suportaGoogle =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final suportaApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('Criar conta'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF081B31),
              colorScheme.primary,
              const Color(0xFF0F766E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHero(context),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Contato e acesso',
                        subtitulo:
                            'Escolha o método principal e complete os dados de segurança.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _buildChoiceChip(
                                  'E-mail',
                                  _CadastroMetodo.email,
                                ),
                                _buildChoiceChip(
                                  'Telefone',
                                  _CadastroMetodo.telefone,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: cadastroPorEmail
                                  ? TextInputAction.next
                                  : TextInputAction.next,
                              decoration: _campoFormulario(
                                context,
                                label: 'E-mail',
                                hintText: 'seu@email.com',
                                icon: Icons.email_outlined,
                              ),
                              validator: (value) {
                                final texto = (value ?? '').trim();
                                if (cadastroPorEmail && texto.isEmpty) {
                                  return 'Informe o e-mail para o cadastro.';
                                }
                                if (texto.isNotEmpty && !texto.contains('@')) {
                                  return 'Informe um e-mail válido.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _telefoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: cadastroPorEmail
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              decoration: _campoFormulario(
                                context,
                                label: 'Telefone',
                                hintText: '11 98765-4321',
                                icon: Icons.phone_outlined,
                              ),
                              validator: (value) {
                                final texto = (value ?? '').trim();
                                if (!cadastroPorEmail && texto.isEmpty) {
                                  return 'Informe o telefone para o cadastro.';
                                }
                                if (texto.isNotEmpty &&
                                    _formatarTelefone(texto).isEmpty) {
                                  return 'Informe um telefone válido.';
                                }
                                return null;
                              },
                            ),
                            if (cadastroPorEmail) ...[
                              const SizedBox(height: 12),
                              _PasswordField(
                                controller: _senhaController,
                                labelText: 'Senha',
                                hintText: 'Mínimo de 6 caracteres',
                              ),
                              const SizedBox(height: 12),
                              _PasswordField(
                                controller: _confirmarSenhaController,
                                labelText: 'Confirmar senha',
                                hintText: 'Repita a senha',
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) {
                                  if (!_salvando) {
                                    _criarContaComEmail();
                                  }
                                },
                              ),
                            ] else ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer
                                      .withOpacity(0.45),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.sms_outlined),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Cadastro por telefone usa SMS. A senha não é necessária neste modo.',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Perfil público',
                        subtitulo:
                            'Esses dados ajudam a personalizar medalhas, desafios e notificações.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nomeController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _campoFormulario(
                                context,
                                label: 'Nome',
                                hintText: 'Seu nome de exibição',
                                icon: Icons.person_outline,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _buildSexoChip('Prefiro não informar'),
                                _buildSexoChip('Feminino'),
                                _buildSexoChip('Masculino'),
                                _buildSexoChip('Outro'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _idadeController,
                              keyboardType: TextInputType.number,
                              decoration: _campoFormulario(
                                context,
                                label: 'Idade',
                                hintText: 'Ex.: 29',
                                icon: Icons.cake_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _paisController,
                              decoration: _campoFormulario(
                                context,
                                label: 'País',
                                hintText: 'Brasil',
                                icon: Icons.public_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _estadoController,
                                    decoration: _campoFormulario(
                                      context,
                                      label: 'Estado',
                                      hintText: 'SP',
                                      icon: Icons.map_outlined,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _cidadeController,
                                    decoration: _campoFormulario(
                                      context,
                                      label: 'Cidade',
                                      hintText: 'São Paulo',
                                      icon: Icons.location_city_outlined,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _profissaoController,
                              decoration: _campoFormulario(
                                context,
                                label: 'Profissão',
                                hintText: 'Analista, estudante, autônomo...',
                                icon: Icons.work_outline,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _rendaMediaController,
                              decoration: _campoFormulario(
                                context,
                                label: 'Renda média',
                                hintText: r'Ex.: R$ 3.000',
                                icon: Icons.savings_outlined,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Escolha seu avatar',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: kAvatarEmojis
                                  .map(_buildAvatarChip)
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Acesso rápido',
                        subtitulo:
                            'Use os atalhos compatíveis com a sua plataforma.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!suportaGoogle || !suportaApple)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color.fromRGBO(
                                    13,
                                    71,
                                    161,
                                    0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color.fromRGBO(
                                      13,
                                      71,
                                      161,
                                      0.2,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'No Windows, use e-mail/telefone ou perfis de teste. Google e Apple ficam disponíveis apenas em plataformas compatíveis.',
                                ),
                              ),
                            if (suportaGoogle) ...[
                              ElevatedButton.icon(
                                icon: const Icon(Icons.login),
                                label: const Text('Continuar com Google'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                ),
                                onPressed: _salvando ? null : _entrarComGoogle,
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (suportaApple) ...[
                              ElevatedButton.icon(
                                icon: const Icon(Icons.apple),
                                label: const Text('Continuar com Apple'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _salvando ? null : _entrarComApple,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _salvando
                            ? null
                            : cadastroPorEmail
                            ? _criarContaComEmail
                            : _criarContaComTelefone,
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                cadastroPorEmail
                                    ? Icons.person_add_alt_1
                                    : Icons.phone_android,
                              ),
                        label: Text(
                          _salvando
                              ? 'Criando conta...'
                              : cadastroPorEmail
                              ? 'Criar conta com e-mail'
                              : 'Criar conta com telefone',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeTexto extends StatelessWidget {
  const _BadgeTexto({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  HomePage({
    super.key,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    this.enableInactivityTimeout = false,
  }) : auth = auth ?? FirebaseAuth.instance,
       firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final bool enableInactivityTimeout;

  @override
  State<HomePage> createState() => _HomePageState();
}

String _primeiroTextoNaoVazio(List<Object?> valores) {
  for (final valor in valores) {
    final texto = (valor ?? '').toString().trim();
    if (texto.isNotEmpty) return texto;
  }
  return '';
}

String _normalizarParteIdDocumento(String valor) {
  return valor.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
}

String _idNotificacaoSolicitacaoAprovada({
  required String codigoCompartilhado,
  required String participanteUid,
}) {
  final codigo = _normalizarParteIdDocumento(codigoCompartilhado);
  final participante = _normalizarParteIdDocumento(participanteUid);
  return 'solicitacao_aprovada_${codigo}_$participante';
}

String? _statusCompartilhadoPorTipoNotificacao(String tipo) {
  switch (tipo.trim().toLowerCase()) {
    case 'solicitacao_aprovada':
    case 'entrada_direta_confirmada':
      return 'accepted';
    case 'solicitacao_enviada':
      return 'pending';
    default:
      return null;
  }
}

Future<void> _adicionarCodigosCompartilhadosDasNotificacoes({
  required FirebaseFirestore firestore,
  required String uid,
  required void Function(String codigoCompartilhado, String statusParticipante)
  adicionarCodigoCompartilhado,
}) async {
  final uidLimpo = uid.trim();
  if (uidLimpo.isEmpty) return;

  try {
    final notificacoesSnap = await firestore
        .collection('usuarios')
        .doc(uidLimpo)
        .collection('notificacoes')
        .get();

    for (final notificacaoDoc in notificacoesSnap.docs) {
      final data = notificacaoDoc.data();
      final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
          .toString()
          .trim();
      if (codigoCompartilhado.isEmpty) continue;

      final status = _statusCompartilhadoPorTipoNotificacao(
        (data['tipo'] ?? '').toString(),
      );
      if (status == null) continue;

      adicionarCodigoCompartilhado(codigoCompartilhado, status);
    }
  } catch (_) {}
}

class DesafioResumo {
  const DesafioResumo({
    required this.id,
    required this.nome,
    required this.quantidadeDepositos,
    required this.total,
    required this.isPadrao,
    required this.desafioCompartilhado,
    required this.ownerUid,
    required this.desafioOrigemUid,
    required this.codigoCompartilhado,
    required this.codigoIdentificacao,
    required this.bancoId,
    required this.bancoNome,
    required this.bancoLogoUrl,
    required this.bancoAppUri,
    this.quantidadeParticipantes = 0,
    this.statusParticipante = 'accepted',
  });

  final String id;
  final String nome;
  final int quantidadeDepositos;
  final int total;
  final bool isPadrao;
  final bool desafioCompartilhado;
  final String ownerUid;
  final String desafioOrigemUid;
  final String codigoCompartilhado;
  final String codigoIdentificacao;
  final String bancoId;
  final String bancoNome;
  final String bancoLogoUrl;
  final String bancoAppUri;
  final int quantidadeParticipantes;
  final String statusParticipante; // pending | accepted | rejected

  bool get isPending => statusParticipante == 'pending';
  bool get isRejected => statusParticipante == 'rejected';
  bool get temBancoSelecionado => bancoId.isNotEmpty;

  BankOption? get bancoSelecionado =>
      temBancoSelecionado ? _obterBancoPorId(bancoId) : null;

  factory DesafioResumo.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final quantidade = data['quantidadeDepositos'] ?? 200;
    final listaBruta = List.of(
      data['listaDepositos'] ?? data['depositos'] ?? const <bool>[],
    );
    final lista = List<bool>.from(listaBruta.map((e) => e == true));
    final total = lista.isNotEmpty
        ? lista.where((d) => d).length
        : (data['total'] as num?)?.toInt() ?? 0;
    final bancoFields = _camposBancoDoDocumento(data);
    final isPadrao = data['isPadrao'] == true || doc.id == 'desafio_padrao_200';
    final codigoCompartilhadoBruto = (data['codigoCompartilhado'] ?? '')
        .toString()
        .trim();
    final codigoIdentificacao = _primeiroTextoNaoVazio([
      data['codigoIdentificacao'],
      data['desafioOrigemId'],
      codigoCompartilhadoBruto,
      doc.id,
    ]).toString().trim();
    return DesafioResumo(
      id: doc.id,
      nome: data['nome'] ?? 'Desafio',
      quantidadeDepositos: quantidade,
      total: total,
      isPadrao: isPadrao,
      desafioCompartilhado:
          !isPadrao &&
          (data['desafioCompartilhado'] == true ||
              codigoCompartilhadoBruto.isNotEmpty),
      ownerUid: _primeiroTextoNaoVazio([
        data['desafioOrigemUid'],
        data['ownerUid'],
      ]),
      desafioOrigemUid: _primeiroTextoNaoVazio([
        data['desafioOrigemUid'],
        data['ownerUid'],
      ]),
      codigoCompartilhado: isPadrao ? '' : codigoCompartilhadoBruto,
      codigoIdentificacao: codigoIdentificacao,
      bancoId: bancoFields['bancoId'].toString(),
      bancoNome: bancoFields['bancoNome'].toString(),
      bancoLogoUrl: bancoFields['bancoLogoUrl'].toString(),
      bancoAppUri: bancoFields['bancoAppUri'].toString(),
      quantidadeParticipantes:
          (data['quantidadeParticipantes'] as num?)?.toInt() ?? 0,
      statusParticipante: (data['statusParticipante'] ?? 'accepted').toString(),
    );
  }
}

int _quantidadeDepositosMarcadosNoHistorico(Map<String, dynamic> data) {
  final quantidadeExplicita =
      (data['quantidadeDepositosMarcados'] as num?)?.toInt() ??
      (data['quantidadeIndicesMarcados'] as num?)?.toInt();
  if (quantidadeExplicita != null) {
    return quantidadeExplicita < 0 ? 0 : quantidadeExplicita;
  }

  final marcouIndice = data['marcouIndice'] == true;
  if (!marcouIndice) return 0;

  final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();
  if (tipo == 'distribuicao') {
    final descricao = (data['descricao'] ?? '').toString().trim();
    final match = RegExp(r'^(\d+)').firstMatch(descricao);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '') ?? 1;
    }
  }

  return 1;
}

bool _historicoDepositoPertenceAoUsuario(
  Map<String, dynamic> data,
  String uidUsuario,
) {
  final uidLimpo = uidUsuario.trim();
  if (uidLimpo.isEmpty) return true;

  final uidHistorico = _primeiroTextoNaoVazio([
    data['uid'],
    data['autorUid'],
    data['participanteUid'],
  ]).toString().trim();

  return uidHistorico.isNotEmpty && uidHistorico == uidLimpo;
}

int _quantidadeDepositosMarcadosNoHistoricoDoUsuario(
  Map<String, dynamic> data,
  String uidUsuario,
) {
  if (!_historicoDepositoPertenceAoUsuario(data, uidUsuario)) return 0;
  return _quantidadeDepositosMarcadosNoHistorico(data);
}

String _chaveResumoPerfilDoDesafio(DesafioResumo desafio) {
  final idLimpo = desafio.id.trim();
  final codigoIdentificacao = desafio.codigoIdentificacao.trim();
  final codigoCompartilhado = desafio.codigoCompartilhado.trim();
  final identificador = codigoIdentificacao.isNotEmpty
      ? codigoIdentificacao
      : idLimpo;
  final eCompartilhado =
      desafio.desafioCompartilhado || codigoCompartilhado.isNotEmpty;

  return '${eCompartilhado ? 'shared' : 'local'}:$identificador';
}

bool _desafioEhLocalParaResumo(DesafioResumo desafio) {
  return !desafio.desafioCompartilhado && desafio.codigoCompartilhado.isEmpty;
}

const String _kResumoDepositosFonteDireta = 'contador_direto';

Future<int> _calcularDepositosMarcadosPerfilLegado({
  required FirebaseFirestore firestore,
  required String uid,
}) async {
  final uidLimpo = uid.trim();
  if (uidLimpo.isEmpty) return 0;

  const getOptionsServidor = GetOptions(source: Source.server);
  final desafiosSnap = await firestore
      .collection('usuarios')
      .doc(uidLimpo)
      .collection('desafios')
      .get(getOptionsServidor);

  final desafiosPorChave = <String, List<DesafioResumo>>{};
  for (final doc in desafiosSnap.docs) {
    final desafio = DesafioResumo.fromDoc(doc);
    final chave = _chaveResumoPerfilDoDesafio(desafio);
    desafiosPorChave.putIfAbsent(chave, () => <DesafioResumo>[]).add(desafio);
  }

  var depositosMarcados = 0;
  for (final desafiosDoMesmoGrupo in desafiosPorChave.values) {
    var melhorHistorico = 0;
    var melhorTotalLocal = 0;
    var temDesafioLocal = false;
    var temDesafioCompartilhado = false;

    for (final desafio in desafiosDoMesmoGrupo) {
      if (desafio.desafioCompartilhado ||
          desafio.codigoCompartilhado.trim().isNotEmpty) {
        temDesafioCompartilhado = true;
      }

      final historicoSnap = await firestore
          .collection('usuarios')
          .doc(uidLimpo)
          .collection('desafios')
          .doc(desafio.id)
          .collection('historico_depositos')
          .get(getOptionsServidor);

      final permitirHistoricoSemAutor = _desafioEhLocalParaResumo(desafio);
      final depositosDoDesafio = historicoSnap.docs.fold<int>(0, (
        soma,
        historicoDoc,
      ) {
        final historicoData = historicoDoc.data();
        if (permitirHistoricoSemAutor) {
          return soma + _quantidadeDepositosMarcadosNoHistorico(historicoData);
        }

        return soma +
            _quantidadeDepositosMarcadosNoHistoricoDoUsuario(
              historicoData,
              uidLimpo,
            );
      });

      if (depositosDoDesafio > melhorHistorico) {
        melhorHistorico = depositosDoDesafio;
      }

      if (_desafioEhLocalParaResumo(desafio)) {
        temDesafioLocal = true;
        if (desafio.total > melhorTotalLocal) {
          melhorTotalLocal = desafio.total;
        }
      }
    }

    if (melhorHistorico > 0) {
      depositosMarcados += melhorHistorico;
    } else if (temDesafioLocal) {
      depositosMarcados += melhorTotalLocal;
    }
  }

  return depositosMarcados < 0 ? 0 : depositosMarcados;
}

Future<void> _atualizarResumoDepositosPerfilDireto({
  required FirebaseFirestore firestore,
  required String uid,
  required int quantidadeAdicional,
}) async {
  final uidLimpo = uid.trim();
  if (uidLimpo.isEmpty) return;

  final incremento = quantidadeAdicional < 0 ? 0 : quantidadeAdicional;
  if (incremento == 0) return;
  try {
    final usuarioRef = firestore.collection('usuarios').doc(uidLimpo);
    final usuarioSnap = await usuarioRef.get();
    final dadosUsuario = usuarioSnap.data() ?? <String, dynamic>{};
    final depositosAtuais =
        (dadosUsuario['depositosMarcados'] as num?)?.toInt() ?? 0;
    final novoTotal = depositosAtuais + incremento;

    await usuarioRef.set({
      'depositosMarcados': novoTotal,
      'depositosMarcadosFonte': _kResumoDepositosFonteDireta,
      'nivelMedalha': _nivelMedalhaParaDepositos(novoTotal),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (e) {
    debugPrint(
      'Falha ao atualizar contador de depósitos do usuário $uidLimpo: $e',
    );
  }
}

Future<void> _sincronizarResumoPerfilDoUsuario({
  required FirebaseFirestore firestore,
  required String uid,
}) async {
  final uidLimpo = uid.trim();
  if (uidLimpo.isEmpty) return;
  if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) return;

  try {
    // Aguarda um pouco para garantir que dados remotos foram propagados
    await Future.delayed(const Duration(milliseconds: 200));

    if (kDebugMode) {
      debugPrint('[perfil] iniciando sync do resumo para $uidLimpo');
    }

    final usuarioRef = firestore.collection('usuarios').doc(uidLimpo);
    final usuarioSnap = await usuarioRef.get();
    final dadosUsuario = usuarioSnap.data() ?? <String, dynamic>{};

    final depositosMarcadosAtuais = (dadosUsuario['depositosMarcados'] as num?)
        ?.toInt();
    final fonteAtual = (dadosUsuario['depositosMarcadosFonte'] ?? '')
        .toString()
        .trim();
    final depositosLegados = await _calcularDepositosMarcadosPerfilLegado(
      firestore: firestore,
      uid: uidLimpo,
    );

    final depositosMarcados = fonteAtual == _kResumoDepositosFonteDireta
        ? (depositosMarcadosAtuais ?? 0)
        : (depositosLegados > 0
              ? depositosLegados
              : (depositosMarcadosAtuais ?? 0));

    final nivelMedalha = _nivelMedalhaParaDepositos(depositosMarcados);

    await usuarioRef.set({
      'depositosMarcados': depositosMarcados,
      'depositosMarcadosFonte': _kResumoDepositosFonteDireta,
      'nivelMedalha': nivelMedalha,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (kDebugMode) {
      debugPrint(
        '[perfil] sync concluido: depositos=$depositosMarcados nivel=$nivelMedalha',
      );
    }
  } catch (e) {
    debugPrint('Falha ao sincronizar resumo do perfil $uidLimpo: $e');
  }
}

Future<void> sincronizarResumoPerfilDoUsuario({
  required FirebaseFirestore firestore,
  required String uid,
}) {
  return _sincronizarResumoPerfilDoUsuario(firestore: firestore, uid: uid);
}

bool _desafioPodeSerCompartilhado({
  required bool isPadrao,
  required bool desafioCompartilhado,
  required String ownerUid,
  required String desafioOrigemUid,
  required String userUid,
}) {
  final uidLimpo = userUid.trim();
  if (uidLimpo.isEmpty) return false;
  if (isPadrao || desafioCompartilhado) return false;

  final ownerLimpo = ownerUid.trim();
  final origemLimpa = desafioOrigemUid.trim();
  return ownerLimpo == uidLimpo || origemLimpa == uidLimpo;
}

/// Resultado de um saque de emergência
class ResultadoSaque {
  const ResultadoSaque({
    required this.valorSacadoReais,
    required this.indicesDesmarcados,
    required this.totalDesmarcado,
    required this.mostrarExcedente,
    required this.descricaoExcedente,
  });

  /// Valor sacado em reais (número inteiro)
  final int valorSacadoReais;

  /// Lista de índices (0-based) que foram desmarcados
  final List<int> indicesDesmarcados;

  /// Soma total dos índices desmarcados (em reais)
  final int totalDesmarcado;

  /// Verdadeiro se o saque foi do excedente
  final bool mostrarExcedente;

  /// Descrição de como o excedente foi processado
  final String descricaoExcedente;

  String obterMensagem() {
    String formatoValor(int valor) {
      return 'R\$ ${valor.toString().replaceAll(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), r'$1.')}';
    }

    if (indicesDesmarcados.isEmpty) {
      return 'Você sacou ${formatoValor(valorSacadoReais)}. Nenhum depósito foi desmarcado.';
    }

    final indicesFormatados = indicesDesmarcados
        .map((i) => '${i + 1}')
        .join(', ');
    return 'Você sacou ${formatoValor(valorSacadoReais)}. Foram desmarcados os depósitos: $indicesFormatados (total: ${formatoValor(totalDesmarcado)})';
  }
}

class _DetalheSolicitacaoParticipante {
  const _DetalheSolicitacaoParticipante({
    required this.nomeDesafio,
    required this.participanteNome,
    required this.participanteEmail,
    required this.participanteUid,
    required this.status,
    required this.codigoCompartilhado,
    required this.solicitadoEm,
  });

  final String nomeDesafio;
  final String participanteNome;
  final String participanteEmail;
  final String participanteUid;
  final String status;
  final String codigoCompartilhado;
  final DateTime? solicitadoEm;
}

class _SolicitacaoParticipantePage extends StatefulWidget {
  const _SolicitacaoParticipantePage({
    required this.firestore,
    required this.codigoCompartilhado,
    required this.participanteUid,
    required this.participanteNomeInicial,
    required this.participanteEmailInicial,
    required this.mensagemNotificacao,
    required this.onAprovar,
    required this.onRecusar,
  });

  final FirebaseFirestore firestore;
  final String codigoCompartilhado;
  final String participanteUid;
  final String participanteNomeInicial;
  final String participanteEmailInicial;
  final String mensagemNotificacao;
  final Future<void> Function(String participanteNome) onAprovar;
  final Future<void> Function(String participanteNome) onRecusar;

  @override
  State<_SolicitacaoParticipantePage> createState() =>
      _SolicitacaoParticipantePageState();
}

class _SolicitacaoParticipantePageState
    extends State<_SolicitacaoParticipantePage> {
  late final Future<_DetalheSolicitacaoParticipante> _detalheFuture =
      _carregarDetalhes();
  bool _processando = false;

  @override
  void initState() {
    super.initState();
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'solicitacao_participante',
      titulo: 'Solicitação de entrada',
      mensagem:
          'Nesta tela você vê os dados do participante e decide se aprova ou recusa o acesso ao desafio compartilhado.',
      destaques: const [
        'Confira nome, e-mail, UID e o horário da solicitação antes de decidir.',
        'Aceitar libera a entrada; recusar encerra a solicitação no fluxo compartilhado.',
      ],
    );
  }

  String _textoOuPadrao(Object? valor, String padrao) {
    final texto = (valor ?? '').toString().trim();
    return texto.isNotEmpty ? texto : padrao;
  }

  DateTime? _dataDeFirestore(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }

  String _formatarData(DateTime? data) {
    if (data == null) return 'Não informado';
    final local = data.toLocal();
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(local.day)}/${dois(local.month)}/${local.year} ${dois(local.hour)}:${dois(local.minute)}';
  }

  Widget _buildLinhaInformacao(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecao(
    BuildContext context, {
    required String titulo,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              titulo,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context, String status) {
    final theme = Theme.of(context);
    final statusNormalizado = status.trim().toLowerCase();
    Color cor = theme.colorScheme.primary;
    String label = 'Aguardando';

    if (statusNormalizado == 'accepted') {
      cor = Colors.green;
      label = 'Aprovado';
    } else if (statusNormalizado == 'rejected') {
      cor = Colors.red;
      label = 'Recusado';
    }

    return Chip(
      label: Text(label),
      backgroundColor: cor.withOpacity(0.14),
      labelStyle: TextStyle(color: cor, fontWeight: FontWeight.w700),
      side: BorderSide(color: cor.withOpacity(0.2)),
    );
  }

  Future<_DetalheSolicitacaoParticipante> _carregarDetalhes() async {
    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(widget.codigoCompartilhado);

    final compartilhadoSnap = await compartilhadoRef.get();
    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};

    final participanteSnap = await compartilhadoRef
        .collection('participantes')
        .doc(widget.participanteUid)
        .get();
    final participanteData = participanteSnap.data() ?? <String, dynamic>{};

    final nomeDesafio = _textoOuPadrao(
      compartilhadoData['nome'],
      'Desafio compartilhado',
    );
    final participanteNome = _textoOuPadrao(
      participanteData['nome'],
      widget.participanteNomeInicial,
    );
    final participanteEmail = _textoOuPadrao(
      participanteData['email'],
      widget.participanteEmailInicial,
    );
    final status = _textoOuPadrao(participanteData['status'], 'pending');
    final solicitadoEm = _dataDeFirestore(
      participanteData['requestedAt'] ?? participanteData['updatedAt'],
    );

    return _DetalheSolicitacaoParticipante(
      nomeDesafio: nomeDesafio,
      participanteNome: participanteNome,
      participanteEmail: participanteEmail,
      participanteUid: widget.participanteUid,
      status: status,
      codigoCompartilhado: widget.codigoCompartilhado,
      solicitadoEm: solicitadoEm,
    );
  }

  Future<void> _executarAcao(
    Future<void> Function(String participanteNome) acao,
    String participanteNome,
    bool aprovado,
  ) async {
    if (_processando) return;

    setState(() {
      _processando = true;
    });

    try {
      await acao(participanteNome);
      if (!mounted) return;
      Navigator.of(context).pop(aprovado);
    } catch (erro) {
      if (!mounted) return;
      String mensagemErro = 'Não foi possível processar a solicitação.';
      if (erro is StateError) {
        final texto = erro.message.toString().trim();
        if (texto.isNotEmpty) {
          mensagemErro = texto;
        }
      } else if (erro is FirebaseException &&
          erro.code == 'permission-denied') {
        mensagemErro =
            'Sem permissão para concluir a solicitação neste desafio.';
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagemErro)));
    } finally {
      if (mounted) {
        setState(() {
          _processando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes da solicitação')),
      body: FutureBuilder<_DetalheSolicitacaoParticipante>(
        future: _detalheFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Não foi possível abrir os dados da solicitação.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Voltar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final detalhe = snapshot.data;
          if (detalhe == null) {
            return const Center(
              child: Text('Dados da solicitação não encontrados.'),
            );
          }

          final isPendente = detalhe.status.trim().toLowerCase() == 'pending';

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 0,
                  color: theme.colorScheme.primaryContainer.withOpacity(0.34),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: theme.colorScheme.primary
                              .withOpacity(0.12),
                          child: Icon(
                            Icons.person_search_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                detalhe.participanteNome,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (widget.mensagemNotificacao.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  widget.mensagemNotificacao,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildStatusChip(context, detalhe.status),
                                  Chip(label: Text(detalhe.nomeDesafio)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildSecao(
                  context,
                  titulo: 'Dados do solicitante',
                  children: [
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.person_outline,
                      label: 'Nome',
                      value: detalhe.participanteNome,
                    ),
                    const Divider(height: 1),
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.email_outlined,
                      label: 'E-mail',
                      value: detalhe.participanteEmail,
                    ),
                    const Divider(height: 1),
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.badge_outlined,
                      label: 'UID',
                      value: detalhe.participanteUid,
                    ),
                    const Divider(height: 1),
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.schedule_outlined,
                      label: 'Solicitado em',
                      value: _formatarData(detalhe.solicitadoEm),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSecao(
                  context,
                  titulo: 'Desafio compartilhado',
                  children: [
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.flag_outlined,
                      label: 'Nome',
                      value: detalhe.nomeDesafio,
                    ),
                    const Divider(height: 1),
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.vpn_key_outlined,
                      label: 'Código',
                      value: detalhe.codigoCompartilhado,
                    ),
                    const Divider(height: 1),
                    _buildLinhaInformacao(
                      context,
                      icon: Icons.info_outline,
                      label: 'Status',
                      value: detalhe.status,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (isPendente)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _processando
                              ? null
                              : () => _executarAcao(
                                  widget.onRecusar,
                                  detalhe.participanteNome,
                                  false,
                                ),
                          child: _processando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Recusar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _processando
                              ? null
                              : () => _executarAcao(
                                  widget.onAprovar,
                                  detalhe.participanteNome,
                                  true,
                                ),
                          child: _processando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text('Aceitar'),
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    label: const Text('Fechar'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ResumoCompartilhadoAoVivo {
  const _ResumoCompartilhadoAoVivo({
    required this.total,
    required this.quantidadeDepositos,
    required this.bancoNome,
  });

  final int total;
  final int quantidadeDepositos;
  final String bancoNome;
}

bool _resumoCompartilhadoAoVivoIgual(
  _ResumoCompartilhadoAoVivo? anterior,
  _ResumoCompartilhadoAoVivo novo,
) {
  if (anterior == null) return false;
  return anterior.total == novo.total &&
      anterior.quantidadeDepositos == novo.quantidadeDepositos &&
      anterior.bancoNome == novo.bancoNome;
}

class _HomePageState extends State<HomePage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  static const String desafioPadraoId = 'desafio_padrao_200';
  bool carregando = false;
  String _nomePerfil = '';
  String _emailPerfil = '';
  String _telefonePerfil = '';
  String _fotoPerfilUrl = '';
  final String _avatarEmojiPerfil = '🙂';
  final String _sexoPerfil = '';
  final String _idadePerfil = '';
  final String _paisPerfil = '';
  final String _estadoPerfil = '';
  final String _cidadePerfil = '';
  final String _profissaoPerfil = '';
  final String _rendaMediaPerfil = '';
  int _nivelMedalhaPerfil = 1;
  int _depositosMarcadosPerfil = 0;
  Timer? _tempLoginTimer;
  Timer? _timerBolhaTempo;
  Timer? _timerSincronizarSolicitacoesCriador;
  Future<List<DesafioResumo>>? _desafiosCompartilhadosFuture;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _assinaturaPerfilUsuario;
  final Map<String, _ResumoCompartilhadoAoVivo> _resumosCompartilhadosAoVivo =
      <String, _ResumoCompartilhadoAoVivo>{};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
  _assinaturasResumosCompartilhados =
      <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
  late final ValueNotifier<Duration> _tempoRestanteNotifier;
  late final AnimationController _clockAnimController;
  bool _mostrarBolhaTempo = false;
  bool _jaMostrouBolhaInicial = false;
  bool _encerrandoLoginTemporario = false;
  late final SessionManager _sessionManager;

  String _gerarCodigoCompartilhamento() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(
      6,
      (_) => caracteres[random.nextInt(caracteres.length)],
    ).join();
  }

  String _gerarChaveEntradaDireta() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(
      4,
      (_) => caracteres[random.nextInt(caracteres.length)],
    ).join();
  }

  String _formatarTelefone(String telefone) {
    final limpo = telefone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (limpo.isEmpty) return '';
    if (limpo.startsWith('+55')) return limpo;
    if (limpo.startsWith('55')) return '+$limpo';
    return '+55$limpo';
  }

  _ResumoCompartilhadoAoVivo _resumoCompartilhadoAoVivoDe(
    Map<String, dynamic> data,
  ) {
    final listaBruta = List.of(
      data['listaDepositos'] ?? data['depositos'] ?? const <dynamic>[],
    );
    final listaDepositos = List<bool>.from(
      listaBruta.map((valor) => valor == true),
    );
    final total = listaDepositos.isNotEmpty
        ? listaDepositos.where((deposito) => deposito).length
        : (data['total'] as num?)?.toInt() ?? 0;
    final quantidadeDepositos =
        (data['quantidadeDepositos'] as num?)?.toInt() ?? listaDepositos.length;
    final bancoFields = _camposBancoDoDocumento(data);

    return _ResumoCompartilhadoAoVivo(
      total: total,
      quantidadeDepositos: quantidadeDepositos,
      bancoNome: bancoFields['bancoNome'].toString(),
    );
  }

  Future<void> _atualizarMonitoramentoDesafiosCompartilhados(
    List<DesafioResumo> desafios,
  ) async {
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) {
      for (final assinatura in _assinaturasResumosCompartilhados.values) {
        unawaited(assinatura.cancel());
      }
      _assinaturasResumosCompartilhados.clear();

      final alterou = _resumosCompartilhadosAoVivo.isNotEmpty;
      _resumosCompartilhadosAoVivo.clear();
      if (alterou && mounted) {
        setState(() {});
      }
      return;
    }

    final codigosAtivos = <String>{};
    var alterou = false;

    for (final desafio in desafios) {
      final codigoCompartilhado = desafio.codigoCompartilhado.trim();
      if (codigoCompartilhado.isEmpty) continue;
      codigosAtivos.add(codigoCompartilhado);

      final resumoAtual = _resumosCompartilhadosAoVivo[codigoCompartilhado];
      final resumoNovo = _ResumoCompartilhadoAoVivo(
        total: desafio.total,
        quantidadeDepositos: desafio.quantidadeDepositos,
        bancoNome: desafio.bancoNome,
      );
      if (!_resumoCompartilhadoAoVivoIgual(resumoAtual, resumoNovo)) {
        _resumosCompartilhadosAoVivo[codigoCompartilhado] = resumoNovo;
        alterou = true;
      }

      if (_assinaturasResumosCompartilhados.containsKey(codigoCompartilhado)) {
        continue;
      }

      final assinatura = widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigoCompartilhado)
          .snapshots()
          .listen(
            (snapshot) {
              if (!mounted) return;
              var alterouSnapshot = false;
              if (!snapshot.exists) {
                alterouSnapshot =
                    _resumosCompartilhadosAoVivo.remove(codigoCompartilhado) !=
                    null;
              } else {
                final resumoNovo = _resumoCompartilhadoAoVivoDe(
                  snapshot.data() ?? <String, dynamic>{},
                );
                final resumoAtual =
                    _resumosCompartilhadosAoVivo[codigoCompartilhado];
                if (!_resumoCompartilhadoAoVivoIgual(resumoAtual, resumoNovo)) {
                  _resumosCompartilhadosAoVivo[codigoCompartilhado] =
                      resumoNovo;
                  alterouSnapshot = true;
                }
              }

              if (alterouSnapshot && mounted) {
                setState(() {});
              }
            },
            onError: (_) {
              if (mounted) setState(() {});
            },
          );

      _assinaturasResumosCompartilhados[codigoCompartilhado] = assinatura;
    }

    final codigosParaRemover = _assinaturasResumosCompartilhados.keys
        .where((codigo) => !codigosAtivos.contains(codigo))
        .toList(growable: false);
    for (final codigo in codigosParaRemover) {
      unawaited(_assinaturasResumosCompartilhados.remove(codigo)?.cancel());
      alterou = _resumosCompartilhadosAoVivo.remove(codigo) != null || alterou;
    }

    if (alterou && mounted) {
      setState(() {});
    }
  }

  Future<void> _invalidarCacheResumosCompartilhados() async {
    // Limpa o cache de resumos compartilhados para forçar recarregamento
    _resumosCompartilhadosAoVivo.clear();

    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    // Recarrega os desafios compartilhados FRESHLY para refletir depositos recentes
    try {
      final usuarioAtual = widget.auth.currentUser;
      if (usuarioAtual != null) {
        // Aguarda um pouco para garantir que dados remotos foram propagados
        await Future.delayed(const Duration(milliseconds: 300));

        // Recarrega desafios compartilhados FRESHLY (não usa cache do Future)
        final desafiosCacheados =
            await _carregarDesafiosCompartilhadosVisiveisParaUsuario(
              firestore: widget.firestore,
              uid: usuarioAtual.uid,
              emailAtual: usuarioAtual.email ?? '',
              nomeAtual: usuarioAtual.displayName ?? '',
            );

        if (desafiosCacheados.isNotEmpty) {
          await _atualizarMonitoramentoDesafiosCompartilhados(
            desafiosCacheados,
          );
        }
        if (kDebugMode) {
          debugPrint(
            '[shared-cache] invalidado e recarregado: ${desafiosCacheados.length} desafios',
          );
        }
      }
    } catch (_) {
      // Se falhar ao recarregar, mantém o cache vazio e deixa listeners atualizarem
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _recarregarDesafiosCompartilhadosVisiveis() async {
    final usuarioAtual = widget.auth.currentUser;
    if (usuarioAtual == null) return;

    final future = _carregarDesafiosCompartilhadosVisiveisParaUsuario(
      firestore: widget.firestore,
      uid: usuarioAtual.uid,
      emailAtual: usuarioAtual.email ?? '',
      nomeAtual: usuarioAtual.displayName ?? '',
    );

    if (mounted) {
      setState(() {
        _desafiosCompartilhadosFuture = future;
      });
    } else {
      _desafiosCompartilhadosFuture = future;
    }

    unawaited(future.then(_atualizarMonitoramentoDesafiosCompartilhados));
  }

  Future<void> _recarregarPainelPrincipal() async {
    final usuarioAtual = widget.auth.currentUser;
    if (usuarioAtual == null) {
      await _atualizarContagemLoginTemporario(refreshFromServer: true);
      return;
    }

    await _sincronizarDesafiosCompartilhadosAusentes(usuarioAtual.uid);
    await _sincronizarSolicitacoesPendentesDoCriador(usuarioAtual.uid);
    await _sincronizarStatusParticipanteDesafiosCompartilhados(
      usuarioAtual.uid,
    );
    await _recarregarDesafiosCompartilhadosVisiveis();
    await _sincronizarResumoPerfilDoUsuario(
      firestore: widget.firestore,
      uid: usuarioAtual.uid,
    );
    await _atualizarContagemLoginTemporario(refreshFromServer: true);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tempoRestanteNotifier = ValueNotifier<Duration>(Duration.zero);
    _clockAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
    _sessionManager = SessionManager();
    if (widget.enableInactivityTimeout) {
      _sessionManager.start(_onSessionTimeout);
    }
    final usuarioInicial = widget.auth.currentUser;
    _desafiosCompartilhadosFuture = usuarioInicial == null
        ? Future.value(const <DesafioResumo>[])
        : _carregarDesafiosCompartilhadosVisiveisParaUsuario(
            firestore: widget.firestore,
            uid: usuarioInicial.uid,
            emailAtual: usuarioInicial.email ?? '',
            nomeAtual: usuarioInicial.displayName ?? '',
          );
    unawaited(
      _desafiosCompartilhadosFuture?.then(
            _atualizarMonitoramentoDesafiosCompartilhados,
          ) ??
          Future.value(),
    );
    if (_desafiosCompartilhadosHabilitadosNoDispositivoAtual) {
      unawaited(_iniciarMonitoramentoPerfilUsuario());
    } else {
      unawaited(_carregarPerfilUsuario());
    }
    unawaited(_iniciarContagemLoginTemporario());
    garantirEstruturaDesafios();
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'home',
      titulo: 'Painel principal',
      mensagem:
          'Aqui você acompanha seus desafios, abre notificações e acessa as preferências do app.',
      destaques: const [
        'Crie um novo desafio ou entre por código a partir dos botões centrais.',
        'O sino reúne notificações de aprovação, recusa e movimentações importantes.',
        'O ícone do perfil leva para os dados pessoais e edição da conta.',
      ],
    );
    unawaited(() async {
      final uid = widget.auth.currentUser?.uid ?? '';
      if (uid.isEmpty) return;
      await _sincronizarDesafiosCompartilhadosAusentes(uid);
      await _sincronizarSolicitacoesPendentesDoCriador(uid);
      await _sincronizarStatusParticipanteDesafiosCompartilhados(uid);
      await _recarregarDesafiosCompartilhadosVisiveis();
      await _sincronizarResumoPerfilDoUsuario(
        firestore: widget.firestore,
        uid: uid,
      );
    }());

    _timerSincronizarSolicitacoesCriador?.cancel();
    _timerSincronizarSolicitacoesCriador = Timer.periodic(
      const Duration(seconds: 25),
      (_) {
        final uid = widget.auth.currentUser?.uid ?? '';
        if (uid.isEmpty) return;
        unawaited(_sincronizarDesafiosCompartilhadosAusentes(uid));
        unawaited(_sincronizarSolicitacoesPendentesDoCriador(uid));
        unawaited(_sincronizarStatusParticipanteDesafiosCompartilhados(uid));
      },
    );
  }

  void _mostrarBolhaTempoTemporariamente() {
    if (!mounted) return;
    // Se já está visível, fecha imediatamente ao clicar novamente
    if (_mostrarBolhaTempo) {
      _timerBolhaTempo?.cancel();
      setState(() {
        _mostrarBolhaTempo = false;
      });
      return;
    }
    _timerBolhaTempo?.cancel();
    setState(() {
      _mostrarBolhaTempo = true;
    });
    _timerBolhaTempo = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _mostrarBolhaTempo = false;
      });
    });
  }

  String _formatarTempoRestante(Duration d) {
    final horas = d.inHours.toString().padLeft(2, '0');
    final minutos = (d.inMinutes % 60).toString().padLeft(2, '0');
    final segundos = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$horas:$minutos:$segundos';
  }

  Future<void> _iniciarContagemLoginTemporario() async {
    if (await _perfilTesteEstaAtivo()) {
      _tempoRestanteNotifier.value = Duration.zero;
      _jaMostrouBolhaInicial = false;
      _tempLoginTimer?.cancel();
      return;
    }

    await _atualizarContagemLoginTemporario(refreshFromServer: true);

    _tempLoginTimer?.cancel();
    _tempLoginTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_atualizarContagemLoginTemporario());
    });
  }

  Future<void> _atualizarContagemLoginTemporario({
    bool refreshFromServer = false,
  }) async {
    if (await _perfilTesteEstaAtivo()) {
      if (_tempoRestanteNotifier.value != Duration.zero) {
        _tempoRestanteNotifier.value = Duration.zero;
      }
      _jaMostrouBolhaInicial = false;
      return;
    }

    final user = widget.auth.currentUser;
    if (user == null || !user.isAnonymous) {
      if (_tempoRestanteNotifier.value != Duration.zero) {
        _tempoRestanteNotifier.value = Duration.zero;
      }
      _jaMostrouBolhaInicial = false;
      return;
    }

    final restante = await obterTempoRestanteLoginTemporario(
      refreshFromServer: refreshFromServer,
    );
    if (!mounted) return;

    if (restante <= Duration.zero) {
      _tempoRestanteNotifier.value = Duration.zero;
      await _encerrarLoginTemporarioExpirado();
      return;
    }

    _tempoRestanteNotifier.value = restante;

    if (!_jaMostrouBolhaInicial) {
      _jaMostrouBolhaInicial = true;
      _mostrarBolhaTempoTemporariamente();
    }
  }

  Widget _buildAcaoRelogioTemporario(User? user) {
    if (user == null) return const SizedBox.shrink();

    return ValueListenableBuilder<Duration>(
      valueListenable: _tempoRestanteNotifier,
      builder: (context, restante, _) {
        if (!user.isAnonymous || restante <= Duration.zero) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Tempo do login temporário',
                onPressed: _mostrarBolhaTempoTemporariamente,
                icon: AnimatedBuilder(
                  animation: _clockAnimController,
                  builder: (_, child) {
                    final scale = 0.94 + (_clockAnimController.value * 0.12);
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: const Icon(
                    Icons.schedule_outlined,
                    color: Colors.black87,
                    size: 30,
                  ),
                ),
              ),
              if (_mostrarBolhaTempo)
                Positioned(
                  right: 44,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'Tempo de login teste restante',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatarTempoRestante(restante),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _encerrarLoginTemporarioExpirado() async {
    if (_encerrandoLoginTemporario) return;
    _encerrandoLoginTemporario = true;

    if (await _perfilTesteEstaAtivo()) {
      _encerrandoLoginTemporario = false;
      return;
    }

    final user = widget.auth.currentUser;
    if (user != null && user.isAnonymous) {
      await _encerrarLoginTemporarioComLimpeza(user);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Seu login temporário expirou. Faça login novamente.'),
      ),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (_) => false,
    );
  }

  /// Callback executado quando o timeout de inatividade é atingido
  Future<void> _onSessionTimeout() async {
    if (kDebugMode) {
      print('[HomePage] Finalizando sessão por timeout de inatividade');
    }

    if (!mounted) return;

    // Mostra um snackbar informando ao usuário
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sua sessão expirou por inatividade. Faça login novamente.',
        ),
        duration: Duration(seconds: 3),
      ),
    );

    // Aguarda um pouco para garantir que o snackbar é mostrado
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // Só faz logout automático se NÃO for usuário anônimo
    final user = widget.auth.currentUser;
    if (user != null && !user.isAnonymous) {
      try {
        await widget.auth.signOut();
      } catch (e) {
        if (kDebugMode) {
          print('[HomePage] Erro ao fazer logout: $e');
        }
      }
    }

    // Navega para a página de login
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => WelcomePage()),
      (_) => false,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Quando o app volta do background, reseta o timer de inatividade
      if (kDebugMode) {
        print('[HomePage] App retomado, resetando timer de inatividade');
      }
      _sessionManager.resetOnUserInteraction();
      unawaited(_atualizarContagemLoginTemporario(refreshFromServer: true));
      final uid = widget.auth.currentUser?.uid ?? '';
      if (uid.isNotEmpty) {
        unawaited(_sincronizarSolicitacoesPendentesDoCriador(uid));
        unawaited(_sincronizarStatusParticipanteDesafiosCompartilhados(uid));
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Quando o app entra em background, para o timer
      if (kDebugMode) {
        print('[HomePage] App em background, timer pausado');
      }
      unawaited(
        sincronizarBackupPerfilTesteAnonimo(
          auth: widget.auth,
          firestore: widget.firestore,
        ),
      );
    }
  }

  @override
  void dispose() {
    unawaited(
      sincronizarBackupPerfilTesteAnonimo(
        auth: widget.auth,
        firestore: widget.firestore,
      ),
    );
    WidgetsBinding.instance.removeObserver(this);
    _tempLoginTimer?.cancel();
    _timerBolhaTempo?.cancel();
    _timerSincronizarSolicitacoesCriador?.cancel();
    unawaited(_assinaturaPerfilUsuario?.cancel());
    for (final assinatura in _assinaturasResumosCompartilhados.values) {
      unawaited(assinatura.cancel());
    }
    _assinaturasResumosCompartilhados.clear();
    _resumosCompartilhadosAoVivo.clear();
    _tempoRestanteNotifier.dispose();
    _clockAnimController.dispose();
    // Para o gerenciador de sessão
    _sessionManager.stop();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>> _desafiosRef(String uid) {
    return widget.firestore
        .collection('usuarios')
        .doc(uid)
        .collection('desafios');
  }

  DocumentReference<Map<String, dynamic>> _usuarioDocRef(String uid) {
    return widget.firestore.collection('usuarios').doc(uid);
  }

  Widget _buildAvatarMedalhado({
    required String nome,
    required String fotoPerfilUrl,
    required String avatarEmoji,
    required int nivelMedalha,
    required int depositosMarcados,
    double radius = 18,
    AlignmentGeometry badgeAlignment = Alignment.bottomRight,
    Offset badgeOffset = const Offset(-4, -4),
    double badgeSize = 18.0,
    double badgeFontSize = 10.0,
    double badgeBorderWidth = 1.5,
    VoidCallback? onTapFotoPerfil,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildAvatarMedalha(
          fotoPerfilUrl: fotoPerfilUrl,
          avatarEmoji: avatarEmoji,
          nivelMedalha: nivelMedalha,
          radius: radius,
          badgeAlignment: badgeAlignment,
          badgeOffset: badgeOffset,
          badgeSize: badgeSize,
          badgeFontSize: badgeFontSize,
          badgeBorderWidth: badgeBorderWidth,
          onTapFotoPerfil: onTapFotoPerfil,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$depositosMarcados depósitos',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _aplicarDadosPerfil(Map<String, dynamic> data) {
    final nome = (data['nome'] ?? '').toString().trim();
    final email = (data['email'] ?? '').toString().trim();
    final telefone = (data['telefone'] ?? '').toString().trim();
    final foto = (data['fotoPerfilUrl'] ?? '').toString().trim();
    final nivel = (data['nivelMedalha'] as num?)?.toInt() ?? 1;
    final depositos = (data['depositosMarcados'] as num?)?.toInt() ?? 0;

    if (!mounted) return;
    setState(() {
      _nomePerfil = nome;
      _emailPerfil = email;
      _telefonePerfil = telefone;
      _fotoPerfilUrl = foto;
      _nivelMedalhaPerfil = nivel;
      _depositosMarcadosPerfil = depositos;
    });
  }

  Future<void> _iniciarMonitoramentoPerfilUsuario() async {
    final user = widget.auth.currentUser;
    if (user == null) return;
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) return;

    await _assinaturaPerfilUsuario?.cancel();
    _assinaturaPerfilUsuario = _usuarioDocRef(user.uid).snapshots().listen(
      (snapshot) {
        final data = snapshot.data() ?? <String, dynamic>{};
        if (kDebugMode) {
          debugPrint(
            '[perfil] snapshot recebido: depositos=${data['depositosMarcados']} nivel=${data['nivelMedalha']}',
          );
        }
        _aplicarDadosPerfil(data);
      },
      onError: (erro) {
        if (kDebugMode) {
          debugPrint('[perfil] erro no listener: $erro');
        }
      },
    );
  }

  Widget _buildAvisoLoginTemporario(User? user) {
    if (user == null) return const SizedBox.shrink();

    return ValueListenableBuilder<Duration>(
      valueListenable: _tempoRestanteNotifier,
      builder: (context, restante, _) {
        if (!user.isAnonymous || restante <= Duration.zero) {
          return const SizedBox.shrink();
        }

        final colorScheme = Theme.of(context).colorScheme;
        final foreground = colorScheme.onTertiaryContainer;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _mostrarBolhaTempoTemporariamente,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: colorScheme.tertiary.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_outlined, color: colorScheme.tertiary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Login temporário expira em',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: foreground,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatarTempoRestante(restante),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: foreground,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.touch_app_outlined,
                      size: 18,
                      color: foreground.withOpacity(0.72),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _abrirPerfilUsuario() async {
    if (widget.auth.currentUser == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PerfilUsuarioPage(
          auth: widget.auth,
          firestore: widget.firestore,
          abrirEditarPerfil: _abrirEditarPerfil,
        ),
      ),
    );
  }

  bool _cameraSuportadaNoDispositivoAtual() {
    if (kIsWeb) return false;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      default:
        return false;
    }
  }

  String _detectarContentTypeImagem(Uint8List bytes) {
    return _contentTypeImagemPorBytes(bytes);
  }

  String _extensaoImagemPorContentType(String contentType) {
    switch (contentType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/heic':
        return 'heic';
      case 'image/jpeg':
      default:
        return 'jpg';
    }
  }

  Future<Uint8List?> _selecionarImagemProcessada(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 95,
    );

    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) return null;

    final original = img.decodeImage(bytes);
    if (original == null) {
      return bytes;
    }

    // Mantém padrão visual: foto quadrada e tamanho consistente com os ícones.
    final quadrada = img.copyResizeCropSquare(original, size: 256);
    final jpg = img.encodeJpg(quadrada, quality: 82);
    return Uint8List.fromList(jpg);
  }

  Future<String?> _uploadFotoPerfil(Uint8List bytes) async {
    final user = widget.auth.currentUser;
    if (user == null) return null;

    final contentType = _detectarContentTypeImagem(bytes);
    if (user.isAnonymous && await _perfilTesteEstaAtivo()) {
      return _fotoPerfilDataUri(bytes, contentType);
    }

    final extensao = _extensaoImagemPorContentType(contentType);
    final fotoFallbackDataUri = _fotoPerfilDataUri(bytes, contentType);

    final ref = FirebaseStorage.instance
        .ref()
        .child('perfil_fotos')
        .child('${user.uid}.$extensao');

    for (var tentativa = 1; tentativa <= 3; tentativa++) {
      try {
        await ref
            .putData(bytes, SettableMetadata(contentType: contentType))
            .timeout(const Duration(seconds: 45));
        return await ref.getDownloadURL().timeout(const Duration(seconds: 45));
      } catch (e) {
        if (tentativa >= 3) {
          debugPrint(
            'Falha ao enviar foto de perfil, usando fallback local: $e',
          );
          return fotoFallbackDataUri;
        }

        await Future<void>.delayed(Duration(milliseconds: 450 * tentativa));
      }
    }

    return fotoFallbackDataUri;
  }

  Future<ImageSource?> _escolherOrigemImagem() async {
    final cameraDisponivel = _cameraSuportadaNoDispositivoAtual();

    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Selecionar da galeria'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            if (cameraDisponivel)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Usar câmera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            if (!cameraDisponivel)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('A camera nao esta disponivel neste dispositivo.'),
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> _solicitarCodigoSMS(String titulo) async {
    final codigoController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: codigoController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Código de 6 dígitos'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, codigoController.text),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Future<bool> _validarAlteracoesPorTelefone(String telefone) async {
    final telefoneFmt = _formatarTelefone(telefone);
    if (telefoneFmt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe um telefone válido para validar.'),
        ),
      );
      return false;
    }

    try {
      final completer = Completer<bool>();
      String? verificationId;

      await widget.auth.verifyPhoneNumber(
        phoneNumber: telefoneFmt,
        verificationCompleted: (credential) async {
          try {
            await widget.auth.signInWithCredential(credential);
            if (!completer.isCompleted) completer.complete(true);
          } catch (_) {
            if (!completer.isCompleted) completer.complete(false);
          }
        },
        verificationFailed: (_) {
          if (!completer.isCompleted) completer.complete(false);
        },
        codeSent: (verificationIdValue, _) async {
          verificationId = verificationIdValue;
          final codigo = await _solicitarCodigoSMS('Validar alterações');
          if (codigo == null || verificationId == null) {
            if (!completer.isCompleted) completer.complete(false);
            return;
          }

          try {
            final credential = PhoneAuthProvider.credential(
              verificationId: verificationId!,
              smsCode: codigo,
            );
            await widget.auth.signInWithCredential(credential);
            if (!completer.isCompleted) completer.complete(true);
          } catch (_) {
            if (!completer.isCompleted) completer.complete(false);
          }
        },
        codeAutoRetrievalTimeout: (verificationIdValue) {
          verificationId = verificationIdValue;
        },
      );

      return await completer.future;
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível validar por telefone.')),
      );
      return false;
    }
  }

  Future<bool> _validarAlteracoesPorEmail() async {
    final user = widget.auth.currentUser;
    if (user == null || (user.email ?? '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A conta atual não possui e-mail para validar.'),
        ),
      );
      return false;
    }

    try {
      await user.sendEmailVerification();
    } catch (_) {}

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Validar por e-mail'),
        content: Text(
          'Enviamos um e-mail de verificação para ${user.email}. Abra a mensagem e confirme para continuar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Já verifiquei'),
          ),
        ],
      ),
    );

    if (confirmou != true) return false;

    return true;
  }

  Future<String?> _escolherAvatarEmojiPerfil(String avatarAtual) async {
    return showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Escolha um avatar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kAvatarEmojis.map((emoji) {
                  final selecionado = emoji == avatarAtual;
                  return ChoiceChip(
                    selected: selecionado,
                    label: Text(emoji, style: const TextStyle(fontSize: 22)),
                    onSelected: (_) => Navigator.pop(context, emoji),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirEditarPerfil() async {
    final salvo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _EditarPerfilPage(
          auth: widget.auth,
          firestore: widget.firestore,
          nomeInicial: _nomePerfil,
          emailInicial: _emailPerfil,
          telefoneInicial: _telefonePerfil,
          fotoPerfilUrlInicial: _fotoPerfilUrl,
          avatarEmojiInicial: _avatarEmojiPerfil,
          sexoInicial: _sexoPerfil,
          idadeInicial: _idadePerfil,
          paisInicial: _paisPerfil,
          estadoInicial: _estadoPerfil,
          cidadeInicial: _cidadePerfil,
          profissaoInicial: _profissaoPerfil,
          rendaMediaInicial: _rendaMediaPerfil,
          nivelMedalhaInicial: _nivelMedalhaPerfil,
          depositosMarcadosInicial: _depositosMarcadosPerfil,
          escolherOrigemImagem: _escolherOrigemImagem,
          selecionarImagemProcessada: _selecionarImagemProcessada,
          uploadFotoPerfil: _uploadFotoPerfil,
          validarAlteracoesPorEmail: _validarAlteracoesPorEmail,
          validarAlteracoesPorTelefone: _validarAlteracoesPorTelefone,
          escolherAvatarEmojiPerfil: _escolherAvatarEmojiPerfil,
        ),
      ),
    );

    if (salvo == true && mounted) {
      await _carregarPerfilUsuario();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso.')),
      );
    }
  }

  Future<void> _carregarPerfilUsuario() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    Map<String, dynamic> data = <String, dynamic>{};
    try {
      final getOptions = _desafiosCompartilhadosHabilitadosNoDispositivoAtual
          ? const GetOptions(source: Source.cache)
          : const GetOptions(source: Source.server);
      final userDoc = await _usuarioDocRef(user.uid).get(getOptions);
      data = userDoc.data() ?? <String, dynamic>{};
    } catch (_) {
      data = <String, dynamic>{};
    }

    if (kDebugMode) {
      debugPrint(
        '[perfil] carga manual: depositos=${data['depositosMarcados']} nivel=${data['nivelMedalha']}',
      );
    }

    _aplicarDadosPerfil({
      ...data,
      'nome': data['nome'] ?? user.displayName ?? '',
      'email': data['email'] ?? user.email ?? '',
    });
  }

  Future<void> _abrirPreferencias() async {
    final opcao = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Editar perfil'),
              onTap: () {
                Navigator.pop(context, 'perfil');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notificações'),
              onTap: () {
                Navigator.pop(context, 'notificacoes');
              },
            ),
          ],
        ),
      ),
    );

    if (opcao == 'perfil') {
      await _abrirEditarPerfil();
    } else if (opcao == 'notificacoes') {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationSettingsPage(),
        ),
      );
    }
  }

  /*
  Future<void> _abrirPainelParticipantesCompartilhados() async {
    final doc = _desafioDoc;
    if (doc == null) return;

    final snapshot = await doc.get();
    if (!snapshot.exists) return;

    final dados = snapshot.data() ?? <String, dynamic>{};
    final codigoCompartilhado = (dados['codigoCompartilhado'] ?? '').toString();
    if (codigoCompartilhado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este desafio ainda não está compartilhado.'),
        ),
      );
      return;
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados do desafio compartilhado não encontrados.'),
        ),
      );
      return;
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final userUid = widget.auth.currentUser?.uid ?? '';
    final ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
      dados['desafioOrigemUid'],
      dados['ownerUid'],
    ]);
    final isCriador = userUid.isNotEmpty && userUid == ownerUid;
    final nomeDesafioPainel =
        (compartilhadoData['nome'] ?? dados['nome'] ?? 'Desafio compartilhado')
            .toString()
            .trim();

    var nomeCriador = (compartilhadoData['ownerNome'] ?? '').toString().trim();
    if (nomeCriador.isEmpty && ownerUid.isNotEmpty) {
      nomeCriador = await _obterNomeUsuarioParaExibicao(ownerUid);
      if (nomeCriador.isNotEmpty && nomeCriador != 'Participante') {
        await compartilhadoRef.set({
          'ownerNome': nomeCriador,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }

    Future<List<Map<String, dynamic>>> carregarParticipantes() async {
      final participantesSnap = await compartilhadoRef
          .collection('participantes')
          .get();

      final lista = participantesSnap.docs
          .map((participanteDoc) {
            final data = participanteDoc.data();
            final uid = _primeiroTextoNaoVazio([
              data['uid'],
              data['participanteUid'],
              participanteDoc.id,
            ]).trim();
            final nome = (data['nome'] ?? '').toString().trim();
            final email = (data['email'] ?? '').toString().trim();
            final status = (data['status'] ?? '').toString().trim();
            return <String, dynamic>{
              'uid': uid,
              'nome': nome,
              'email': email,
              'status': status,
            };
          })
          .where((participante) {
            if (isCriador) return true;
            return (participante['status'] ?? '').toString() == 'accepted';
          })
          .toList();

      lista.sort((a, b) {
        int rank(String status) {
          switch (status) {
            case 'pending':
              return 0;
            case 'accepted':
              return 1;
            case 'rejected':
              return 2;
            default:
              return 3;
          }
        }

        final statusA = (a['status'] ?? '').toString();
        final statusB = (b['status'] ?? '').toString();
        final rankCompare = rank(statusA).compareTo(rank(statusB));
        if (rankCompare != 0) return rankCompare;

        final nomeA = (a['nome'] ?? '').toString().toLowerCase();
        final nomeB = (b['nome'] ?? '').toString().toLowerCase();
        return nomeA.compareTo(nomeB);
      });

      return lista;
    }

    var participantes = await carregarParticipantes();

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> recarregarParticipantes() async {
              final listaAtualizada = await carregarParticipantes();
              if (!mounted) return;
              setSheetState(() {
                participantes = listaAtualizada;
              });
            }

            return SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.72,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text(
                      'Criador e participantes',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Desafio: $nomeDesafioPainel\nCriador: ${nomeCriador.isEmpty ? 'Participante' : nomeCriador}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  if (isCriador)
                    CodigoCompartilhamentoTile(codigo: codigoCompartilhado),
                  if (userUid.isNotEmpty && userUid != ownerUid)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(
                              sheetContext,
                            ).colorScheme.error,
                          ),
                          onPressed: () async {
                            final saiu = await _removerParticipanteDoDesafioCompartilhado(
                              codigoCompartilhado: codigoCompartilhado,
                              nomeDesafio: nomeDesafioPainel,
                              ownerUid: ownerUid,
                              participanteUid: userUid,
                              participanteNome:
                                  await _obterNomeUsuarioParaExibicao(userUid),
                              isSelf: true,
                            );

                            if (!saiu || !mounted) return;
                          },
                          icon: const Icon(Icons.logout),
                          label: const Text('Sair do desafio'),
                        ),
                      ),
                    ),
                  const Divider(height: 1),
                  Expanded(
                    child: participantes.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Nenhum participante encontrado.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                            itemCount: participantes.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (itemContext, index) {
                              final participante = participantes[index];
                              final participanteUid =
                                  (participante['uid'] ?? '').toString();
                              final nome =
                                  (participante['nome'] ?? '').toString().trim();
                              final email =
                                  (participante['email'] ?? '').toString().trim();
                              final status =
                                  (participante['status'] ?? '').toString().trim();
                              final statusColor = _corStatusParticipante(status);
                              final podeAprovar = isCriador && status == 'pending';
                              final podeExcluir =
                                  isCriador && participanteUid != ownerUid;

                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: statusColor.withOpacity(0.15),
                                    child: Text(
                                        nome.isNotEmpty
                                          ? nome.substring(0, 1).toUpperCase()
                                          : 'P',
                                      style: TextStyle(color: statusColor),
                                    ),
                                  ),
                                  title: Text(
                                    nome.isNotEmpty ? nome : 'Participante',
                                  ),
                                  subtitle: Text(
                                    [
                                      if (email.isNotEmpty) email,
                                      'Status: ${_rotuloStatusParticipante(status)}',
                                    ].join('\n'),
                                  ),
                                  isThreeLine: email.isNotEmpty,
                                  trailing: Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      Chip(
                                        label: Text(
                                          _rotuloStatusParticipante(status),
                                        ),
                                        backgroundColor:
                                            statusColor.withOpacity(0.14),
                                        labelStyle: TextStyle(
                                          color: statusColor,
                                        ),
                                      ),
                                      if (podeAprovar)
                                        IconButton(
                                          tooltip: 'Recusar solicitação',
                                          icon: const Icon(Icons.cancel_outlined),
                                          color: Theme.of(
                                            sheetContext,
                                          ).colorScheme.error,
                                          onPressed: () async {
                                            try {
                                              await _recusarSolicitacaoParticipante(
                                                codigoCompartilhado:
                                                    codigoCompartilhado,
                                                participanteUid:
                                                    participanteUid,
                                                participanteNome: nome.isNotEmpty
                                                    ? nome
                                                    : 'Participante',
                                              );
                                              if (!mounted) return;
                                              await recarregarParticipantes();
                                            } catch (_) {
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Não foi possível recusar a solicitação.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      if (podeAprovar)
                                        IconButton(
                                          tooltip: 'Aceitar solicitação',
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                          ),
                                          color: Colors.green,
                                          onPressed: () async {
                                            try {
                                              await _aprovarSolicitacaoParticipante(
                                                codigoCompartilhado:
                                                    codigoCompartilhado,
                                                participanteUid:
                                                    participanteUid,
                                                participanteNome: nome.isNotEmpty
                                                    ? nome
                                                    : 'Participante',
                                                participanteEmail: email,
                                              );
                                              if (!mounted) return;
                                              await recarregarParticipantes();
                                            } catch (_) {
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Não foi possível aprovar a solicitação.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      if (podeExcluir)
                                        IconButton(
                                          tooltip: 'Excluir do desafio',
                                          icon: const Icon(
                                            Icons.person_remove_alt_1,
                                          ),
                                          color: Theme.of(
                                            sheetContext,
                                          ).colorScheme.error,
                                          onPressed: () async {
                                            final removido =
                                                await _removerParticipanteDoDesafioCompartilhado(
                                              codigoCompartilhado:
                                                  codigoCompartilhado,
                                              nomeDesafio: nomeDesafioPainel,
                                              ownerUid: ownerUid,
                                              participanteUid:
                                                  participanteUid,
                                              participanteNome: nome.isNotEmpty
                                                  ? nome
                                                  : 'Participante',
                                              isSelf: false,
                                            );

                                            if (!removido || !mounted) return;
                                            await recarregarParticipantes();
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
*/

  Stream<int> _contadorNotificacoesNaoLidas(String uid) {
    if (uid.isEmpty) {
      return Stream<int>.value(0);
    }
    return _usuarioDocRef(uid)
        .collection('notificacoes')
        .where('lida', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> _sincronizarSolicitacoesPendentesDoCriador(String uid) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) return;

    try {
      final desafiosLocais = await _desafiosRef(uidLimpo).get();

      if (desafiosLocais.docs.isEmpty) return;

      final notificacoesExistentes = await _usuarioDocRef(
        uidLimpo,
      ).collection('notificacoes').get();
      final chavesPendentesNotificadas = <String>{};
      final notificacaoEscolhidaPorChave =
          <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
      final notificacoesDuplicadas =
          <DocumentReference<Map<String, dynamic>>>[];

      int createdAtMillis(Map<String, dynamic> data) {
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) return createdAt.millisecondsSinceEpoch;
        return 0;
      }

      bool candidataEhMelhor({
        required Map<String, dynamic> atual,
        required Map<String, dynamic> candidata,
      }) {
        final atualLida = atual['lida'] == true;
        final candidataLida = candidata['lida'] == true;
        if (atualLida != candidataLida) {
          return atualLida && !candidataLida;
        }
        return createdAtMillis(candidata) > createdAtMillis(atual);
      }

      for (final notificacao in notificacoesExistentes.docs) {
        final data = notificacao.data();
        final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();
        if (tipo != 'novo_participante') continue;

        final codigo = (data['codigoCompartilhado'] ?? '').toString().trim();
        final participanteUid = (data['participanteUid'] ?? '')
            .toString()
            .trim();
        if (codigo.isEmpty || participanteUid.isEmpty) continue;

        final chave = '$codigo|$participanteUid';
        final escolhida = notificacaoEscolhidaPorChave[chave];
        if (escolhida == null) {
          notificacaoEscolhidaPorChave[chave] = notificacao;
          continue;
        }

        final dataEscolhida = escolhida.data();
        if (candidataEhMelhor(atual: dataEscolhida, candidata: data)) {
          notificacoesDuplicadas.add(escolhida.reference);
          notificacaoEscolhidaPorChave[chave] = notificacao;
        } else {
          notificacoesDuplicadas.add(notificacao.reference);
        }
      }

      if (notificacoesDuplicadas.isNotEmpty) {
        final batch = widget.firestore.batch();
        for (final referencia in notificacoesDuplicadas) {
          batch.delete(referencia);
        }
        await batch.commit();
      }

      chavesPendentesNotificadas.addAll(notificacaoEscolhidaPorChave.keys);

      for (final desafioDoc in desafiosLocais.docs) {
        final desafioData = desafioDoc.data();
        final codigoCompartilhado = (desafioData['codigoCompartilhado'] ?? '')
            .toString()
            .trim();
        if (codigoCompartilhado.isEmpty) continue;

        final ownerLocal = _primeiroTextoNaoVazio([
          desafioData['desafioOrigemUid'],
          desafioData['ownerUid'],
        ]);
        final ehCriadorLocal = ownerLocal.isNotEmpty && ownerLocal == uidLimpo;

        final compartilhadoRef = widget.firestore
            .collection('desafios_compartilhados')
            .doc(codigoCompartilhado);
        final compartilhadoSnap = await compartilhadoRef.get();
        if (!compartilhadoSnap.exists) continue;

        final compartilhadoData =
            compartilhadoSnap.data() ?? <String, dynamic>{};
        final ownerRemoto = _primeiroTextoNaoVazio([
          compartilhadoData['desafioOrigemUid'],
          compartilhadoData['ownerUid'],
        ]);
        final ehCriadorRemoto =
            ownerRemoto.isNotEmpty && ownerRemoto == uidLimpo;

        final criadorConfirmado = ehCriadorRemoto || ehCriadorLocal;
        if (!criadorConfirmado) continue;

        final nomeDesafio =
            (compartilhadoData['nome'] ??
                    desafioData['nome'] ??
                    'Desafio compartilhado')
                .toString();

        final pendentesSnap = await compartilhadoRef
            .collection('participantes')
            .where('status', isEqualTo: 'pending')
            .get();

        for (final participanteDoc in pendentesSnap.docs) {
          final participanteData = participanteDoc.data();
          final participanteUid = _primeiroTextoNaoVazio([
            participanteData['uid'],
            participanteData['participanteUid'],
            participanteDoc.id,
          ]).toString().trim();
          if (participanteUid.isEmpty || participanteUid == uidLimpo) continue;

          final chave = '$codigoCompartilhado|$participanteUid';
          if (chavesPendentesNotificadas.contains(chave)) continue;

          final participanteNome = (participanteData['nome'] ?? 'Participante')
              .toString()
              .trim();
          final participanteEmail = (participanteData['email'] ?? '')
              .toString()
              .trim();

          await _notificarUsuario(
            uid: uidLimpo,
            titulo: 'Novo participante',
            mensagem:
                '${participanteNome.isEmpty ? 'Participante' : participanteNome} solicitou ingresso no desafio "$nomeDesafio".',
            tipo: 'novo_participante',
            extras: {
              'codigoCompartilhado': codigoCompartilhado,
              'participanteUid': participanteUid,
              'participanteNome': participanteNome,
              'participanteEmail': participanteEmail,
            },
          );
          chavesPendentesNotificadas.add(chave);
        }
      }
    } catch (erro) {
      if (kDebugMode) {
        debugPrint(
          'Falha ao sincronizar solicitações pendentes do criador: $erro',
        );
      }
    }
  }

  Future<void> _sincronizarStatusParticipanteDesafiosCompartilhados(
    String uid,
  ) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) return;

    try {
      final desafiosSnap = await _desafiosRef(
        uidLimpo,
      ).where('desafioCompartilhado', isEqualTo: true).get();

      if (desafiosSnap.docs.isEmpty) return;

      final userAtual = widget.auth.currentUser;
      final emailAtual = (userAtual?.email ?? '').trim();
      final nomeAtual = (userAtual?.displayName ?? '').trim();

      for (final desafioDoc in desafiosSnap.docs) {
        final data = desafioDoc.data();
        final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
            .toString()
            .trim();
        if (codigoCompartilhado.isEmpty) continue;

        final ownerUid = _primeiroTextoNaoVazio([
          data['desafioOrigemUid'],
          data['ownerUid'],
        ]);
        final statusLocal = (data['statusParticipante'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

        if (ownerUid.isNotEmpty && ownerUid == uidLimpo) {
          if (statusLocal != 'accepted') {
            await desafioDoc.reference.set({
              'statusParticipante': 'accepted',
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
          continue;
        }

        final statusResolvido = await _obterStatusParticipanteCompartilhado(
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: uidLimpo,
          fallbackStatus: statusLocal,
          participanteEmail: emailAtual,
          participanteNome: nomeAtual,
          statusQuandoAusente: 'pending',
        );

        if (statusResolvido.isEmpty || statusResolvido == statusLocal) {
          continue;
        }

        await desafioDoc.reference.set({
          'statusParticipante': statusResolvido,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (erro) {
      if (kDebugMode) {
        debugPrint(
          'Falha ao sincronizar status de desafios compartilhados do participante: $erro',
        );
      }
    }
  }

  Future<void> _sincronizarDesafiosCompartilhadosAusentes(String uid) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) return;

    int inteiroOuPadrao(dynamic valor, {int padrao = 0}) {
      if (valor is num) return valor.toInt();
      return int.tryParse(valor?.toString() ?? '') ?? padrao;
    }

    List<bool> listaBooleana(dynamic valor, int tamanhoPadrao) {
      if (valor is List) {
        return valor.map((item) => item == true).toList(growable: false);
      }
      return List<bool>.filled(tamanhoPadrao, false);
    }

    try {
      final userAtual = widget.auth.currentUser;
      final emailAtual = (userAtual?.email ?? '').trim();
      final nomeAtual = (userAtual?.displayName ?? '').trim();
      final emailNormalizado = emailAtual.toLowerCase();
      final nomeNormalizado = nomeAtual.toLowerCase();

      final desafiosLocaisSnap = await _desafiosRef(
        uidLimpo,
      ).where('desafioCompartilhado', isEqualTo: true).get();

      final dadosLocaisPorCodigo = <String, Map<String, dynamic>>{};
      final referenciasLocaisPorCodigo =
          <String, DocumentReference<Map<String, dynamic>>>{};

      for (final desafioDoc in desafiosLocaisSnap.docs) {
        final codigoCompartilhado =
            (desafioDoc.data()['codigoCompartilhado'] ?? '').toString().trim();
        if (codigoCompartilhado.isEmpty) continue;
        referenciasLocaisPorCodigo.putIfAbsent(
          codigoCompartilhado,
          () => desafioDoc.reference,
        );
        dadosLocaisPorCodigo.putIfAbsent(
          codigoCompartilhado,
          () => desafioDoc.data(),
        );
      }

      Future<QuerySnapshot<Map<String, dynamic>>?> consultarParticipantes(
        Future<QuerySnapshot<Map<String, dynamic>>> future,
      ) async {
        try {
          return await future;
        } catch (_) {
          return null;
        }
      }

      final consultasParticipantes =
          <Future<QuerySnapshot<Map<String, dynamic>>?>>[
            consultarParticipantes(
              widget.firestore
                  .collectionGroup('participantes')
                  .where('uid', isEqualTo: uidLimpo)
                  .get(),
            ),
            consultarParticipantes(
              widget.firestore
                  .collectionGroup('participantes')
                  .where('participanteUid', isEqualTo: uidLimpo)
                  .get(),
            ),
          ];

      if (emailAtual.isNotEmpty) {
        consultasParticipantes.add(
          consultarParticipantes(
            widget.firestore
                .collectionGroup('participantes')
                .where('email', isEqualTo: emailAtual)
                .get(),
          ),
        );

        if (emailNormalizado.isNotEmpty && emailNormalizado != emailAtual) {
          consultasParticipantes.add(
            consultarParticipantes(
              widget.firestore
                  .collectionGroup('participantes')
                  .where('email', isEqualTo: emailNormalizado)
                  .get(),
            ),
          );
        }
      }

      if (nomeAtual.isNotEmpty) {
        consultasParticipantes.add(
          consultarParticipantes(
            widget.firestore
                .collectionGroup('participantes')
                .where('nome', isEqualTo: nomeAtual)
                .get(),
          ),
        );

        if (nomeNormalizado.isNotEmpty && nomeNormalizado != nomeAtual) {
          consultasParticipantes.add(
            consultarParticipantes(
              widget.firestore
                  .collectionGroup('participantes')
                  .where('nome', isEqualTo: nomeNormalizado)
                  .get(),
            ),
          );
        }
      }

      final participacoesSnapshots = await Future.wait(consultasParticipantes);
      final participacoesPorDocumento =
          <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
      for (final snapshot in participacoesSnapshots) {
        if (snapshot == null) continue;
        for (final doc in snapshot.docs) {
          participacoesPorDocumento.putIfAbsent(doc.reference.path, () => doc);
        }
      }

      for (final participanteDoc in participacoesPorDocumento.values) {
        final compartilhadoRef = participanteDoc.reference.parent.parent;
        if (compartilhadoRef == null) continue;

        final codigoCompartilhado = compartilhadoRef.id.trim();
        if (codigoCompartilhado.isEmpty) continue;

        final compartilhadoSnap = await compartilhadoRef.get();
        if (!compartilhadoSnap.exists) continue;

        final compartilhadoData =
            compartilhadoSnap.data() ?? <String, dynamic>{};
        final participanteData = participanteDoc.data();
        final statusLocal = _primeiroTextoNaoVazio([
          participanteData['status'],
          participanteData['statusParticipante'],
        ]).toString().trim().toLowerCase();
        final statusResolvido = await _obterStatusParticipanteCompartilhado(
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: uidLimpo,
          fallbackStatus: statusLocal,
          participanteEmail: (participanteData['email'] ?? emailAtual)
              .toString()
              .trim(),
          participanteNome: (participanteData['nome'] ?? nomeAtual)
              .toString()
              .trim(),
          statusQuandoAusente: statusLocal.isEmpty ? 'pending' : statusLocal,
        );

        final referenciaLocal =
            referenciasLocaisPorCodigo[codigoCompartilhado] ??
            _desafiosRef(uidLimpo).doc();

        final camposBanco = <String, dynamic>{};
        for (final campo in [
          'bancoId',
          'bancoNome',
          'bancoLogoUrl',
          'bancoAppUri',
          'bancoFallbackUrl',
        ]) {
          final valor = compartilhadoData[campo] ?? participanteData[campo];
          if (valor != null) camposBanco[campo] = valor;
        }

        final dadosLocais = dadosLocaisPorCodigo[codigoCompartilhado];
        final mergeLocal = mergeSharedChallengeDeposits(
          quantidadeLocal: inteiroOuPadrao(
            dadosLocais?['quantidadeDepositos'] ??
                participanteData['quantidadeDepositos'],
          ),
          listaLocal: List<bool>.from(
            List.of(
              dadosLocais?['listaDepositos'] ??
                  dadosLocais?['depositos'] ??
                  participanteData['listaDepositos'] ??
                  participanteData['depositos'] ??
                  const <dynamic>[],
            ).map((item) => item == true),
          ),
        );
        final mergeFinal = mergeSharedChallengeDeposits(
          quantidadeLocal: mergeLocal.quantidadeDepositos,
          listaLocal: mergeLocal.listaDepositos,
          quantidadeRemota: inteiroOuPadrao(
            compartilhadoData['quantidadeDepositos'] ??
                participanteData['quantidadeDepositos'],
          ),
          listaRemotaRaw: List.of(
            compartilhadoData['listaDepositos'] ??
                compartilhadoData['depositos'] ??
                const <dynamic>[],
          ),
        );

        final dadosLocal = <String, dynamic>{
          'nome':
              (compartilhadoData['nome'] ??
                      participanteData['nome'] ??
                      'Desafio compartilhado')
                  .toString(),
          'quantidadeDepositos': mergeFinal.quantidadeDepositos,
          'listaDepositos': mergeFinal.listaDepositos,
          'total': mergeFinal.total,
          'excedenteCentavos': inteiroOuPadrao(
            compartilhadoData['excedenteCentavos'] ??
                participanteData['excedenteCentavos'],
          ),
          'isPadrao': false,
          'desafioCompartilhado': true,
          'codigoCompartilhado': codigoCompartilhado,
          'desafioOrigemId':
              (compartilhadoData['desafioOrigemId'] ??
                      participanteData['desafioOrigemId'] ??
                      '')
                  .toString(),
          'desafioOrigemUid':
              (compartilhadoData['desafioOrigemUid'] ??
                      participanteData['desafioOrigemUid'] ??
                      '')
                  .toString(),
          'ownerUid':
              (compartilhadoData['ownerUid'] ??
                      participanteData['ownerUid'] ??
                      '')
                  .toString(),
          'ownerNome':
              (compartilhadoData['ownerNome'] ??
                      participanteData['ownerNome'] ??
                      '')
                  .toString(),
          'entradaDiretaCodigo':
              (compartilhadoData['entradaDiretaCodigo'] ??
                      participanteData['entradaDiretaCodigo'] ??
                      '')
                  .toString(),
          'senhaSaque':
              (compartilhadoData['senhaSaque'] ??
                      participanteData['senhaSaque'] ??
                      '')
                  .toString(),
          ...camposBanco,
          'statusParticipante': statusResolvido.isNotEmpty
              ? statusResolvido
              : (statusLocal.isNotEmpty ? statusLocal : 'pending'),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (!referenciasLocaisPorCodigo.containsKey(codigoCompartilhado)) {
          dadosLocal['createdAt'] =
              compartilhadoData['createdAt'] ?? FieldValue.serverTimestamp();
        }

        await referenciaLocal.set(dadosLocal, SetOptions(merge: true));
        referenciasLocaisPorCodigo[codigoCompartilhado] = referenciaLocal;
      }
    } catch (erro) {
      if (kDebugMode) {
        debugPrint(
          'Falha ao sincronizar desafios compartilhados ausentes: $erro',
        );
      }
    }
  }

  String _formatarDataNotificacao(dynamic createdAt) {
    if (createdAt is Timestamp) {
      final d = createdAt.toDate();
      String dois(int n) => n.toString().padLeft(2, '0');
      return '${dois(d.day)}/${dois(d.month)}/${d.year} ${dois(d.hour)}:${dois(d.minute)}';
    }
    return '';
  }

  Future<void> _marcarNotificacaoComoLida(
    String uid,
    String notificacaoId,
  ) async {
    await _usuarioDocRef(uid).collection('notificacoes').doc(notificacaoId).set(
      {'lida': true, 'lidaAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> _marcarTodasNotificacoesComoLidas(String uid) async {
    final snapshot = await _usuarioDocRef(
      uid,
    ).collection('notificacoes').where('lida', isEqualTo: false).get();

    if (snapshot.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    for (final doc in snapshot.docs) {
      batch.set(doc.reference, {
        'lida': true,
        'lidaAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> _limparNotificacoesLidas(String uid) async {
    final snapshot = await _usuarioDocRef(
      uid,
    ).collection('notificacoes').where('lida', isEqualTo: true).get();

    if (snapshot.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<String> _obterNomePreferencialUsuario(String uid) async {
    if (uid.isEmpty) return 'Participante';
    try {
      final doc = await _usuarioDocRef(uid).get();
      final data = doc.data() ?? <String, dynamic>{};
      final nome = (data['nome'] ?? '').toString().trim();
      if (nome.isNotEmpty) return nome;
    } catch (_) {}

    if (widget.auth.currentUser?.uid == uid) {
      final user = widget.auth.currentUser;
      final nomeAuth = (user?.displayName ?? '').trim();
      if (nomeAuth.isNotEmpty) return nomeAuth;
      final emailAuth = (user?.email ?? '').trim();
      if (emailAuth.isNotEmpty) return emailAuth;
    }

    return 'Participante';
  }

  Future<void> _notificarUsuario({
    required String uid,
    required String titulo,
    required String mensagem,
    required String tipo,
    Map<String, dynamic>? extras,
    String? notificationId,
  }) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;

    final notificacoesRef = _usuarioDocRef(uidLimpo).collection('notificacoes');
    final dados = {
      'titulo': titulo,
      'mensagem': mensagem,
      'tipo': tipo,
      'createdAt': FieldValue.serverTimestamp(),
      'lida': false,
      ...?extras,
    };

    final notificationIdLimpo = notificationId?.trim() ?? '';
    if (notificationIdLimpo.isNotEmpty) {
      await notificacoesRef
          .doc(notificationIdLimpo)
          .set(dados, SetOptions(merge: true));
      return;
    }

    await notificacoesRef.add(dados);
  }

  Future<void> _limparNotificacoesSolicitacaoParticipante({
    required String criadorUid,
    required String codigoCompartilhado,
    required String participanteUid,
  }) async {
    final uidCriador = criadorUid.trim();
    final codigo = codigoCompartilhado.trim();
    final uidParticipante = participanteUid.trim();

    if (uidCriador.isEmpty || codigo.isEmpty || uidParticipante.isEmpty) {
      return;
    }

    final notificacoesSnap = await _usuarioDocRef(uidCriador)
        .collection('notificacoes')
        .where('tipo', isEqualTo: 'novo_participante')
        .get();

    if (notificacoesSnap.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    var alterou = false;

    for (final notificacaoDoc in notificacoesSnap.docs) {
      final data = notificacaoDoc.data();
      final codigoNotificacao = (data['codigoCompartilhado'] ?? '')
          .toString()
          .trim();
      final participanteNotificacao = (data['participanteUid'] ?? '')
          .toString()
          .trim();

      if (codigoNotificacao != codigo ||
          participanteNotificacao != uidParticipante) {
        continue;
      }

      batch.delete(notificacaoDoc.reference);
      alterou = true;
    }

    if (alterou) {
      await batch.commit();
    }
  }

  String _mensagemAcessoBloqueadoPorStatus(String status) {
    switch (status) {
      case 'pending':
        return 'Sua solicitação ainda está aguardando aprovação do criador.';
      case 'rejected':
        return 'Sua solicitação foi recusada pelo criador.';
      default:
        return 'Você ainda não tem acesso a este desafio compartilhado.';
    }
  }

  String? _statusParticipanteMaisPermissivo(Iterable<String> status) {
    var temPending = false;
    var temRejected = false;

    for (final valor in status) {
      final atual = valor.trim().toLowerCase();
      if (atual == 'accepted') return 'accepted';
      if (atual == 'pending') temPending = true;
      if (atual == 'rejected') temRejected = true;
    }

    if (temPending) return 'pending';
    if (temRejected) return 'rejected';
    return null;
  }

  Future<String?> _obterStatusParticipantePorNotificacoes({
    required String participanteUid,
    required String codigoCompartilhado,
  }) async {
    final uid = participanteUid.trim();
    final codigo = codigoCompartilhado.trim();
    if (uid.isEmpty || codigo.isEmpty) return null;

    final userAtual = widget.auth.currentUser;
    if (userAtual == null || userAtual.uid != uid) return null;

    try {
      const getOptionsServidor = GetOptions(source: Source.server);
      final notificacoesSnap = await _usuarioDocRef(uid)
          .collection('notificacoes')
          .where('codigoCompartilhado', isEqualTo: codigo)
          .get(getOptionsServidor);

      if (notificacoesSnap.docs.isEmpty) return null;

      int extrairMillis(Map<String, dynamic> data) {
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) return createdAt.millisecondsSinceEpoch;
        if (createdAt is DateTime) return createdAt.millisecondsSinceEpoch;
        return 0;
      }

      var ultimaDecisaoMillis = -1;
      String? ultimaDecisao;
      var ultimaSolicitacaoEnviadaMillis = -1;

      for (final notificacaoDoc in notificacoesSnap.docs) {
        final data = notificacaoDoc.data();
        final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();
        final millis = extrairMillis(data);

        if (tipo == 'solicitacao_enviada') {
          if (millis > ultimaSolicitacaoEnviadaMillis) {
            ultimaSolicitacaoEnviadaMillis = millis;
          }
          continue;
        }

        if (tipo != 'solicitacao_aprovada' && tipo != 'solicitacao_recusada') {
          continue;
        }

        if (millis >= ultimaDecisaoMillis) {
          ultimaDecisaoMillis = millis;
          ultimaDecisao = tipo == 'solicitacao_aprovada'
              ? 'accepted'
              : 'rejected';
        }
      }

      if (ultimaDecisao == null) return null;
      if (ultimaDecisao == 'accepted') return 'accepted';
      if (ultimaSolicitacaoEnviadaMillis > ultimaDecisaoMillis) return null;

      return ultimaDecisao;
    } catch (_) {
      return null;
    }
  }

  Future<String> _obterStatusParticipanteCompartilhado({
    required String codigoCompartilhado,
    required String participanteUid,
    required String fallbackStatus,
    String participanteEmail = '',
    String participanteNome = '',
    String statusQuandoAusente = 'pending',
  }) async {
    final codigo = codigoCompartilhado.trim();
    final uid = participanteUid.trim();
    if (codigo.isEmpty || uid.isEmpty) {
      final fallback = fallbackStatus.trim().toLowerCase();
      return fallback.isNotEmpty ? fallback : statusQuandoAusente;
    }

    final participanteEmailLimpo = participanteEmail.trim();
    final participanteEmailNormalizado = participanteEmailLimpo.toLowerCase();
    final participanteNomeLimpo = participanteNome.trim();
    final participanteNomeNormalizado = participanteNomeLimpo.toLowerCase();

    try {
      const getOptionsServidor = GetOptions(source: Source.server);
      final participantesRef = widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .collection('participantes');

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorEmail = participanteEmailLimpo.isNotEmpty
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorEmailNormalizado =
          participanteEmailNormalizado.isNotEmpty &&
              participanteEmailNormalizado != participanteEmailLimpo
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailNormalizado)
                .get(getOptionsServidor)
          : null;
      final participantePorNome = participanteNomeLimpo.isNotEmpty
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorNomeNormalizado =
          participanteNomeNormalizado.isNotEmpty &&
              participanteNomeNormalizado != participanteNomeLimpo
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeNormalizado)
                .get(getOptionsServidor)
          : null;

      final statusCandidatos = <String>[
        ...participantePorUid.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...participantePorUidLegado.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorEmail?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorEmailNormalizado?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorNome?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorNomeNormalizado?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
      ];

      if (!participantePorUid.docs.any((doc) => doc.id == uid) &&
          !participantePorUidLegado.docs.any((doc) => doc.id == uid)) {
        final participantePorId = await participantesRef
            .doc(uid)
            .get(getOptionsServidor);
        if (participantePorId.exists) {
          statusCandidatos.add(
            (participantePorId.data()?['status'] ?? '').toString(),
          );
        }
      }

      var statusResolvido = _statusParticipanteMaisPermissivo(statusCandidatos);

      if (statusResolvido != 'accepted') {
        final participantesSnap = await participantesRef.get(
          getOptionsServidor,
        );
        final statusLegadosRelacionados = participantesSnap.docs
            .where((doc) {
              final data = doc.data();
              final docId = doc.id.trim();
              final uidDoc = (data['uid'] ?? '').toString().trim();
              final uidLegadoDoc = (data['participanteUid'] ?? '')
                  .toString()
                  .trim();
              final emailDoc = (data['email'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
              final nomeDoc = (data['nome'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();

              final correspondeUid =
                  docId == uid || uidDoc == uid || uidLegadoDoc == uid;
              final correspondeEmail =
                  participanteEmailNormalizado.isNotEmpty &&
                  emailDoc == participanteEmailNormalizado;
              final correspondeNome =
                  participanteNomeNormalizado.isNotEmpty &&
                  nomeDoc == participanteNomeNormalizado;

              return correspondeUid || correspondeEmail || correspondeNome;
            })
            .map((doc) => (doc.data()['status'] ?? '').toString());

        if (statusLegadosRelacionados.isNotEmpty) {
          statusResolvido = _statusParticipanteMaisPermissivo([
            ...statusCandidatos,
            ...statusLegadosRelacionados,
          ]);
        }
      }

      final statusPorNotificacao =
          await _obterStatusParticipantePorNotificacoes(
            participanteUid: uid,
            codigoCompartilhado: codigo,
          );

      if (statusPorNotificacao == 'accepted' && statusResolvido != 'accepted') {
        return 'accepted';
      }

      if (statusPorNotificacao == 'rejected' && statusResolvido == 'pending') {
        return 'rejected';
      }

      if (statusResolvido != null) return statusResolvido;
      if (statusPorNotificacao != null) return statusPorNotificacao;
    } catch (_) {
      // Em falha remota, mantém fallback local.
    }

    final fallback = fallbackStatus.trim().toLowerCase();
    return fallback.isNotEmpty ? fallback : statusQuandoAusente;
  }

  Future<void> _abrirDesafioDaNotificacao(Map<String, dynamic> data) async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final desafioId = (data['desafioId'] ?? '').toString().trim();
    final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
        .toString()
        .trim();

    DocumentSnapshot<Map<String, dynamic>>? snapshot;
    DocumentReference<Map<String, dynamic>>? referencia;

    if (desafioId.isNotEmpty) {
      referencia = _desafiosRef(user.uid).doc(desafioId);
      snapshot = await referencia.get();
    }

    if ((snapshot == null || !snapshot.exists) &&
        codigoCompartilhado.isNotEmpty) {
      final query = await _desafiosRef(user.uid)
          .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        snapshot = query.docs.first;
        referencia = query.docs.first.reference;
      }
    }

    if (snapshot == null || !snapshot.exists || referencia == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir este desafio.')),
      );
      return;
    }

    final dataDesafio = snapshot.data() ?? <String, dynamic>{};

    final codigoDoDesafio = _primeiroTextoNaoVazio([
      codigoCompartilhado,
      dataDesafio['codigoCompartilhado'],
    ]).trim();
    final desafioCompartilhado =
        dataDesafio['desafioCompartilhado'] == true ||
        codigoDoDesafio.isNotEmpty;

    if (desafioCompartilhado && codigoDoDesafio.isNotEmpty) {
      final ownerUid = _primeiroTextoNaoVazio([
        dataDesafio['desafioOrigemUid'],
        dataDesafio['ownerUid'],
      ]);
      final ehCriador = ownerUid.isNotEmpty && ownerUid == user.uid;

      if (!ehCriador) {
        final statusLocal = (dataDesafio['statusParticipante'] ?? '')
            .toString();
        final statusParticipante = await _obterStatusParticipanteCompartilhado(
          codigoCompartilhado: codigoDoDesafio,
          participanteUid: user.uid,
          fallbackStatus: statusLocal,
          participanteEmail: (user.email ?? '').trim(),
          participanteNome: (user.displayName ?? '').trim(),
          statusQuandoAusente: 'pending',
        );

        if (statusParticipante != 'accepted') {
          try {
            await referencia.set({
              'statusParticipante': statusParticipante,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } catch (_) {}

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _mensagemAcessoBloqueadoPorStatus(statusParticipante),
              ),
            ),
          );
          return;
        }
      }
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChallengePage(
          desafioId: referencia!.id,
          nomeInicial: (dataDesafio['nome'] ?? 'Desafio').toString(),
          quantidadeDepositosInicial:
              (dataDesafio['quantidadeDepositos'] as num?)?.toInt() ?? 200,
          auth: widget.auth,
          firestore: widget.firestore,
        ),
      ),
    );
  }

  Future<void> _abrirDestinoDaNotificacao(Map<String, dynamic> data) async {
    final titulo = (data['titulo'] ?? '').toString().toLowerCase();
    final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();

    final eNovoParticipante =
        tipo == 'novo_participante' || titulo.contains('novo participante');
    if (eNovoParticipante) {
      final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
          .toString()
          .trim();
      final participanteUid = (data['participanteUid'] ?? '').toString().trim();
      final participanteNome = (data['participanteNome'] ?? 'Participante')
          .toString();
      final participanteEmail = (data['participanteEmail'] ?? '').toString();

      if (codigoCompartilhado.isEmpty || participanteUid.isEmpty) return;

      await _abrirDialogoAprovacaoParticipante(
        codigoCompartilhado: codigoCompartilhado,
        participanteUid: participanteUid,
        participanteNome: participanteNome,
        participanteEmail: participanteEmail,
        mensagemNotificacao: (data['mensagem'] ?? '').toString(),
      );
      return;
    }

    if (tipo == 'perfil_atualizado' || tipo == 'perfil_compartilhado') {
      await _abrirPerfilUsuario();
      return;
    }

    final tiposDesafio = <String>{
      'solicitacao_enviada',
      'solicitacao_aprovada',
      'solicitacao_recusada',
      'entrada_direta_confirmada',
      'participante_removido',
      'desafio_excluido',
      'desafio_atualizado',
      'desafio_compartilhado',
      'deposito_concluido',
      'saque_realizado',
    };

    if (tiposDesafio.contains(tipo)) {
      await _abrirDesafioDaNotificacao(data);
    }
  }

  Future<void> _aprovarSolicitacaoParticipante({
    required String codigoCompartilhado,
    required String participanteUid,
    required String participanteNome,
    String participanteEmail = '',
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) {
      throw StateError('Usuário não autenticado para aprovar solicitação.');
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      throw StateError('Desafio compartilhado não encontrado.');
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final bancoFields = _camposBancoDoDocumento(compartilhadoData);
    var ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
    ]);
    final origemIdCompartilhado = (compartilhadoData['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    final participantesRef = compartilhadoRef.collection('participantes');

    Future<bool> usuarioAtualRegistradoComoParticipante() async {
      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists) return true;

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUid.docs.isNotEmpty) return true;

      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUidLegado.docs.isNotEmpty) return true;

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty) {
        final participantePorEmail = await participantesRef
            .where('email', isEqualTo: emailAtual)
            .limit(1)
            .get();
        if (participantePorEmail.docs.isNotEmpty) return true;
      }

      return false;
    }

    Future<bool> usuarioAtualAceitoComoParticipante() async {
      bool statusAceito(Object? status) {
        return (status ?? '').toString().trim().toLowerCase() == 'accepted';
      }

      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists &&
          statusAceito(participantePorId.data()?['status'])) {
        return true;
      }

      Future<bool> existeAceito(Query<Map<String, dynamic>> consulta) async {
        final snap = await consulta.get();
        for (final doc in snap.docs) {
          if (statusAceito(doc.data()['status'])) {
            return true;
          }
        }
        return false;
      }

      if (await existeAceito(
        participantesRef.where('uid', isEqualTo: user.uid),
      )) {
        return true;
      }

      if (await existeAceito(
        participantesRef.where('participanteUid', isEqualTo: user.uid),
      )) {
        return true;
      }

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty &&
          await existeAceito(
            participantesRef.where('email', isEqualTo: emailAtual),
          )) {
        return true;
      }

      return false;
    }

    var origemIdLocal = '';
    final origemIdsLocais = <String>{};
    var evidenciaCriadorLocal = false;

    final desafiosLocais = await _desafiosRef(user.uid)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .limit(5)
        .get();

    for (final localDoc in desafiosLocais.docs) {
      final localData = localDoc.data();
      final origemIdCandidato = _primeiroTextoNaoVazio([
        localData['desafioOrigemId'],
        localDoc.id,
      ]).trim();
      if (origemIdCandidato.isNotEmpty) {
        origemIdsLocais.add(origemIdCandidato);
      }
      if (origemIdLocal.isEmpty && origemIdCandidato.isNotEmpty) {
        origemIdLocal = origemIdCandidato;
      }
      if (origemIdCompartilhado.isNotEmpty &&
          origemIdCandidato == origemIdCompartilhado) {
        origemIdLocal = origemIdCandidato;
      }

      final ownerLocal = _primeiroTextoNaoVazio([
        localData['desafioOrigemUid'],
        localData['ownerUid'],
      ]).trim();
      if (ownerLocal == user.uid) {
        evidenciaCriadorLocal = true;
        if (ownerUid.isEmpty) {
          ownerUid = user.uid;
        }
        if (origemIdCandidato.isNotEmpty) {
          origemIdLocal = origemIdCandidato;
        }
      }
    }

    final usuarioRegistradoComoParticipante =
        await usuarioAtualRegistradoComoParticipante();
    final usuarioAceitoComoParticipante =
        await usuarioAtualAceitoComoParticipante();
    final usuarioBloqueadoComoParticipante =
        usuarioRegistradoComoParticipante && !usuarioAceitoComoParticipante;
    var nomeAtualNormalizado = '';
    try {
      nomeAtualNormalizado = (await _obterNomePreferencialUsuario(
        user.uid,
      )).trim().toLowerCase();
    } catch (_) {}
    final ownerNomeRemotoNormalizado = (compartilhadoData['ownerNome'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final ownerNomeConfirmaUsuario =
        ownerNomeRemotoNormalizado.isNotEmpty &&
        nomeAtualNormalizado.isNotEmpty &&
        nomeAtualNormalizado != 'participante' &&
        ownerNomeRemotoNormalizado == nomeAtualNormalizado;
    final temOrigemCompativelComCompartilhado =
        origemIdCompartilhado.isNotEmpty &&
        origemIdsLocais.contains(origemIdCompartilhado);
    final origemIdCompativelParaConflito =
        origemIdCompartilhado.isEmpty ||
        temOrigemCompativelComCompartilhado ||
        (origemIdLocal.isNotEmpty && origemIdCompartilhado == origemIdLocal);
    final origemIdConfirmaCriador =
        origemIdCompartilhado.isNotEmpty &&
        (temOrigemCompativelComCompartilhado ||
            (origemIdLocal.isNotEmpty &&
                origemIdCompartilhado == origemIdLocal));
    final donoConfirmadoPorUid = ownerUid.isNotEmpty && ownerUid == user.uid;
    final donoConfirmadoPorHeuristica =
        ownerUid.isEmpty &&
        (!usuarioRegistradoComoParticipante || usuarioAceitoComoParticipante) &&
        origemIdConfirmaCriador;
    final donoConfirmadoPorEstadoLocal =
        evidenciaCriadorLocal &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || origemIdCompativelParaConflito);
    final donoConfirmadoPorConflitoLegado =
        ownerUid.isNotEmpty &&
        ownerUid != user.uid &&
        evidenciaCriadorLocal &&
        origemIdCompativelParaConflito &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || !usuarioRegistradoComoParticipante);

    final autorizacaoCriadorIncerta =
        !donoConfirmadoPorUid &&
        !donoConfirmadoPorHeuristica &&
        !donoConfirmadoPorEstadoLocal &&
        !donoConfirmadoPorConflitoLegado;
    if (autorizacaoCriadorIncerta) {
      if (kDebugMode) {
        debugPrint(
          'Bloqueio aprovação/Home: ownerUid=$ownerUid '
          'origemCompartilhado=$origemIdCompartilhado '
          'origensLocais=${origemIdsLocais.join(',')} '
          'origemLocal=$origemIdLocal '
          'evidenciaCriadorLocal=$evidenciaCriadorLocal '
          'registradoParticipante=$usuarioRegistradoComoParticipante '
          'aceitoParticipante=$usuarioAceitoComoParticipante '
          'ownerNomeConfirmaUsuario=$ownerNomeConfirmaUsuario',
        );
      }
    }

    if (donoConfirmadoPorHeuristica ||
        donoConfirmadoPorEstadoLocal ||
        donoConfirmadoPorConflitoLegado) {
      ownerUid = user.uid;
    }

    final quantidade =
        (compartilhadoData['quantidadeDepositos'] as num?)?.toInt() ?? 200;
    final nomeBase = (compartilhadoData['nome'] ?? 'Desafio compartilhado')
        .toString();
    final nomeCompartilhado = nomeBase.endsWith(' (Compartilhado)')
        ? nomeBase
        : '$nomeBase (Compartilhado)';

    final participanteUidLimpo = participanteUid.trim();
    final participanteNomeLimpo = participanteNome.trim();
    final participanteEmailLimpo = participanteEmail.trim();
    final participanteEmailNormalizado = participanteEmailLimpo.toLowerCase();

    Future<void> tentarAutorreparoPermissaoCriador() async {
      final entradaDiretaCodigo =
          (compartilhadoData['entradaDiretaCodigo'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
      var origemIdParaSalvar = origemIdCompartilhado;
      if (origemIdParaSalvar.isEmpty) {
        final desafioLocal = await _desafiosRef(user.uid)
            .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
            .limit(1)
            .get();
        if (desafioLocal.docs.isNotEmpty) {
          final localDoc = desafioLocal.docs.first;
          final localData = localDoc.data();
          origemIdParaSalvar = _primeiroTextoNaoVazio([
            localData['desafioOrigemId'],
            localDoc.id,
          ]);
        }
      }

      if (entradaDiretaCodigo.isNotEmpty) {
        try {
          await participantesRef.doc(user.uid).set({
            'uid': user.uid,
            'nome': await _obterNomePreferencialUsuario(user.uid),
            'email': (user.email ?? '').trim().toLowerCase(),
            'status': 'accepted',
            'entradaDiretaCodigo': entradaDiretaCodigo,
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }

      try {
        await compartilhadoRef.set({
          'ownerUid': user.uid,
          'desafioOrigemUid': user.uid,
          if (origemIdParaSalvar.isNotEmpty)
            'desafioOrigemId': origemIdParaSalvar,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      ownerUid = user.uid;
    }

    final consultasParticipante = <Future<QuerySnapshot<Map<String, dynamic>>>>[
      if (participanteUidLimpo.isNotEmpty)
        participantesRef.where('uid', isEqualTo: participanteUidLimpo).get(),
      if (participanteUidLimpo.isNotEmpty)
        participantesRef
            .where('participanteUid', isEqualTo: participanteUidLimpo)
            .get(),
      if (participanteEmailLimpo.isNotEmpty)
        participantesRef
            .where('email', isEqualTo: participanteEmailLimpo)
            .get(),
      if (participanteEmailNormalizado.isNotEmpty &&
          participanteEmailNormalizado != participanteEmailLimpo)
        participantesRef
            .where('email', isEqualTo: participanteEmailNormalizado)
            .get(),
      if (participanteNomeLimpo.isNotEmpty)
        participantesRef.where('nome', isEqualTo: participanteNomeLimpo).get(),
    ];
    final resultadosConsultasParticipante = await Future.wait(
      consultasParticipante,
    );

    bool docCorrespondeUidInformado(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (participanteUidLimpo.isEmpty) return false;
      final data = doc.data();
      final uidDoc = (data['uid'] ?? '').toString().trim();
      final uidLegadoDoc = (data['participanteUid'] ?? '').toString().trim();
      final docId = doc.id.trim();
      return docId == participanteUidLimpo ||
          uidDoc == participanteUidLimpo ||
          uidLegadoDoc == participanteUidLimpo;
    }

    final participanteUidConfirmado =
        participanteUidLimpo.isNotEmpty &&
        resultadosConsultasParticipante.any(
          (resultado) => resultado.docs.any(docCorrespondeUidInformado),
        );

    final referenciasParticipante = <DocumentReference<Map<String, dynamic>>>{
      ...resultadosConsultasParticipante.expand(
        (resultado) => resultado.docs.map((doc) => doc.reference),
      ),
    };

    if (participanteUidLimpo.isNotEmpty &&
        (referenciasParticipante.isEmpty || participanteUidConfirmado)) {
      referenciasParticipante.add(participantesRef.doc(participanteUidLimpo));
    }

    final uidsRelacionados = <String>{
      if (participanteUidConfirmado) participanteUidLimpo,
      ...resultadosConsultasParticipante.expand((resultado) {
        return resultado.docs.expand((doc) {
          final data = doc.data();
          final uidDoc = (data['uid'] ?? '').toString().trim();
          final uidLegadoDoc = (data['participanteUid'] ?? '')
              .toString()
              .trim();
          final docId = doc.id.trim();
          final docIdRepresentaUid =
              docId.isNotEmpty &&
              (docId == participanteUidLimpo ||
                  uidDoc == docId ||
                  uidLegadoDoc == docId);
          return <String>[uidDoc, uidLegadoDoc, if (docIdRepresentaUid) docId];
        });
      }),
    }..removeWhere((uid) => uid.isEmpty);

    if (uidsRelacionados.isEmpty && participanteUidLimpo.isNotEmpty) {
      uidsRelacionados.add(participanteUidLimpo);
    }

    Future<void> atualizarParticipanteAceito() async {
      var atualizouAlgum = false;
      for (final participanteRef in referenciasParticipante) {
        Map<String, dynamic>? participanteExistente;
        try {
          participanteExistente = (await participanteRef.get()).data();
        } catch (_) {}

        final uidExistente = (participanteExistente?['uid'] ?? '')
            .toString()
            .trim();
        final uidLegadoExistente =
            (participanteExistente?['participanteUid'] ?? '').toString().trim();
        final usarUidInformado =
            participanteUidLimpo.isNotEmpty &&
            (participanteUidConfirmado ||
                participanteRef.id.trim() == participanteUidLimpo);
        final uidCanonico = _primeiroTextoNaoVazio([
          uidExistente,
          uidLegadoExistente,
          if (usarUidInformado) participanteUidLimpo,
          participanteRef.id,
        ]).trim();
        try {
          await participanteRef.set({
            if (uidCanonico.isNotEmpty) 'uid': uidCanonico,
            if (uidCanonico.isNotEmpty) 'participanteUid': uidCanonico,
            'nome': participanteNomeLimpo.isNotEmpty
                ? participanteNomeLimpo
                : participanteNome,
            if (participanteEmailLimpo.isNotEmpty)
              'email': participanteEmailNormalizado,
            'status': 'accepted',
            'updatedAt': FieldValue.serverTimestamp(),
            'decidedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          atualizouAlgum = true;
        } on FirebaseException catch (e) {
          final podeIgnorarCriacaoCanonica =
              e.code == 'permission-denied' &&
              participanteRef.id == participanteUidLimpo;
          if (!podeIgnorarCriacaoCanonica) rethrow;
        }
      }

      if (!atualizouAlgum) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Falha ao atualizar o participante aprovado.',
        );
      }
    }

    try {
      await atualizarParticipanteAceito();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      await tentarAutorreparoPermissaoCriador();
      await atualizarParticipanteAceito();
    }

    final destinoRefs = <DocumentReference<Map<String, dynamic>>>[];
    for (final uidRelacionado in uidsRelacionados) {
      final desafiosExistentes = await _desafiosRef(
        uidRelacionado,
      ).where('codigoCompartilhado', isEqualTo: codigoCompartilhado).get();
      destinoRefs.addAll(desafiosExistentes.docs.map((doc) => doc.reference));
    }

    if (destinoRefs.isEmpty && participanteUidLimpo.isNotEmpty) {
      destinoRefs.add(_desafiosRef(participanteUidLimpo).doc());
    }

    final destinoRefsUnicos =
        <String, DocumentReference<Map<String, dynamic>>>{};
    for (final destinoRef in destinoRefs) {
      destinoRefsUnicos[destinoRef.path] = destinoRef;
    }

    for (final destinoRef in destinoRefsUnicos.values) {
      try {
        await destinoRef.set({
          'nome': nomeCompartilhado,
          'quantidadeDepositos': quantidade,
          'listaDepositos': List.generate(quantidade, (_) => false),
          'total': 0,
          'isPadrao': false,
          'desafioCompartilhado': true,
          'codigoCompartilhado': codigoCompartilhado,
          'desafioOrigemId': (compartilhadoData['desafioOrigemId'] ?? '')
              .toString(),
          'desafioOrigemUid': ownerUid,
          'ownerUid': ownerUid,
          'senhaSaque': (compartilhadoData['senhaSaque'] ?? '').toString(),
          ...bancoFields,
          'statusParticipante': 'accepted',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (erro) {
        if (kDebugMode) {
          debugPrint(
            'Falha ao sincronizar desafio compartilhado em '
            '${destinoRef.path}: $erro',
          );
        }
      }
    }

    for (final uidRelacionado in uidsRelacionados) {
      try {
        await _limparNotificacoesSolicitacaoParticipante(
          criadorUid: ownerUid,
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: uidRelacionado,
        );
      } catch (_) {}
    }

    try {
      await Future.wait(
        uidsRelacionados.map((uidRelacionado) {
          final notificationId = _idNotificacaoSolicitacaoAprovada(
            codigoCompartilhado: codigoCompartilhado,
            participanteUid: uidRelacionado,
          );
          return _notificarUsuario(
            uid: uidRelacionado,
            titulo: 'Solicitação aprovada',
            mensagem:
                'Sua entrada no desafio "$nomeBase" foi aprovada pelo criador.',
            tipo: 'solicitacao_aprovada',
            extras: {
              'codigoCompartilhado': codigoCompartilhado,
              'participanteUid': participanteUidLimpo,
              'participanteNome': participanteNomeLimpo,
            },
            notificationId: notificationId,
          );
        }),
      );
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao notificar participante aprovado: $erro');
      }
    }
  }

  Future<void> _recusarSolicitacaoParticipante({
    required String codigoCompartilhado,
    required String participanteUid,
    required String participanteNome,
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) {
      throw StateError('Usuário não autenticado para recusar solicitação.');
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      throw StateError('Desafio compartilhado não encontrado.');
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    var ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
    ]);
    final origemIdCompartilhado = (compartilhadoData['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    final participantesRef = compartilhadoRef.collection('participantes');

    Future<bool> usuarioAtualRegistradoComoParticipante() async {
      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists) return true;

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUid.docs.isNotEmpty) return true;

      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUidLegado.docs.isNotEmpty) return true;

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty) {
        final participantePorEmail = await participantesRef
            .where('email', isEqualTo: emailAtual)
            .limit(1)
            .get();
        if (participantePorEmail.docs.isNotEmpty) return true;
      }

      return false;
    }

    Future<bool> usuarioAtualAceitoComoParticipante() async {
      bool statusAceito(Object? status) {
        return (status ?? '').toString().trim().toLowerCase() == 'accepted';
      }

      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists &&
          statusAceito(participantePorId.data()?['status'])) {
        return true;
      }

      Future<bool> existeAceito(Query<Map<String, dynamic>> consulta) async {
        final snap = await consulta.get();
        for (final doc in snap.docs) {
          if (statusAceito(doc.data()['status'])) {
            return true;
          }
        }
        return false;
      }

      if (await existeAceito(
        participantesRef.where('uid', isEqualTo: user.uid),
      )) {
        return true;
      }

      if (await existeAceito(
        participantesRef.where('participanteUid', isEqualTo: user.uid),
      )) {
        return true;
      }

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty &&
          await existeAceito(
            participantesRef.where('email', isEqualTo: emailAtual),
          )) {
        return true;
      }

      return false;
    }

    var origemIdLocal = '';
    final origemIdsLocais = <String>{};
    var evidenciaCriadorLocal = false;

    final desafiosLocais = await _desafiosRef(user.uid)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .limit(5)
        .get();

    for (final localDoc in desafiosLocais.docs) {
      final localData = localDoc.data();
      final origemIdCandidato = _primeiroTextoNaoVazio([
        localData['desafioOrigemId'],
        localDoc.id,
      ]).trim();
      if (origemIdCandidato.isNotEmpty) {
        origemIdsLocais.add(origemIdCandidato);
      }
      if (origemIdLocal.isEmpty && origemIdCandidato.isNotEmpty) {
        origemIdLocal = origemIdCandidato;
      }
      if (origemIdCompartilhado.isNotEmpty &&
          origemIdCandidato == origemIdCompartilhado) {
        origemIdLocal = origemIdCandidato;
      }

      final ownerLocal = _primeiroTextoNaoVazio([
        localData['desafioOrigemUid'],
        localData['ownerUid'],
      ]).trim();
      if (ownerLocal == user.uid) {
        evidenciaCriadorLocal = true;
        if (ownerUid.isEmpty) {
          ownerUid = user.uid;
        }
        if (origemIdCandidato.isNotEmpty) {
          origemIdLocal = origemIdCandidato;
        }
      }
    }

    final usuarioRegistradoComoParticipante =
        await usuarioAtualRegistradoComoParticipante();
    final usuarioAceitoComoParticipante =
        await usuarioAtualAceitoComoParticipante();
    final usuarioBloqueadoComoParticipante =
        usuarioRegistradoComoParticipante && !usuarioAceitoComoParticipante;
    var nomeAtualNormalizado = '';
    try {
      nomeAtualNormalizado = (await _obterNomePreferencialUsuario(
        user.uid,
      )).trim().toLowerCase();
    } catch (_) {}
    final ownerNomeRemotoNormalizado = (compartilhadoData['ownerNome'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final ownerNomeConfirmaUsuario =
        ownerNomeRemotoNormalizado.isNotEmpty &&
        nomeAtualNormalizado.isNotEmpty &&
        nomeAtualNormalizado != 'participante' &&
        ownerNomeRemotoNormalizado == nomeAtualNormalizado;
    final temOrigemCompativelComCompartilhado =
        origemIdCompartilhado.isNotEmpty &&
        origemIdsLocais.contains(origemIdCompartilhado);
    final origemIdCompativelParaConflito =
        origemIdCompartilhado.isEmpty ||
        temOrigemCompativelComCompartilhado ||
        (origemIdLocal.isNotEmpty && origemIdCompartilhado == origemIdLocal);
    final origemIdConfirmaCriador =
        origemIdCompartilhado.isNotEmpty &&
        (temOrigemCompativelComCompartilhado ||
            (origemIdLocal.isNotEmpty &&
                origemIdCompartilhado == origemIdLocal));
    final donoConfirmadoPorUid = ownerUid.isNotEmpty && ownerUid == user.uid;
    final donoConfirmadoPorHeuristica =
        ownerUid.isEmpty &&
        (!usuarioRegistradoComoParticipante || usuarioAceitoComoParticipante) &&
        origemIdConfirmaCriador;
    final donoConfirmadoPorEstadoLocal =
        evidenciaCriadorLocal &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || origemIdCompativelParaConflito);
    final donoConfirmadoPorConflitoLegado =
        ownerUid.isNotEmpty &&
        ownerUid != user.uid &&
        evidenciaCriadorLocal &&
        origemIdCompativelParaConflito &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || !usuarioRegistradoComoParticipante);

    final autorizacaoCriadorIncerta =
        !donoConfirmadoPorUid &&
        !donoConfirmadoPorHeuristica &&
        !donoConfirmadoPorEstadoLocal &&
        !donoConfirmadoPorConflitoLegado;
    if (autorizacaoCriadorIncerta) {
      if (kDebugMode) {
        debugPrint(
          'Bloqueio recusa/Home: ownerUid=$ownerUid '
          'origemCompartilhado=$origemIdCompartilhado '
          'origensLocais=${origemIdsLocais.join(',')} '
          'origemLocal=$origemIdLocal '
          'evidenciaCriadorLocal=$evidenciaCriadorLocal '
          'registradoParticipante=$usuarioRegistradoComoParticipante '
          'aceitoParticipante=$usuarioAceitoComoParticipante '
          'ownerNomeConfirmaUsuario=$ownerNomeConfirmaUsuario',
        );
      }
    }

    if (donoConfirmadoPorHeuristica ||
        donoConfirmadoPorEstadoLocal ||
        donoConfirmadoPorConflitoLegado) {
      ownerUid = user.uid;
    }

    Future<void> tentarAutorreparoPermissaoCriador() async {
      final entradaDiretaCodigo =
          (compartilhadoData['entradaDiretaCodigo'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
      var origemIdParaSalvar = origemIdCompartilhado;
      if (origemIdParaSalvar.isEmpty) {
        final desafioLocal = await _desafiosRef(user.uid)
            .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
            .limit(1)
            .get();
        if (desafioLocal.docs.isNotEmpty) {
          final localDoc = desafioLocal.docs.first;
          final localData = localDoc.data();
          origemIdParaSalvar = _primeiroTextoNaoVazio([
            localData['desafioOrigemId'],
            localDoc.id,
          ]);
        }
      }

      if (entradaDiretaCodigo.isNotEmpty) {
        try {
          await participantesRef.doc(user.uid).set({
            'uid': user.uid,
            'nome': await _obterNomePreferencialUsuario(user.uid),
            'email': (user.email ?? '').trim(),
            'status': 'accepted',
            'entradaDiretaCodigo': entradaDiretaCodigo,
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }

      try {
        await compartilhadoRef.set({
          'ownerUid': user.uid,
          'desafioOrigemUid': user.uid,
          if (origemIdParaSalvar.isNotEmpty)
            'desafioOrigemId': origemIdParaSalvar,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      ownerUid = user.uid;
    }

    final participantesPorUid = await participantesRef
        .where('uid', isEqualTo: participanteUid)
        .get();
    final participantesPorUidLegado = await participantesRef
        .where('participanteUid', isEqualTo: participanteUid)
        .get();
    final referenciasParticipante = <DocumentReference<Map<String, dynamic>>>{
      participantesRef.doc(participanteUid),
      ...participantesPorUid.docs.map((doc) => doc.reference),
      ...participantesPorUidLegado.docs.map((doc) => doc.reference),
    };

    Future<void> atualizarParticipanteRecusado() async {
      var atualizouAlgum = false;
      for (final participanteRef in referenciasParticipante) {
        try {
          await participanteRef.set({
            'uid': participanteUid,
            'participanteUid': participanteUid,
            'nome': participanteNome,
            'status': 'rejected',
            'updatedAt': FieldValue.serverTimestamp(),
            'decidedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          atualizouAlgum = true;
        } on FirebaseException catch (e) {
          final podeIgnorarCriacaoCanonica =
              e.code == 'permission-denied' &&
              participanteRef.id == participanteUid;
          if (!podeIgnorarCriacaoCanonica) rethrow;
        }
      }

      if (!atualizouAlgum) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Falha ao atualizar o participante recusado.',
        );
      }
    }

    try {
      await atualizarParticipanteRecusado();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      await tentarAutorreparoPermissaoCriador();
      await atualizarParticipanteRecusado();
    }

    final desafiosParticipante = await _desafiosRef(participanteUid)
        .where('desafioCompartilhado', isEqualTo: true)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .get();
    for (final doc in desafiosParticipante.docs) {
      await doc.reference.delete();
    }

    try {
      await _limparNotificacoesSolicitacaoParticipante(
        criadorUid: ownerUid,
        codigoCompartilhado: codigoCompartilhado,
        participanteUid: participanteUid,
      );
    } catch (_) {}

    final nomeBase = (compartilhadoData['nome'] ?? 'Desafio compartilhado')
        .toString();
    try {
      await _notificarUsuario(
        uid: participanteUid,
        titulo: 'Solicitação recusada',
        mensagem:
            'Sua solicitação para entrar no desafio "$nomeBase" foi recusada.',
        tipo: 'solicitacao_recusada',
        extras: {'codigoCompartilhado': codigoCompartilhado},
      );
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao notificar participante recusado: $erro');
      }
    }
  }

  Future<void> _abrirDialogoAprovacaoParticipante({
    required String codigoCompartilhado,
    required String participanteUid,
    required String participanteNome,
    required String participanteEmail,
    required String mensagemNotificacao,
  }) async {
    final acao = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _SolicitacaoParticipantePage(
          firestore: widget.firestore,
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: participanteUid,
          participanteNomeInicial: participanteNome,
          participanteEmailInicial: participanteEmail,
          mensagemNotificacao: mensagemNotificacao,
          onAprovar: (nome) => _aprovarSolicitacaoParticipante(
            codigoCompartilhado: codigoCompartilhado,
            participanteUid: participanteUid,
            participanteNome: nome,
            participanteEmail: participanteEmail,
          ),
          onRecusar: (nome) => _recusarSolicitacaoParticipante(
            codigoCompartilhado: codigoCompartilhado,
            participanteUid: participanteUid,
            participanteNome: nome,
          ),
        ),
      ),
    );

    if (!mounted || acao == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          acao ? 'Participante aprovado com sucesso.' : 'Solicitação recusada.',
        ),
      ),
    );
  }

  Future<void> _abrirPainelNotificacoes() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    await _sincronizarSolicitacoesPendentesDoCriador(user.uid);

    final notificacaoSelecionada =
        await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          isScrollControlled: true,
          builder: (sheetContext) => SafeArea(
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.68,
              child: Column(
                children: [
                  ListTile(
                    title: const Text(
                      'Notificações',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await _limparNotificacoesLidas(user.uid);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Notificações lidas removidas.'),
                          ),
                        );
                      },
                      child: const Text('Limpar'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          await _marcarTodasNotificacoesComoLidas(user.uid);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Notificações marcadas como lidas.',
                              ),
                            ),
                          );
                        },
                        child: const Text('Marcar todas'),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _usuarioDocRef(user.uid)
                          .collection('notificacoes')
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data?.docs ?? const [];
                        if (docs.isEmpty) {
                          return const Center(
                            child: Text('Você não possui notificações.'),
                          );
                        }

                        return ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final doc = docs[index];
                            final data = doc.data();
                            final titulo = (data['titulo'] ?? 'Notificação')
                                .toString();
                            final mensagem = (data['mensagem'] ?? '')
                                .toString();
                            final lida = data['lida'] == true;
                            final dataFmt = _formatarDataNotificacao(
                              data['createdAt'],
                            );

                            return ListTile(
                              onTap: () async {
                                if (!lida) {
                                  await _marcarNotificacaoComoLida(
                                    user.uid,
                                    doc.id,
                                  );
                                }
                                if (!mounted) return;
                                Navigator.of(sheetContext).pop(data);
                              },
                              leading: Icon(
                                lida
                                    ? Icons.mark_email_read_outlined
                                    : Icons.mark_email_unread_outlined,
                              ),
                              title: Text(
                                titulo,
                                style: TextStyle(
                                  fontWeight: lida
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (mensagem.isNotEmpty) Text(mensagem),
                                  if (dataFmt.isNotEmpty)
                                    Text(
                                      dataFmt,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                              trailing: lida
                                  ? null
                                  : Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    if (notificacaoSelecionada != null && mounted) {
      await _abrirDestinoDaNotificacao(notificacaoSelecionada);
    }
  }

  Future<void> garantirEstruturaDesafios() async {
    final user = widget.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => carregando = false);
      return;
    }

    try {
      final docPadrao = _desafiosRef(user.uid).doc(desafioPadraoId);
      final snapshotPadrao = await docPadrao.get().timeout(
        const Duration(seconds: 8),
      );
      if (!snapshotPadrao.exists) {
        final usuarioDoc = await widget.firestore
            .collection('usuarios')
            .doc(user.uid)
            .get()
            .timeout(const Duration(seconds: 8));
        final usuarioData = usuarioDoc.data() ?? <String, dynamic>{};
        final legadoBruto = List.of(
          usuarioData['depositos'] ?? List.generate(200, (_) => false),
        );
        final legado = List<bool>.filled(200, false);
        for (var i = 0; i < min(legadoBruto.length, 200); i++) {
          legado[i] = legadoBruto[i] == true;
        }
        final totalLegado =
            usuarioData['total'] ?? legado.where((d) => d).length;

        await docPadrao
            .set({
              'nome': 'Desafio principal',
              'quantidadeDepositos': 200,
              'listaDepositos': legado,
              'total': totalLegado,
              'codigoIdentificacao': docPadrao.id,
              'isPadrao': true,
              'desafioCompartilhado': false,
              'ownerUid': user.uid,
              'senhaSaque': '',
              ..._camposBancoParaSalvar(null),
              'createdAt': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 8));
      }

      await docPadrao
          .set({
            'codigoIdentificacao': docPadrao.id,
            'isPadrao': true,
            'desafioCompartilhado': false,
            'ownerUid': user.uid,
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 8));

      await _carregarPerfilUsuario();
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao carregar estrutura inicial dos desafios: $erro');
      }
    } finally {
      if (mounted) setState(() => carregando = false);
    }
  }

  Future<void> criarNovoDesafio() async {
    var nomeAtual = '';
    var quantidadeAtual = '';
    var senhaAtual = '';
    var usarBanco = false;
    var bancoAtual = kBankOptions.first;
    String? nome;
    int? quantidade;
    String? senhaSaque;

    while (true) {
      final nomeController = TextEditingController(text: nomeAtual);
      final quantidadeController = TextEditingController(text: quantidadeAtual);
      final senhaSaqueController = TextEditingController(text: senhaAtual);
      final textTheme = Theme.of(context).textTheme;

      final dados = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (context, setLocalState) => AlertDialog(
            title: Text(
              'Criar novo desafio',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nomeController,
                    decoration: const InputDecoration(
                      labelText: 'Nome do desafio',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: quantidadeController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Quantidade de depósitos',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PasswordField(
                    controller: senhaSaqueController,
                    labelText: 'Senha para saque',
                    hintText: 'Defina a senha de saque deste desafio',
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: usarBanco,
                    title: Text(
                      'Usar instituição bancária',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Desative para marcar os depósitos manualmente no app.',
                      style: textTheme.bodyMedium?.copyWith(height: 1.25),
                    ),
                    onChanged: (value) {
                      setLocalState(() {
                        usarBanco = value;
                      });
                    },
                  ),
                  if (usarBanco) ...[
                    DropdownButtonFormField<BankOption>(
                      value: bancoAtual,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Instituição bancária',
                        border: OutlineInputBorder(),
                      ),
                      items: kBankOptions
                          .map(
                            (banco) => DropdownMenuItem<BankOption>(
                              value: banco,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Image.network(
                                        banco.logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                                  Icons.account_balance,
                                                  size: 20,
                                                ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      banco.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setLocalState(() => bancoAtual = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: bancoAtual.accentColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: bancoAtual.accentColor.withOpacity(0.24),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                bancoAtual.logoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.account_balance, size: 20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Depósito vinculado ao ${bancoAtual.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.account_balance_outlined),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sem instituição bancária. Os depósitos serão marcados manualmente no app.',
                              style: TextStyle(height: 1.25),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, {
                  'nome': nomeController.text,
                  'quantidade': quantidadeController.text,
                  'senhaSaque': senhaSaqueController.text,
                  'usarBanco': usarBanco,
                }),
                child: const Text('Criar'),
              ),
            ],
          ),
        ),
      );

      if (dados == null) return;

      nomeAtual = (dados['nome'] ?? '').toString().trim();
      quantidadeAtual = (dados['quantidade'] ?? '').toString().trim();
      senhaAtual = (dados['senhaSaque'] ?? '').toString().trim();
      usarBanco = (dados['usarBanco'] ?? usarBanco) == true;

      final quantidadeParse = int.tryParse(quantidadeAtual) ?? 0;

      if (nomeAtual.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe um nome para o desafio.')),
        );
        continue;
      }

      if (quantidadeParse <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informe uma quantidade válida de depósitos.'),
          ),
        );
        continue;
      }

      // Não exige senha obrigatória ao criar desafio

      final somaTotalReais = (quantidadeParse * (quantidadeParse + 1)) ~/ 2;
      final confirmarCriacao = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Confirmar criação do desafio'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nome do desafio: $nomeAtual'),
              const SizedBox(height: 8),
              Text(
                'Soma total dos depósitos: R\$ ${somaTotalReais.toString().replaceAll(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), r'$1.')}',
              ),
              const SizedBox(height: 8),
              Text('Senha digitada: $senhaAtual'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar para criar'),
            ),
          ],
        ),
      );

      if (confirmarCriacao == true) {
        nome = nomeAtual;
        quantidade = quantidadeParse;
        senhaSaque = senhaAtual;
        break;
      }
    }

    final nomeFinal = nome;
    final quantidadeFinal = quantidade;
    final senhaSaqueFinal = senhaSaque;
    final bancoFinal = usarBanco ? bancoAtual : null;

    final user = widget.auth.currentUser;
    if (user == null) return;

    final doc = _desafiosRef(user.uid).doc();
    await doc.set({
      'nome': nomeFinal,
      'quantidadeDepositos': quantidadeFinal,
      'listaDepositos': List.generate(quantidadeFinal, (_) => false),
      'total': 0,
      'codigoIdentificacao': doc.id,
      'isPadrao': false,
      'desafioCompartilhado': false,
      'ownerUid': user.uid,
      'desafioOrigemUid': user.uid,
      'desafioOrigemId': doc.id,
      'senhaSaque': senhaSaqueFinal,
      ..._camposBancoParaSalvar(bancoFinal),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String?> _dialogoSenhaSaque({
    required String titulo,
    required String acao,
  }) async {
    final controller = TextEditingController();
    final senha = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: _PasswordField(
          controller: controller,
          labelText: 'Senha de saque',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(acao),
          ),
        ],
      ),
    );

    final senhaLimpa = (senha ?? '').trim();
    // Permite senha em branco
    return senhaLimpa;
  }

  Future<void> alterarSenhaSaqueDesafio(DesafioResumo desafio) async {
    // Função removida: alterar senha de saque não está mais disponível.
    return;
  }

  Future<void> compartilharDesafio(DesafioResumo desafio) async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    if (desafio.isPadrao) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O desafio principal não possui compartilhamento.'),
        ),
      );
      return;
    }

    if (desafio.desafioCompartilhado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quem ingressa no desafio não pode compartilhá-lo novamente.',
          ),
        ),
      );
      return;
    }

    if (!_desafioPodeSerCompartilhado(
      isPadrao: desafio.isPadrao,
      desafioCompartilhado: desafio.desafioCompartilhado,
      ownerUid: desafio.ownerUid,
      desafioOrigemUid: desafio.desafioOrigemUid,
      userUid: user.uid,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Somente desafios criados por você podem ser compartilhados.',
          ),
        ),
      );
      return;
    }

    final docRef = _desafiosRef(user.uid).doc(desafio.id);
    final snapshot = await docRef.get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final bancoFields = _camposBancoDoDocumento(data);
    var codigo = (data['codigoCompartilhado'] ?? '').toString();
    if (codigo.isEmpty) {
      codigo = _gerarCodigoCompartilhamento();
    }
    var chaveEntradaDireta = (data['entradaDiretaCodigo'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    if (chaveEntradaDireta.isEmpty) {
      chaveEntradaDireta = _gerarChaveEntradaDireta();
    }
    final nome = (data['nome'] ?? 'Desafio').toString();
    final quantidade = (data['quantidadeDepositos'] as num?)?.toInt() ?? 200;
    var senhaSaque = (data['senhaSaque'] ?? '').toString();
    final ownerNome = await _obterNomePreferencialUsuario(user.uid);

    if (senhaSaque.isEmpty) {
      final senhaInformada = await _dialogoSenhaSaque(
        titulo: 'Defina a senha de saque antes de compartilhar',
        acao: 'Salvar',
      );
      if (senhaInformada == null) return;
      senhaSaque = senhaInformada;
    }

    await docRef.set({
      'desafioCompartilhado': true,
      'ownerUid': user.uid,
      'desafioOrigemUid': user.uid,
      'desafioOrigemId': desafio.id,
      'ownerNome': ownerNome,
      'statusParticipante': 'accepted',
      'codigoCompartilhado': codigo,
      'entradaDiretaCodigo': chaveEntradaDireta,
      'senhaSaque': senhaSaque,
      'compartilhadoAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'codigoIdentificacao': desafio.id,
    }, SetOptions(merge: true));

    await widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigo)
        .set({
          'codigo': codigo,
          'ownerUid': user.uid,
          'ownerNome': ownerNome,
          'desafioOrigemId': desafio.id,
          'desafioOrigemUid': user.uid,
          'codigoIdentificacao': desafio.id,
          'nome': nome,
          'quantidadeDepositos': quantidade,
          'entradaDiretaCodigo': chaveEntradaDireta,
          'senhaSaque': senhaSaque,
          ...bancoFields,
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    if (!mounted) return;
    final acao = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Código gerado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Compartilhe este código com quem vai ingressar:'),
            const SizedBox(height: 12),
            SelectableText(
              codigo,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text('Entrada direta (opcional, sem aprovação):'),
            const SizedBox(height: 6),
            SelectableText(
              chaveEntradaDireta,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'A senha de saque deve ser compartilhada pelo criador do desafio.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'senha'),
            child: const Text('Alterar senha de saque'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'fechar'),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );

    if (acao == 'senha') {
      // Removido: função de alterar senha de saque não está mais disponível.
    }
  }

  Future<void> entrarComCodigoCompartilhado() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final codigoController = TextEditingController();
    final chaveController = TextEditingController();
    final entrada = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Entrar em desafio compartilhado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codigoController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Código',
                hintText: 'Ex.: A1B2C3',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: chaveController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Chave de entrada direta (opcional)',
                hintText: 'Ex.: X7P4',
                helperText: 'Se informar a chave correta, entra sem aprovação.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, {
              'codigo': codigoController.text.trim().toUpperCase(),
              'chave': chaveController.text.trim().toUpperCase(),
            }),
            child: const Text('Entrar'),
          ),
        ],
      ),
    );

    final codigoLimpo = (entrada?['codigo'] ?? '').trim();
    final chaveEntradaDiretaInformada = (entrada?['chave'] ?? '').trim();
    if (codigoLimpo.isEmpty) return;

    final compartilhadoDoc = await widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoLimpo)
        .get();

    if (!mounted) return;
    if (!compartilhadoDoc.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Código inválido ou expirado.')),
      );
      return;
    }

    final data = compartilhadoDoc.data() ?? <String, dynamic>{};
    final bancoFields = _camposBancoDoDocumento(data);
    final ownerUid = _primeiroTextoNaoVazio([
      data['desafioOrigemUid'],
      data['ownerUid'],
    ]);
    if (ownerUid == user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esse código pertence a você.')),
      );
      return;
    }

    final nomeBase = (data['nome'] ?? 'Desafio compartilhado').toString();
    final nomeCompartilhado = nomeBase.endsWith(' (Compartilhado)')
        ? nomeBase
        : '$nomeBase (Compartilhado)';
    final quantidade = (data['quantidadeDepositos'] as num?)?.toInt() ?? 200;
    final senhaSaque = (data['senhaSaque'] ?? '').toString();
    final chaveEntradaDiretaEsperada = (data['entradaDiretaCodigo'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    final entradaDiretaSolicitada = chaveEntradaDiretaInformada.isNotEmpty;
    final entradaDiretaValida =
        entradaDiretaSolicitada &&
        chaveEntradaDiretaEsperada.isNotEmpty &&
        chaveEntradaDiretaInformada == chaveEntradaDiretaEsperada;

    if (entradaDiretaSolicitada && !entradaDiretaValida) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chave de entrada direta inválida para este código.'),
        ),
      );
      return;
    }

    final participantesRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoLimpo)
        .collection('participantes')
        .doc(user.uid);

    final participanteSnap = await participantesRef.get();
    final statusAtual = (participanteSnap.data()?['status'] ?? '').toString();
    if (statusAtual == 'accepted') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Você já foi aprovado neste desafio.')),
      );
      return;
    }

    if (statusAtual == 'pending' && !entradaDiretaValida) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sua solicitação já está aguardando aprovação.'),
        ),
      );
      return;
    }

    if (statusAtual.isNotEmpty && statusAtual != 'accepted') {
      try {
        await participantesRef.delete();
      } catch (_) {}
    }

    final jaExisteLocal = await _desafiosRef(user.uid)
        .where('desafioCompartilhado', isEqualTo: true)
        .where('codigoCompartilhado', isEqualTo: codigoLimpo)
        .limit(1)
        .get();

    List<bool> listaLocalExistente = const <bool>[];
    if (jaExisteLocal.docs.isNotEmpty) {
      final dadosLocais = jaExisteLocal.docs.first.data();
      final listaLocalBruta = List.of(
        dadosLocais['listaDepositos'] ?? dadosLocais['depositos'] ?? const [],
      );
      listaLocalExistente = List<bool>.filled(quantidade, false);
      for (var i = 0; i < min(listaLocalBruta.length, quantidade); i++) {
        listaLocalExistente[i] = listaLocalBruta[i] == true;
      }
    }

    final mergeResult = mergeSharedChallengeDeposits(
      quantidadeLocal: quantidade,
      listaLocal: listaLocalExistente,
      quantidadeRemota: (data['quantidadeDepositos'] as num?)?.toInt(),
      listaRemotaRaw: List.of(
        data['listaDepositos'] ?? data['depositos'] ?? const <dynamic>[],
      ),
    );
    final quantidadeSincronizada = mergeResult.quantidadeDepositos;
    final listaCompartilhada = mergeResult.listaDepositos;
    final totalCompartilhado = mergeResult.total;

    final nomeParticipante = await _obterNomePreferencialUsuario(user.uid);
    final emailParticipante = (user.email ?? '').trim().toLowerCase();
    final statusParticipacao = entradaDiretaValida ? 'accepted' : 'pending';

    if (statusParticipacao == 'pending' && ownerUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível identificar o criador deste desafio. Peça um novo código de compartilhamento.',
          ),
        ),
      );
      return;
    }

    await participantesRef.set({
      'uid': user.uid,
      'participanteUid': user.uid,
      'nome': nomeParticipante,
      'email': emailParticipante,
      'status': statusParticipacao,
      if (entradaDiretaValida) 'acceptedAt': FieldValue.serverTimestamp(),
      if (entradaDiretaValida)
        'entradaDiretaCodigo': chaveEntradaDiretaInformada,
      if (!entradaDiretaValida) 'requestedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final destinoLocal = jaExisteLocal.docs.isNotEmpty
        ? jaExisteLocal.docs.first.reference
        : _desafiosRef(user.uid).doc();

    await destinoLocal.set({
      'nome': nomeCompartilhado,
      'quantidadeDepositos': quantidadeSincronizada,
      'listaDepositos': listaCompartilhada,
      'total': totalCompartilhado,
      'isPadrao': false,
      'desafioCompartilhado': true,
      'codigoCompartilhado': codigoLimpo,
      'codigoIdentificacao': _primeiroTextoNaoVazio([
        data['codigoIdentificacao'],
        data['desafioOrigemId'],
        codigoLimpo,
      ]),
      'desafioOrigemId': (data['desafioOrigemId'] ?? '').toString(),
      'desafioOrigemUid': ownerUid,
      'ownerUid': ownerUid,
      'ownerNome': (data['ownerNome'] ?? '').toString(),
      'entradaDiretaCodigo': chaveEntradaDiretaEsperada,
      'senhaSaque': senhaSaque,
      ...bancoFields,
      'statusParticipante': statusParticipacao,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    unawaited(_recarregarDesafiosCompartilhadosVisiveis());

    if (statusParticipacao == 'pending' && ownerUid.isNotEmpty) {
      Object? ultimoErro;
      var notificacaoCriadorEnviada = false;

      for (var tentativa = 0; tentativa < 2; tentativa++) {
        try {
          await _notificarUsuario(
            uid: ownerUid,
            titulo: 'Novo participante',
            mensagem:
                '$nomeParticipante solicitou ingresso no desafio "$nomeBase".',
            tipo: 'novo_participante',
            extras: {
              'codigoCompartilhado': codigoLimpo,
              'participanteUid': user.uid,
              'participanteNome': nomeParticipante,
              'participanteEmail': emailParticipante,
            },
          );
          notificacaoCriadorEnviada = true;
          break;
        } catch (erro) {
          ultimoErro = erro;
        }
      }

      if (!notificacaoCriadorEnviada && kDebugMode) {
        debugPrint(
          'Falha ao notificar criador sobre novo participante: $ultimoErro',
        );
      }
    }

    if (!mounted) return;

    if (statusParticipacao == 'pending') {
      await _notificarUsuario(
        uid: user.uid,
        titulo: 'Solicitação enviada',
        mensagem:
            'Sua solicitação para entrar em "$nomeBase" foi enviada e está aguardando aprovação.',
        tipo: 'solicitacao_enviada',
        extras: {'codigoCompartilhado': codigoLimpo},
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitação enviada. Aguarde a aprovação do criador.'),
        ),
      );
      return;
    }

    await _notificarUsuario(
      uid: user.uid,
      titulo: 'Entrada confirmada',
      mensagem:
          'Você entrou diretamente no desafio "$nomeBase" e já pode interagir.',
      tipo: 'entrada_direta_confirmada',
      extras: {'codigoCompartilhado': codigoLimpo},
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Entrada direta confirmada. Você já pode usar o desafio.',
        ),
      ),
    );
  }

  Future<void> cancelarSolicitacaoDesafioCompartilhado(
    DesafioResumo desafio,
  ) async {
    if (!desafio.desafioCompartilhado || !desafio.isPending) return;

    final user = widget.auth.currentUser;
    if (user == null) return;

    final codigoCompartilhado = desafio.codigoCompartilhado.trim();
    if (codigoCompartilhado.isEmpty) return;

    final participanteRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado)
        .collection('participantes')
        .doc(user.uid);

    try {
      await participanteRef.delete();
    } catch (_) {}

    final desafiosPendentes = await _desafiosRef(user.uid)
        .where('desafioCompartilhado', isEqualTo: true)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .get();

    for (final doc in desafiosPendentes.docs) {
      await doc.reference.delete();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Solicitação cancelada.')));
  }

  Future<void> excluirDesafioCompartilhadoRecusado(
    DesafioResumo desafio,
  ) async {
    if (!desafio.desafioCompartilhado || !desafio.isRejected) return;

    final user = widget.auth.currentUser;
    if (user == null) return;

    final codigoCompartilhado = desafio.codigoCompartilhado.trim();
    if (codigoCompartilhado.isEmpty) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir desafio recusado'),
        content: Text(
          'Deseja excluir "$codigoCompartilhado" da sua lista de desafios?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final participanteRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado)
        .collection('participantes')
        .doc(user.uid);

    try {
      await participanteRef.delete();
    } catch (_) {}

    final desafiosRelacionados = await _desafiosRef(user.uid)
        .where('desafioCompartilhado', isEqualTo: true)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .get();

    for (final doc in desafiosRelacionados.docs) {
      await doc.reference.delete();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Desafio recusado removido da sua lista.')),
    );
  }

  Future<void> editarDesafio(
    DesafioResumo desafio, {
    required Future<void> Function() onAlterarSenha,
    required Future<void> Function() onExcluir,
  }) async {
    if (desafio.desafioCompartilhado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quem ingressa no desafio não pode editar seus dados.'),
        ),
      );
      return;
    }

    final nomeController = TextEditingController(text: desafio.nome);
    final quantidadeController = TextEditingController(
      text: desafio.quantidadeDepositos.toString(),
    );
    final bloquearCamposBasicos = desafio.isPadrao;

    final dados = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Editar desafio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bloquearCamposBasicos) ...[
              const Text(
                'No desafio principal, nome e quantidade de depósitos não podem ser alterados.',
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: nomeController,
              readOnly: bloquearCamposBasicos,
              decoration: const InputDecoration(labelText: 'Nome do desafio'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: quantidadeController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              readOnly: bloquearCamposBasicos,
              decoration: const InputDecoration(
                labelText: 'Quantidade de depósitos',
              ),
            ),
            const SizedBox(height: 24),
            if (!bloquearCamposBasicos) ...[
              ElevatedButton.icon(
                icon: const Icon(Icons.lock),
                label: const Text('Alterar senha de saque'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  await onAlterarSenha();
                },
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.delete),
                label: const Text('Excluir desafio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  await onExcluir();
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, {
              'nome': nomeController.text,
              'quantidade': quantidadeController.text,
            }),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (dados == null) return;

    final nome = bloquearCamposBasicos
        ? desafio.nome
        : (dados['nome'] ?? '').trim();
    final quantidade = bloquearCamposBasicos
        ? desafio.quantidadeDepositos
        : int.tryParse((dados['quantidade'] ?? '').trim()) ?? 0;

    if (!bloquearCamposBasicos) {
      if (nome.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe um nome para o desafio.')),
        );
        return;
      }

      if (quantidade <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informe uma quantidade válida de depósitos.'),
          ),
        );
        return;
      }
    }

    final user = widget.auth.currentUser;
    if (user == null) return;

    final doc = _desafiosRef(user.uid).doc(desafio.id);
    final snapshot = await doc.get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final listaBruta = List.of(data['listaDepositos'] ?? const <bool>[]);
    final listaAtual = List<bool>.from(listaBruta.map((e) => e == true));
    final marcados = listaAtual.where((d) => d).length;

    if (quantidade < marcados) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'A nova quantidade deve ser >= ao total já marcado ($marcados).',
          ),
        ),
      );
      return;
    }

    final novaLista = List<bool>.filled(quantidade, false);
    for (var i = 0; i < min(listaAtual.length, quantidade); i++) {
      novaLista[i] = listaAtual[i];
    }

    await doc.set({
      'nome': nome,
      'quantidadeDepositos': quantidade,
      'listaDepositos': novaLista,
      'total': novaLista.where((d) => d).length,
    }, SetOptions(merge: true));
  }

  Future<void> abrirDesafioPrincipal() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final doc = await _desafiosRef(user.uid).doc(desafioPadraoId).get();
    if (!doc.exists) {
      await garantirEstruturaDesafios();
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengePage(
          desafioId: desafioPadraoId,
          nomeInicial: 'Desafio principal',
          quantidadeDepositosInicial: 200,
          auth: widget.auth,
          firestore: widget.firestore,
        ),
      ),
    );

    if (!mounted) return;
    // Invalida cache de resumos compartilhados para sync após depositos
    await _invalidarCacheResumosCompartilhados();
    await _sincronizarResumoPerfilDoUsuario(
      firestore: widget.firestore,
      uid: user.uid,
    );
    await _carregarPerfilUsuario();
    if (mounted) setState(() {});
  }

  Future<void> sair() async {
    final user = widget.auth.currentUser;
    final prefs = await SharedPreferences.getInstance();

    if (user != null && user.isAnonymous) {
      try {
        await prefs.setBool(kAnonSoftLogoutKey, true);
      } catch (_) {}
      try {
        await prefs.remove(kTempLoginTimestamp);
        await prefs.remove(kTempLoginExpiresAt);
        await prefs.remove(kTempLoginTrustedNow);
        await prefs.remove(kTempLoginTrustedDeviceNow);
        await prefs.remove(kTempLoginEmProgressoKey);
      } catch (_) {}

      try {
        await _salvarBackupDadosAnonimosDoDispositivo(
          auth: widget.auth,
          firestore: widget.firestore,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {}
      try {
        await _aguardarPersistenciaBackup(
          widget.firestore,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {}
    } else {
      try {
        await prefs.remove(kAnonSoftLogoutKey);
      } catch (_) {}
    }

    try {
      await _definirPerfilTesteAtivo(false);
    } catch (_) {}

    try {
      await widget.auth.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.auth.currentUser;
    final userUid = user?.uid ?? '';
    // Força exibição dos ícones mesmo se user for nulo
    return Scaffold(
      appBar: AppBar(
        title: user == null
            ? const Text('Seus desafios')
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _usuarioDocRef(user.uid).snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data() ?? <String, dynamic>{};
                  final nome = (data['nome'] ?? _nomePerfil).toString().trim();
                  final foto = (data['fotoPerfilUrl'] ?? _fotoPerfilUrl)
                      .toString()
                      .trim();
                  final avatar = (data['avatarEmoji'] ?? _avatarEmojiPerfil)
                      .toString()
                      .trim();
                  final nivel = max(
                    (data['nivelMedalha'] as num?)?.toInt() ?? 1,
                    _nivelMedalhaPerfil,
                  );
                  final depositos = max(
                    (data['depositosMarcados'] as num?)?.toInt() ?? 0,
                    _depositosMarcadosPerfil,
                  );

                  return _buildAvatarMedalhado(
                    nome: nome.isNotEmpty
                        ? nome
                        : (user.isAnonymous ? 'login teste' : 'Seus desafios'),
                    fotoPerfilUrl: foto,
                    avatarEmoji: avatar.isEmpty ? _avatarEmojiPerfil : avatar,
                    nivelMedalha: nivel,
                    depositosMarcados: depositos,
                    radius: 16,
                    badgeOffset: const Offset(-2, -2),
                    badgeSize: 14,
                    badgeFontSize: 8,
                    badgeBorderWidth: 1.25,
                    onTapFotoPerfil: _abrirPerfilUsuario,
                  );
                },
              ),
        actions: [
          _buildAcaoRelogioTemporario(user),
          // Se user for nulo, mostra ícone sem badge
          if (user != null)
            StreamBuilder<int>(
              stream: _contadorNotificacoesNaoLidas(user.uid),
              builder: (context, snapshot) {
                final naoLidas = snapshot.data ?? 0;
                return IconButton(
                  tooltip: 'Notificações',
                  onPressed: _abrirPainelNotificacoes,
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_outlined),
                      if (naoLidas > 0)
                        Positioned(
                          right: -6,
                          top: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 16,
                            ),
                            child: Text(
                              naoLidas > 99 ? '99+' : naoLidas.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            )
          else
            IconButton(
              tooltip: 'Notificações',
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined),
            ),
          IconButton(
            tooltip: 'Preferências',
            icon: const Icon(Icons.tune),
            onPressed: _abrirPreferencias,
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: sair),
        ],
      ),
      body: carregando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  _buildAvisoLoginTemporario(user),
                  OutlinedButton(
                    onPressed: criarNovoDesafio,
                    child: const Text('Criar novo desafio'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: entrarComCodigoCompartilhado,
                    icon: const Icon(Icons.group_add),
                    label: const Text('Entrar com código'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Meus desafios',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GestureDetector(
                      onTapDown: (_) =>
                          _sessionManager.resetOnUserInteraction(),
                      onLongPress: () =>
                          _sessionManager.resetOnUserInteraction(),
                      onPanUpdate: (_) =>
                          _sessionManager.resetOnUserInteraction(),
                      behavior: HitTestBehavior.translucent,
                      child: RefreshIndicator(
                        onRefresh: _recarregarPainelPrincipal,
                        child: user == null
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 160),
                                  Center(
                                    child: Text('Usuário não autenticado.'),
                                  ),
                                ],
                              )
                            : StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>
                              >(
                                stream: _desafiosRef(user.uid)
                                    .orderBy('createdAt', descending: false)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return ListView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      children: const [
                                        SizedBox(height: 160),
                                        Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      ],
                                    );
                                  }

                                  final docs = snapshot.data?.docs ?? const [];
                                  final desafiosLocais = docs
                                      .map((doc) => DesafioResumo.fromDoc(doc))
                                      .toList();

                                  return FutureBuilder<List<DesafioResumo>>(
                                    future:
                                        _desafiosCompartilhadosFuture ??
                                        Future.value(const <DesafioResumo>[]),
                                    builder: (context, sharedSnapshot) {
                                      final desafiosPorChave =
                                          <String, DesafioResumo>{};

                                      String chaveDoDesafio(
                                        DesafioResumo desafio,
                                      ) {
                                        return desafio.desafioCompartilhado &&
                                                desafio
                                                    .codigoCompartilhado
                                                    .isNotEmpty
                                            ? 'shared:${desafio.codigoCompartilhado}'
                                            : 'local:${desafio.id}';
                                      }

                                      for (final desafioLocal
                                          in desafiosLocais) {
                                        desafiosPorChave[chaveDoDesafio(
                                              desafioLocal,
                                            )] =
                                            desafioLocal;
                                      }

                                      for (final desafioCompartilhado
                                          in sharedSnapshot.data ??
                                              const <DesafioResumo>[]) {
                                        desafiosPorChave[chaveDoDesafio(
                                              desafioCompartilhado,
                                            )] =
                                            desafioCompartilhado;
                                      }

                                      final desafios = desafiosPorChave.values
                                          .toList();

                                      if (desafios.isEmpty) {
                                        return ListView(
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          children: const [
                                            SizedBox(height: 160),
                                            Center(
                                              child: Text(
                                                'Nenhum desafio encontrado.',
                                              ),
                                            ),
                                          ],
                                        );
                                      }

                                      return ListView.separated(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        itemCount: desafios.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 8),
                                        itemBuilder: (_, index) {
                                          final desafio = desafios[index];
                                          final usuarioEhCriadorDoResumo =
                                              userUid.isNotEmpty &&
                                              ((desafio.ownerUid.isNotEmpty &&
                                                      desafio.ownerUid ==
                                                          userUid) ||
                                                  (desafio
                                                          .desafioOrigemUid
                                                          .isNotEmpty &&
                                                      desafio.desafioOrigemUid ==
                                                          userUid));
                                          final statusParticipante =
                                              usuarioEhCriadorDoResumo
                                              ? 'accepted'
                                              : desafio.statusParticipante;
                                          final acessoLiberado =
                                              statusParticipante == 'accepted';
                                          final isPending =
                                              statusParticipante == 'pending';
                                          final isRejected =
                                              statusParticipante == 'rejected';
                                          final resumoAoVivo =
                                              desafio.desafioCompartilhado &&
                                                  desafio
                                                      .codigoCompartilhado
                                                      .isNotEmpty
                                              ? _resumosCompartilhadosAoVivo[desafio
                                                    .codigoCompartilhado]
                                              : null;
                                          final totalDoCard =
                                              resumoAoVivo?.total ??
                                              desafio.total;
                                          final quantidadeDoCard =
                                              resumoAoVivo
                                                  ?.quantidadeDepositos ??
                                              desafio.quantidadeDepositos;
                                          final bancoNomeDoCard =
                                              resumoAoVivo
                                                      ?.bancoNome
                                                      .isNotEmpty ==
                                                  true
                                              ? resumoAoVivo!.bancoNome
                                              : desafio.bancoNome;
                                          final quantidadeParticipantesDoCard =
                                              desafio.quantidadeParticipantes;

                                          return Card(
                                            child: ListTile(
                                              title: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(desafio.nome),
                                                  if (desafio
                                                      .desafioCompartilhado) ...[
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      'Desafio compartilhado • ${quantidadeParticipantesDoCard == 1 ? '1 participante' : '$quantidadeParticipantesDoCard participantes'}',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .deepOrange
                                                            .shade700,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              subtitle: Text(
                                                acessoLiberado
                                                    ? 'Progresso: $totalDoCard/$quantidadeDoCard • Banco: $bancoNomeDoCard'
                                                    : _mensagemAcessoBloqueadoPorStatus(
                                                        statusParticipante,
                                                      ),
                                              ),
                                              trailing: isPending
                                                  ? TextButton(
                                                      onPressed: () async {
                                                        await cancelarSolicitacaoDesafioCompartilhado(
                                                          desafio,
                                                        );
                                                      },
                                                      child: const Text(
                                                        'Cancelar',
                                                      ),
                                                    )
                                                  : isRejected
                                                  ? TextButton(
                                                      onPressed: () async {
                                                        await excluirDesafioCompartilhadoRecusado(
                                                          desafio,
                                                        );
                                                      },
                                                      child: const Text(
                                                        'Excluir',
                                                      ),
                                                    )
                                                  : null,
                                              onTap: () async {
                                                if (!acessoLiberado) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        _mensagemAcessoBloqueadoPorStatus(
                                                          statusParticipante,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                  return;
                                                }

                                                _sessionManager
                                                    .resetOnUserInteraction();
                                                await Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => ChallengePage(
                                                      desafioId: desafio.id,
                                                      nomeInicial: desafio.nome,
                                                      quantidadeDepositosInicial:
                                                          quantidadeDoCard,
                                                      auth: widget.auth,
                                                      firestore:
                                                          widget.firestore,
                                                    ),
                                                  ),
                                                );
                                                if (!context.mounted) return;
                                                final currentUser =
                                                    widget.auth.currentUser;
                                                if (currentUser != null) {
                                                  // Invalida cache de resumos compartilhados
                                                  // para forçar recarregamento dos dados após depositos
                                                  await _invalidarCacheResumosCompartilhados();
                                                  await _sincronizarResumoPerfilDoUsuario(
                                                    firestore: widget.firestore,
                                                    uid: currentUser.uid,
                                                  );
                                                  await _carregarPerfilUsuario();
                                                  if (mounted) {
                                                    setState(() {});
                                                  }
                                                }
                                              },
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PerfilUsuarioPage extends StatefulWidget {
  const _PerfilUsuarioPage({
    required this.auth,
    required this.firestore,
    required this.abrirEditarPerfil,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final Future<void> Function() abrirEditarPerfil;

  @override
  State<_PerfilUsuarioPage> createState() => _PerfilUsuarioPageState();
}

class _PerfilUsuarioPageState extends State<_PerfilUsuarioPage> {
  String _textoOuPadrao(Object? valor, String padrao) {
    final texto = (valor ?? '').toString().trim();
    return texto.isNotEmpty ? texto : padrao;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_sincronizarResumoPerfil());
  }

  Future<void> _sincronizarResumoPerfil() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    await _sincronizarResumoPerfilDoUsuario(
      firestore: widget.firestore,
      uid: user.uid,
    );
  }

  DocumentReference<Map<String, dynamic>> _usuarioDocRef(String uid) {
    return widget.firestore.collection('usuarios').doc(uid);
  }

  Widget _buildLinhaInformacao(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(
    BuildContext context, {
    required String nome,
    required String email,
    required String fotoPerfilUrl,
    required String avatarEmoji,
    required int nivelMedalha,
    required int depositosMarcados,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF091B31),
            colorScheme.primary,
            const Color(0xFF0F766E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.2),
            blurRadius: 18,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Center(
            child: _buildAvatarMedalha(
              fotoPerfilUrl: fotoPerfilUrl,
              avatarEmoji: avatarEmoji,
              nivelMedalha: nivelMedalha,
              radius: 86,
              badgeAlignment: Alignment.bottomCenter,
              badgeOffset: const Offset(0, 6),
              badgeSize: 36,
              badgeFontSize: 18,
              badgeBorderWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            nome,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            email,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _BadgeTexto(label: 'Nível $nivelMedalha'),
              _BadgeTexto(label: '$depositosMarcados depósitos'),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'perfil_usuario',
      titulo: 'Seu perfil',
      mensagem:
          'Aqui você confere seus dados públicos, resume sua conta e acessa a edição do perfil.',
      destaques: const [
        'O cartão principal mostra nome, e-mail, avatar e medalha atual.',
        'Use o botão de editar para atualizar foto, contatos e campos complementares.',
        'O resumo pode ser copiado e compartilhado a qualquer momento.',
      ],
    );

    final user = widget.auth.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          title: const Text('Meu perfil'),
        ),
        body: const Center(child: Text('Usuário não autenticado.')),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('Meu perfil'),
        actions: [
          IconButton(
            tooltip: 'Compartilhar perfil',
            icon: const Icon(Icons.share_outlined),
            onPressed: () async {
              final currentUser = widget.auth.currentUser;
              if (currentUser == null) return;

              final snapshot = await widget.firestore
                  .collection('usuarios')
                  .doc(currentUser.uid)
                  .get();
              final data = snapshot.data() ?? <String, dynamic>{};
              final nome = _textoOuPadrao(
                data['nome'],
                _textoOuPadrao(currentUser.displayName, 'Seu perfil'),
              );
              final emailAtual = _textoOuPadrao(
                data['email'],
                _textoOuPadrao(currentUser.email, 'Sem e-mail configurado'),
              );
              final telefoneAtual = _textoOuPadrao(
                data['telefone'],
                'Sem telefone cadastrado',
              );
              final avatarEmoji = _textoOuPadrao(data['avatarEmoji'], '🙂');
              final nivelMedalha = (data['nivelMedalha'] as num?)?.toInt() ?? 1;
              final depositosMarcados =
                  (data['depositosMarcados'] as num?)?.toInt() ?? 0;

              final resumo = StringBuffer()
                ..writeln('Perfil de $nome')
                ..writeln('E-mail: $emailAtual')
                ..writeln('Telefone: $telefoneAtual')
                ..writeln('Avatar: $avatarEmoji')
                ..writeln('Nível: $nivelMedalha')
                ..writeln('Depósitos marcados: $depositosMarcados');

              await Clipboard.setData(ClipboardData(text: resumo.toString()));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Resumo do perfil copiado.')),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _sincronizarResumoPerfil();
          if (mounted) {
            setState(() {});
          }
        },
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _usuarioDocRef(user.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError && !snapshot.hasData) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Text(
                    'Não foi possível carregar o perfil agora. Tente novamente em instantes.',
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            }

            final data = snapshot.data?.data() ?? <String, dynamic>{};
            final nome = _textoOuPadrao(
              data['nome'],
              _textoOuPadrao(user.displayName, 'Seu perfil'),
            );
            final email = _textoOuPadrao(
              data['email'],
              _textoOuPadrao(user.email, 'Sem e-mail configurado'),
            );
            final telefone = _textoOuPadrao(
              data['telefone'],
              'Sem telefone cadastrado',
            );
            final fotoPerfilUrl = _textoOuPadrao(
              data['fotoPerfilUrl'],
              _textoOuPadrao(user.photoURL, ''),
            );
            final avatarEmoji = _textoOuPadrao(data['avatarEmoji'], '🙂');
            final sexo = _textoOuPadrao(data['sexo'], 'Prefiro não informar');
            final idade = _textoOuPadrao(data['idade'], 'Não informado');
            final pais = _textoOuPadrao(data['pais'], 'Não informado');
            final estado = _textoOuPadrao(data['estado'], 'Não informado');
            final cidade = _textoOuPadrao(data['cidade'], 'Não informado');
            final profissao = _textoOuPadrao(
              data['profissao'],
              'Não informado',
            );
            final rendaMedia = _textoOuPadrao(
              data['rendaMedia'],
              'Não informado',
            );
            final nivelMedalha = (data['nivelMedalha'] as num?)?.toInt() ?? 1;
            final depositosMarcados =
                (data['depositosMarcados'] as num?)?.toInt() ?? 0;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHero(
                        context,
                        nome: nome,
                        email: email,
                        fotoPerfilUrl: fotoPerfilUrl,
                        avatarEmoji: avatarEmoji,
                        nivelMedalha: nivelMedalha,
                        depositosMarcados: depositosMarcados,
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Dados pessoais',
                        subtitulo:
                            'Informações principais exibidas no seu perfil.',
                        child: Column(
                          children: [
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.person_outline,
                              label: 'Nome',
                              value: nome,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.email_outlined,
                              label: 'E-mail',
                              value: email,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.phone_outlined,
                              label: 'Telefone',
                              value: telefone,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.emoji_emotions_outlined,
                              label: 'Avatar',
                              value: avatarEmoji,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.wc_outlined,
                              label: 'Sexo',
                              value: sexo,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Perfil complementar',
                        subtitulo:
                            'Dados usados para personalizar a experiência do app.',
                        child: Column(
                          children: [
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.cake_outlined,
                              label: 'Idade',
                              value: idade,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.public_outlined,
                              label: 'País',
                              value: pais,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.location_city_outlined,
                              label: 'Estado / cidade',
                              value: '$estado / $cidade',
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.work_outline,
                              label: 'Profissão',
                              value: profissao,
                            ),
                            const Divider(height: 1),
                            _buildLinhaInformacao(
                              context,
                              icon: Icons.savings_outlined,
                              label: 'Renda média',
                              value: rendaMedia,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Resumo da conta',
                        subtitulo:
                            'Medalhas e depósitos continuam sincronizados com seu histórico.',
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                      .withOpacity(0.45),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Medalha atual'),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Nível $nivelMedalha',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer
                                      .withOpacity(0.42),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Depósitos marcados'),
                                    const SizedBox(height: 8),
                                    Text(
                                      depositosMarcados.toString(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () async {
                          await widget.abrirEditarPerfil();
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar perfil'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EditarPerfilPage extends StatefulWidget {
  const _EditarPerfilPage({
    required this.auth,
    required this.firestore,
    required this.nomeInicial,
    required this.emailInicial,
    required this.telefoneInicial,
    required this.fotoPerfilUrlInicial,
    required this.avatarEmojiInicial,
    required this.sexoInicial,
    required this.idadeInicial,
    required this.paisInicial,
    required this.estadoInicial,
    required this.cidadeInicial,
    required this.profissaoInicial,
    required this.rendaMediaInicial,
    required this.nivelMedalhaInicial,
    required this.depositosMarcadosInicial,
    required this.escolherOrigemImagem,
    required this.selecionarImagemProcessada,
    required this.uploadFotoPerfil,
    required this.validarAlteracoesPorEmail,
    required this.validarAlteracoesPorTelefone,
    required this.escolherAvatarEmojiPerfil,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final String nomeInicial;
  final String emailInicial;
  final String telefoneInicial;
  final String fotoPerfilUrlInicial;
  final String avatarEmojiInicial;
  final String sexoInicial;
  final String idadeInicial;
  final String paisInicial;
  final String estadoInicial;
  final String cidadeInicial;
  final String profissaoInicial;
  final String rendaMediaInicial;
  final int nivelMedalhaInicial;
  final int depositosMarcadosInicial;
  final Future<ImageSource?> Function() escolherOrigemImagem;
  final Future<Uint8List?> Function(ImageSource source)
  selecionarImagemProcessada;
  final Future<String?> Function(Uint8List bytes) uploadFotoPerfil;
  final Future<bool> Function() validarAlteracoesPorEmail;
  final Future<bool> Function(String telefone) validarAlteracoesPorTelefone;
  final Future<String?> Function(String avatarAtual) escolherAvatarEmojiPerfil;

  @override
  State<_EditarPerfilPage> createState() => _EditarPerfilPageState();
}

class _EditarPerfilPageState extends State<_EditarPerfilPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _idadeController = TextEditingController();
  final TextEditingController _paisController = TextEditingController();
  final TextEditingController _estadoController = TextEditingController();
  final TextEditingController _cidadeController = TextEditingController();
  final TextEditingController _profissaoController = TextEditingController();
  final TextEditingController _rendaMediaController = TextEditingController();

  String _fotoPerfilUrl = '';
  String _avatarEmoji = '🙂';
  String _sexoSelecionado = 'Prefiro não informar';
  bool _salvando = false;
  bool _excluindoConta = false;

  @override
  void initState() {
    super.initState();
    _nomeController.text = widget.nomeInicial;
    _emailController.text = widget.emailInicial;
    _telefoneController.text = widget.telefoneInicial;
    _idadeController.text = widget.idadeInicial;
    _paisController.text = widget.paisInicial;
    _estadoController.text = widget.estadoInicial;
    _cidadeController.text = widget.cidadeInicial;
    _profissaoController.text = widget.profissaoInicial;
    _rendaMediaController.text = widget.rendaMediaInicial;
    _fotoPerfilUrl = widget.fotoPerfilUrlInicial;
    _avatarEmoji = widget.avatarEmojiInicial.isNotEmpty
        ? widget.avatarEmojiInicial
        : '🙂';
    _sexoSelecionado = widget.sexoInicial.isNotEmpty
        ? widget.sexoInicial
        : 'Prefiro não informar';
    _dispararOnboardingPrimeiroAcesso(
      context,
      chave: 'editar_perfil',
      titulo: 'Edição de perfil',
      mensagem:
          'Atualize seus dados pessoais, foto e avatar sem perder o histórico já salvo.',
      destaques: const [
        'Troque foto e emoji antes de salvar as alterações.',
        'Mudanças em e-mail e telefone podem exigir validação adicional.',
        'Os campos de localização e profissão ajudam a personalizar a experiência.',
      ],
    );
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _idadeController.dispose();
    _paisController.dispose();
    _estadoController.dispose();
    _cidadeController.dispose();
    _profissaoController.dispose();
    _rendaMediaController.dispose();
    super.dispose();
  }

  String _formatarTelefone(String telefone) {
    final limpo = telefone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (limpo.isEmpty) return '';
    if (limpo.startsWith('+55')) return limpo;
    if (limpo.startsWith('55')) return '+$limpo';
    return '+55$limpo';
  }

  String _mensagemErroTrocaFoto(Object erro) {
    if (erro is PlatformException) {
      final code = erro.code.toLowerCase();
      if (code.contains('camera_access_denied') ||
          code.contains('camera_access_restricted')) {
        return 'Permissao de camera negada. Libere nas configuracoes.';
      }
      if (code.contains('photo_access_denied') ||
          code.contains('photo_access_restricted')) {
        return 'Permissao da galeria negada. Libere nas configuracoes.';
      }
      if (code.contains('no_available_camera')) {
        return 'Nenhuma camera disponivel neste dispositivo.';
      }

      final mensagem = (erro.message ?? '').trim();
      if (mensagem.isNotEmpty) {
        return mensagem;
      }

      return 'Nao foi possivel selecionar a imagem.';
    }

    if (erro is FirebaseException) {
      switch (erro.code) {
        case 'permission-denied':
          return 'Sem permissao para enviar foto. Verifique as regras do Firebase Storage.';
        case 'unauthenticated':
          return 'Sua sessao expirou. Faca login novamente para enviar a foto.';
        case 'canceled':
          return 'Envio da imagem cancelado.';
        case 'retry-limit-exceeded':
        case 'network-request-failed':
          return 'Sem conexao para enviar a foto. Tente novamente.';
        case 'quota-exceeded':
          return 'Limite de armazenamento atingido. Tente novamente mais tarde.';
      }

      final mensagem = (erro.message ?? '').trim();
      if (mensagem.isNotEmpty) {
        return 'Falha ao enviar imagem: $mensagem';
      }

      return 'Falha ao enviar imagem de perfil.';
    }

    return 'Nao foi possivel atualizar a foto de perfil.';
  }

  Future<void> _persistirFotoPerfilNoFirebase(String fotoUrl) async {
    final authUser = widget.auth.currentUser;
    if (authUser == null) return;

    try {
      await authUser.updatePhotoURL(fotoUrl);
    } catch (_) {}

    await widget.firestore.collection('usuarios').doc(authUser.uid).set({
      'fotoPerfilUrl': fotoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (authUser.isAnonymous && await _perfilTesteEstaAtivo()) {
      try {
        await widget.firestore.waitForPendingWrites().timeout(
          const Duration(seconds: 8),
        );
      } catch (_) {}

      try {
        await _salvarBackupDadosAnonimosDoDispositivo(
          auth: widget.auth,
          firestore: widget.firestore,
        );
      } catch (_) {}
    }
  }

  Future<void> _trocarFotoPerfil() async {
    if (_salvando) return;

    final origem = await widget.escolherOrigemImagem();
    if (origem == null) return;

    if (!mounted) return;
    setState(() {
      _salvando = true;
    });

    try {
      final imagemProcessada = await widget.selecionarImagemProcessada(origem);
      if (imagemProcessada == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nao foi possivel processar esta imagem. Tente escolher outra foto.',
            ),
          ),
        );
        return;
      }

      final contentType = _contentTypeImagemPorBytes(imagemProcessada);
      final fotoFallbackDataUri = _fotoPerfilDataUri(
        imagemProcessada,
        contentType,
      );

      String? novaUrl;
      try {
        novaUrl = await widget.uploadFotoPerfil(imagemProcessada);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _fotoPerfilUrl = fotoFallbackDataUri;
        });
        final motivo = _mensagemErroTrocaFoto(e);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Upload indisponivel ($motivo). A foto foi aplicada no perfil e sera salva ao confirmar.',
            ),
          ),
        );
        return;
      }

      if (novaUrl == null || novaUrl.trim().isEmpty) {
        if (!mounted) return;
        final fotoFallbackParaSalvar = fotoFallbackDataUri;
        setState(() {
          _fotoPerfilUrl = fotoFallbackParaSalvar;
        });
        try {
          await _persistirFotoPerfilNoFirebase(fotoFallbackParaSalvar);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Upload sem retorno. A foto foi salva no Firebase e aplicada no perfil.',
              ),
            ),
          );
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Upload sem retorno. A foto foi aplicada no perfil, mas nao foi possivel salvar no Firebase: ${_mensagemErroTrocaFoto(e)}',
              ),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      final novaUrlConfirmada = novaUrl;
      setState(() {
        _fotoPerfilUrl = novaUrlConfirmada;
      });
      if (novaUrlConfirmada.startsWith('data:image')) {
        try {
          await _persistirFotoPerfilNoFirebase(novaUrlConfirmada);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Upload indisponivel. A foto foi salva no Firebase e aplicada no perfil.',
              ),
            ),
          );
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Upload indisponivel. A foto foi aplicada no perfil, mas nao foi possivel salvar no Firebase: ${_mensagemErroTrocaFoto(e)}',
              ),
            ),
          );
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Foto carregada. Toque em "Salvar alteracoes" para concluir.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_mensagemErroTrocaFoto(e))));
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  Future<void> _trocarAvatarEmoji() async {
    if (_salvando) return;

    final novoEmoji = await widget.escolherAvatarEmojiPerfil(_avatarEmoji);
    if (!mounted || novoEmoji == null || novoEmoji.isEmpty) return;

    setState(() {
      _avatarEmoji = novoEmoji;
    });
  }

  Future<void> _salvarPerfil() async {
    final nome = _nomeController.text.trim();
    final email = _emailController.text.trim();
    final telefoneTexto = _telefoneController.text.trim();
    final telefoneFormatado = _formatarTelefone(telefoneTexto);
    final idade = _idadeController.text.trim();
    final authUser = widget.auth.currentUser;

    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum usuário autenticado.')),
      );
      return;
    }

    if (email.isNotEmpty && !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um e-mail válido.')),
      );
      return;
    }

    if (telefoneTexto.isNotEmpty && telefoneFormatado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um telefone válido.')),
      );
      return;
    }

    if (idade.isNotEmpty && int.tryParse(idade) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A idade precisa ser numérica.')),
      );
      return;
    }

    final emailAlterado = email != widget.emailInicial.trim();
    final telefoneAlterado =
        telefoneFormatado != _formatarTelefone(widget.telefoneInicial);

    if (telefoneAlterado && telefoneFormatado.isNotEmpty) {
      final validouTelefone = await widget.validarAlteracoesPorTelefone(
        telefoneFormatado,
      );
      if (!validouTelefone) return;
    }

    if (emailAlterado && (authUser.email ?? '').isNotEmpty) {
      final validouEmail = await widget.validarAlteracoesPorEmail();
      if (!validouEmail) return;
    }

    final camposAlterados = <String>[];
    if (nome != widget.nomeInicial.trim()) camposAlterados.add('nome');
    if (email != widget.emailInicial.trim()) camposAlterados.add('e-mail');
    if (telefoneFormatado != _formatarTelefone(widget.telefoneInicial)) {
      camposAlterados.add('telefone');
    }
    if (_fotoPerfilUrl != widget.fotoPerfilUrlInicial) {
      camposAlterados.add('foto de perfil');
    }
    if (_avatarEmoji != widget.avatarEmojiInicial) {
      camposAlterados.add('avatar');
    }
    if (_sexoSelecionado != widget.sexoInicial) {
      camposAlterados.add('sexo');
    }
    if (idade != widget.idadeInicial.trim()) camposAlterados.add('idade');
    if (_paisController.text.trim() != widget.paisInicial.trim()) {
      camposAlterados.add('país');
    }
    if (_estadoController.text.trim() != widget.estadoInicial.trim() ||
        _cidadeController.text.trim() != widget.cidadeInicial.trim()) {
      camposAlterados.add('localização');
    }
    if (_profissaoController.text.trim() != widget.profissaoInicial.trim()) {
      camposAlterados.add('profissão');
    }
    if (_rendaMediaController.text.trim() != widget.rendaMediaInicial.trim()) {
      camposAlterados.add('renda média');
    }

    if (!mounted) return;
    setState(() {
      _salvando = true;
    });

    try {
      if (authUser.displayName != nome) {
        await authUser.updateDisplayName(nome);
      }
      await widget.firestore.collection('usuarios').doc(authUser.uid).set({
        'nome': nome,
        'email': email,
        'telefone': telefoneTexto.isEmpty ? '' : telefoneFormatado,
        'fotoPerfilUrl': _fotoPerfilUrl,
        'avatarEmoji': _avatarEmoji,
        'sexo': _sexoSelecionado,
        'idade': idade,
        'pais': _paisController.text.trim(),
        'estado': _estadoController.text.trim(),
        'cidade': _cidadeController.text.trim(),
        'profissao': _profissaoController.text.trim(),
        'rendaMedia': _rendaMediaController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (authUser.isAnonymous && await _perfilTesteEstaAtivo()) {
        try {
          await widget.firestore.waitForPendingWrites().timeout(
            const Duration(seconds: 8),
          );
        } catch (_) {}

        try {
          await _salvarBackupDadosAnonimosDoDispositivo(
            auth: widget.auth,
            firestore: widget.firestore,
          );
        } catch (_) {}
      }

      if (camposAlterados.isNotEmpty) {
        await _notificarUsuarioDoApp(
          uid: authUser.uid,
          titulo: 'Perfil atualizado',
          mensagem:
              'Seu perfil foi atualizado. Alterações: ${camposAlterados.join(', ')}.',
          tipo: 'perfil_atualizado',
          payload: {'camposAlterados': camposAlterados},
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Falha ao salvar perfil: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  Future<void> _excluirConta() async {
    if (_salvando || _excluindoConta) return;

    final authUser = widget.auth.currentUser;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum usuário autenticado.')),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Excluir conta'),
        content: const Text(
          'Esta ação é irreversível. Todos os seus dados serão removidos do Firebase, o vínculo deste dispositivo será apagado e a conta não poderá ser recuperada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Excluir conta'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    if (!mounted) return;
    setState(() {
      _excluindoConta = true;
    });

    try {
      await _limparDadosUsuarioNoFirebase(
        user: authUser,
        firestore: widget.firestore,
      );

      try {
        await authUser.delete();
      } catch (_) {
        await widget.auth.signOut();
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomePage()),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Falha ao excluir conta: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _excluindoConta = false;
        });
      }
    }
  }

  Widget _buildHero(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final avatarImage = _fotoPerfilImageProvider(_fotoPerfilUrl);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF091B31),
            colorScheme.primary,
            const Color(0xFF0F766E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.2),
            blurRadius: 18,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundImage: avatarImage,
                backgroundColor: Colors.white.withOpacity(0.14),
                child: avatarImage == null
                    ? Text(_avatarEmoji, style: const TextStyle(fontSize: 30))
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit, size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Editar perfil',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Atualize seus dados pessoais, foto, emoji e contatos sem perder o histórico do usuário.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BadgeTexto(label: 'Nível ${widget.nivelMedalhaInicial}'),
                    _BadgeTexto(
                      label: '${widget.depositosMarcadosInicial} depósitos',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSexoChip(String valor) {
    final selecionado = _sexoSelecionado == valor;
    return ChoiceChip(
      label: Text(valor),
      selected: selecionado,
      onSelected: (_) {
        setState(() {
          _sexoSelecionado = valor;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final avatarImagemEdicao = _fotoPerfilImageProvider(_fotoPerfilUrl);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('Editar perfil'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF081B31),
              colorScheme.primary,
              const Color(0xFF0F766E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHero(context),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Foto e identidade',
                        subtitulo:
                            'Escolha uma foto de perfil ou um emoji para representar sua conta.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 34,
                                  backgroundImage: avatarImagemEdicao,
                                  backgroundColor:
                                      theme.colorScheme.surfaceVariant,
                                  child: avatarImagemEdicao == null
                                      ? Text(
                                          _avatarEmoji,
                                          style: const TextStyle(fontSize: 28),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.nomeInicial.isNotEmpty
                                            ? widget.nomeInicial
                                            : 'Seu perfil',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.emailInicial.isNotEmpty
                                            ? widget.emailInicial
                                            : 'Sem e-mail configurado',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _salvando
                                      ? null
                                      : _trocarFotoPerfil,
                                  icon: const Icon(Icons.image_outlined),
                                  label: const Text('Adicionar/alterar foto'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _salvando
                                      ? null
                                      : _trocarAvatarEmoji,
                                  icon: const Icon(
                                    Icons.emoji_emotions_outlined,
                                  ),
                                  label: const Text('Trocar emoji'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Dados do perfil',
                        subtitulo:
                            'Todos os campos abaixo podem ser editados conforme sua necessidade.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nomeController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _campoFormulario(
                                context,
                                label: 'Nome',
                                hintText: 'Nome do perfil',
                                icon: Icons.person_outline,
                              ),
                              validator: (value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return 'Informe o nome do perfil.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _campoFormulario(
                                context,
                                label: 'E-mail',
                                hintText: 'seu@email.com',
                                icon: Icons.email_outlined,
                              ),
                              validator: (value) {
                                final texto = (value ?? '').trim();
                                if (texto.isNotEmpty && !texto.contains('@')) {
                                  return 'Informe um e-mail válido.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _telefoneController,
                              keyboardType: TextInputType.phone,
                              decoration: _campoFormulario(
                                context,
                                label: 'Telefone',
                                hintText: '11 98765-4321',
                                icon: Icons.phone_outlined,
                              ),
                              validator: (value) {
                                final texto = (value ?? '').trim();
                                if (texto.isNotEmpty &&
                                    _formatarTelefone(texto).isEmpty) {
                                  return 'Informe um telefone válido.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _buildSexoChip('Prefiro não informar'),
                                _buildSexoChip('Feminino'),
                                _buildSexoChip('Masculino'),
                                _buildSexoChip('Outro'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _idadeController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _campoFormulario(
                                context,
                                label: 'Idade',
                                hintText: 'Ex.: 29',
                                icon: Icons.cake_outlined,
                              ),
                              validator: (value) {
                                final texto = (value ?? '').trim();
                                if (texto.isNotEmpty &&
                                    int.tryParse(texto) == null) {
                                  return 'A idade precisa ser numérica.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _paisController,
                              decoration: _campoFormulario(
                                context,
                                label: 'País',
                                hintText: 'Brasil',
                                icon: Icons.public_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _estadoController,
                                    decoration: _campoFormulario(
                                      context,
                                      label: 'Estado',
                                      hintText: 'SP',
                                      icon: Icons.map_outlined,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _cidadeController,
                                    decoration: _campoFormulario(
                                      context,
                                      label: 'Cidade',
                                      hintText: 'São Paulo',
                                      icon: Icons.location_city_outlined,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _profissaoController,
                              decoration: _campoFormulario(
                                context,
                                label: 'Profissão',
                                hintText: 'Analista, estudante, autônomo...',
                                icon: Icons.work_outline,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _rendaMediaController,
                              decoration: _campoFormulario(
                                context,
                                label: 'Renda média',
                                hintText: r'Ex.: R$ 3.000',
                                icon: Icons.savings_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _secaoFormulario(
                        context,
                        titulo: 'Resumo atual',
                        subtitulo:
                            'As medalhas e os depósitos continuam sincronizados com o histórico.',
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer
                                      .withOpacity(0.45),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Medalha atual'),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Nível ${widget.nivelMedalhaInicial}',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondaryContainer
                                      .withOpacity(0.42),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Depósitos marcados'),
                                    const SizedBox(height: 8),
                                    Text(
                                      widget.depositosMarcadosInicial
                                          .toString(),
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: (_salvando || _excluindoConta)
                            ? null
                            : _salvarPerfil,
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _salvando ? 'Salvando...' : 'Salvar alterações',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: (_salvando || _excluindoConta)
                            ? null
                            : _excluirConta,
                        icon: _excluindoConta
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_forever_outlined),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                        label: Text(
                          _excluindoConta
                              ? 'Excluindo conta...'
                              : 'Excluir conta',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChallengePage extends StatefulWidget {
  ChallengePage({
    super.key,
    required this.desafioId,
    required this.nomeInicial,
    required this.quantidadeDepositosInicial,
    this.abrirFluxoDepositoAoAbrir = false,
    this.sugestaoValorCentavos,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : auth = auth ?? FirebaseAuth.instance,
       firestore = firestore ?? FirebaseFirestore.instance;

  final String desafioId;
  final String nomeInicial;
  final int quantidadeDepositosInicial;
  final bool abrirFluxoDepositoAoAbrir;
  final int? sugestaoValorCentavos;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late String nomeDesafio;
  late int quantidadeDepositos;
  List<bool> depositos = <bool>[];
  int total = 0;
  int excedenteCentavos = 0;
  bool carregando = true;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _desafioCompartilhadoSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _participanteCompartilhadoSubscription;
  String _codigoCompartilhadoMonitorado = '';
  DateTime? _ultimoResetCompartilhadoAt;
  Timer? _timerFraseMotivacionalAutomatica;
  String _bancoId = '';
  String _bancoNome = kSemInstituicaoBancaria;
  String _bancoLogoUrl = '';
  String _bancoAppUri = '';
  String _bancoFallbackUrl = '';
  bool _aguardandoConfirmacaoDeposito = false;
  int? _indiceDepositoPendente;

  // Novas funcionalidades - Fases 1+
  List<Achievement> achievements = defaultAchievements;
  List<SaqueHistorico> historicoSaques = [];
  late AnimationController _progressAnimController;
  late AnimationController _sugestaoAnimController;
  late Animation<double> _sugestaoPulseAnimation;
  final Set<String> _achievementsDesbloqueados = <String>{};
  int totalValorPossivel = 0; // Soma de 1 a 200 = 20.100
  String _tipoRendimentoSelecionado = 'cdi';
  double _mesesRendimento = 12;
  bool _isPadrao = false;
  bool _desafioCompartilhado = false;
  String _codigoCompartilhado = '';
  String _codigoIdentificacao = '';
  String _ownerUid = '';
  String _desafioOrigemUid = '';
  String _desafioOrigemId = '';
  String _statusParticipante = 'accepted';
  String _senhaSaque = '';
  bool _solicitandoSenhaPadrao = false;
  bool _fluxoDepositoInicialDisparado = false;
  final List<String> _frasesMotivacionais = const [
    'Deposite R\$ 50 hoje para acelerar \u{1F680}',
    'Mais um passo hoje, mais perto do objetivo \u{1F4AA}',
    'Pequenos depósitos, grandes resultados \u{1F4C8}',
    'Que tal adiantar o desafio hoje? \u{1F609}',
    'Disciplina hoje, recompensa amanhã \u{1F4B0}',
    'O foco de hoje é a força do amanhã \u{1F60E}',
  ];
  int _indiceFraseAtual = -1;
  String? _fraseMotivacionalVisivel;

  bool get _temDesafioCompartilhado =>
      _desafioCompartilhado || _codigoCompartilhado.isNotEmpty;

  String get _codigoIdentificacaoExibido {
    final codigo = _codigoIdentificacao.trim();
    if (codigo.isNotEmpty) return codigo;
    return _primeiroTextoNaoVazio([
      _desafioOrigemId,
      _codigoCompartilhado,
      widget.desafioId,
    ]).trim();
  }

  String _mensagemBloqueioAcessoCompartilhado(String status) {
    switch (status) {
      case 'pending':
        return 'Aguarde a aprovação do criador para visualizar este desafio.';
      case 'rejected':
        return 'Sua solicitação foi recusada pelo criador deste desafio.';
      default:
        return 'Você ainda não tem acesso a este desafio compartilhado.';
    }
  }

  String? _statusParticipanteMaisPermissivo(Iterable<String> status) {
    var temPending = false;
    var temRejected = false;

    for (final valor in status) {
      final atual = valor.trim().toLowerCase();
      if (atual == 'accepted') return 'accepted';
      if (atual == 'pending') temPending = true;
      if (atual == 'rejected') temRejected = true;
    }

    if (temPending) return 'pending';
    if (temRejected) return 'rejected';
    return null;
  }

  Future<String?> _obterStatusParticipantePorNotificacoes({
    required String participanteUid,
    required String codigoCompartilhado,
  }) async {
    final uid = participanteUid.trim();
    final codigo = codigoCompartilhado.trim();
    if (uid.isEmpty || codigo.isEmpty) return null;

    final userAtual = widget.auth.currentUser;
    if (userAtual == null || userAtual.uid != uid) return null;

    try {
      const getOptionsServidor = GetOptions(source: Source.server);
      final notificacoesSnap = await _usuarioDocRef(uid)
          .collection('notificacoes')
          .where('codigoCompartilhado', isEqualTo: codigo)
          .get(getOptionsServidor);

      if (notificacoesSnap.docs.isEmpty) return null;

      int extrairMillis(Map<String, dynamic> data) {
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) return createdAt.millisecondsSinceEpoch;
        if (createdAt is DateTime) return createdAt.millisecondsSinceEpoch;
        return 0;
      }

      var ultimaDecisaoMillis = -1;
      String? ultimaDecisao;
      var ultimaSolicitacaoEnviadaMillis = -1;

      for (final notificacaoDoc in notificacoesSnap.docs) {
        final data = notificacaoDoc.data();
        final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();
        final millis = extrairMillis(data);

        if (tipo == 'solicitacao_enviada') {
          if (millis > ultimaSolicitacaoEnviadaMillis) {
            ultimaSolicitacaoEnviadaMillis = millis;
          }
          continue;
        }

        if (tipo != 'solicitacao_aprovada' && tipo != 'solicitacao_recusada') {
          continue;
        }

        if (millis >= ultimaDecisaoMillis) {
          ultimaDecisaoMillis = millis;
          ultimaDecisao = tipo == 'solicitacao_aprovada'
              ? 'accepted'
              : 'rejected';
        }
      }

      if (ultimaDecisao == null) return null;
      if (ultimaDecisao == 'accepted') return 'accepted';
      if (ultimaSolicitacaoEnviadaMillis > ultimaDecisaoMillis) return null;

      return ultimaDecisao;
    } catch (_) {
      return null;
    }
  }

  Future<String> _obterStatusParticipanteCompartilhado({
    required String codigoCompartilhado,
    required String participanteUid,
    required String fallbackStatus,
    String participanteEmail = '',
    String participanteNome = '',
    String statusQuandoAusente = 'pending',
  }) async {
    final codigo = codigoCompartilhado.trim();
    final uid = participanteUid.trim();
    if (codigo.isEmpty || uid.isEmpty) {
      final fallback = fallbackStatus.trim().toLowerCase();
      return fallback.isNotEmpty ? fallback : statusQuandoAusente;
    }

    final participanteEmailLimpo = participanteEmail.trim();
    final participanteEmailNormalizado = participanteEmailLimpo.toLowerCase();
    final participanteNomeLimpo = participanteNome.trim();
    final participanteNomeNormalizado = participanteNomeLimpo.toLowerCase();

    try {
      const getOptionsServidor = GetOptions(source: Source.server);
      final participantesRef = widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .collection('participantes');

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: uid)
          .get(getOptionsServidor);
      final participantePorEmail = participanteEmailLimpo.isNotEmpty
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorEmailNormalizado =
          participanteEmailNormalizado.isNotEmpty &&
              participanteEmailNormalizado != participanteEmailLimpo
          ? await participantesRef
                .where('email', isEqualTo: participanteEmailNormalizado)
                .get(getOptionsServidor)
          : null;
      final participantePorNome = participanteNomeLimpo.isNotEmpty
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeLimpo)
                .get(getOptionsServidor)
          : null;
      final participantePorNomeNormalizado =
          participanteNomeNormalizado.isNotEmpty &&
              participanteNomeNormalizado != participanteNomeLimpo
          ? await participantesRef
                .where('nome', isEqualTo: participanteNomeNormalizado)
                .get(getOptionsServidor)
          : null;

      final statusCandidatos = <String>[
        ...participantePorUid.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...participantePorUidLegado.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorEmail?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorEmailNormalizado?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorNome?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
        ...?participantePorNomeNormalizado?.docs.map(
          (doc) => (doc.data()['status'] ?? '').toString(),
        ),
      ];

      if (!participantePorUid.docs.any((doc) => doc.id == uid) &&
          !participantePorUidLegado.docs.any((doc) => doc.id == uid)) {
        final participantePorId = await participantesRef
            .doc(uid)
            .get(getOptionsServidor);
        if (participantePorId.exists) {
          statusCandidatos.add(
            (participantePorId.data()?['status'] ?? '').toString(),
          );
        }
      }

      var statusResolvido = _statusParticipanteMaisPermissivo(statusCandidatos);

      if (statusResolvido != 'accepted') {
        final participantesSnap = await participantesRef.get(
          getOptionsServidor,
        );
        final statusLegadosRelacionados = participantesSnap.docs
            .where((doc) {
              final data = doc.data();
              final docId = doc.id.trim();
              final uidDoc = (data['uid'] ?? '').toString().trim();
              final uidLegadoDoc = (data['participanteUid'] ?? '')
                  .toString()
                  .trim();
              final emailDoc = (data['email'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
              final nomeDoc = (data['nome'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();

              final correspondeUid =
                  docId == uid || uidDoc == uid || uidLegadoDoc == uid;
              final correspondeEmail =
                  participanteEmailNormalizado.isNotEmpty &&
                  emailDoc == participanteEmailNormalizado;
              final correspondeNome =
                  participanteNomeNormalizado.isNotEmpty &&
                  nomeDoc == participanteNomeNormalizado;

              return correspondeUid || correspondeEmail || correspondeNome;
            })
            .map((doc) => (doc.data()['status'] ?? '').toString());

        if (statusLegadosRelacionados.isNotEmpty) {
          statusResolvido = _statusParticipanteMaisPermissivo([
            ...statusCandidatos,
            ...statusLegadosRelacionados,
          ]);
        }
      }

      final statusPorNotificacao =
          await _obterStatusParticipantePorNotificacoes(
            participanteUid: uid,
            codigoCompartilhado: codigo,
          );

      if (statusPorNotificacao == 'accepted' && statusResolvido != 'accepted') {
        return 'accepted';
      }

      if (statusPorNotificacao == 'rejected' && statusResolvido == 'pending') {
        return 'rejected';
      }

      if (statusResolvido != null) return statusResolvido;
      if (statusPorNotificacao != null) return statusPorNotificacao;
    } catch (_) {
      // Em falha remota, mantém fallback local.
    }

    final fallback = fallbackStatus.trim().toLowerCase();
    return fallback.isNotEmpty ? fallback : statusQuandoAusente;
  }

  bool _usuarioEhCriador(User? user) {
    if (user == null) return false;
    if (_ownerUid.isNotEmpty) return user.uid == _ownerUid;

    if (_desafioOrigemUid.isNotEmpty) {
      return user.uid == _desafioOrigemUid;
    }

    return !_temDesafioCompartilhado;
  }

  Future<bool> _usuarioEhCriadorNoDesafioAtual() async {
    final user = widget.auth.currentUser;
    if (user == null) return false;

    if (_usuarioEhCriador(user)) return true;

    var codigo = _codigoCompartilhado.trim();
    var evidenciaCriadorLocal = false;

    if (codigo.isEmpty) {
      try {
        final localSnap = await _desafioDoc?.get();
        final localData = localSnap?.data() ?? <String, dynamic>{};
        final codigoLocal = (localData['codigoCompartilhado'] ?? '')
            .toString()
            .trim();
        final ownerUidLocal = (localData['ownerUid'] ?? '').toString().trim();
        final origemUidLocal = (localData['desafioOrigemUid'] ?? '')
            .toString()
            .trim();
        final origemIdLocal = (localData['desafioOrigemId'] ?? '')
            .toString()
            .trim();
        final ehCriadorLocal =
            (ownerUidLocal.isNotEmpty && ownerUidLocal == user.uid) ||
            (origemUidLocal.isNotEmpty && origemUidLocal == user.uid);

        if (ehCriadorLocal && mounted) {
          setState(() {
            if (codigoLocal.isNotEmpty) {
              _codigoCompartilhado = codigoLocal;
              _desafioCompartilhado = true;
            }
            if (ownerUidLocal.isNotEmpty) _ownerUid = ownerUidLocal;
            if (origemUidLocal.isNotEmpty) _desafioOrigemUid = origemUidLocal;
            if (origemIdLocal.isNotEmpty) _desafioOrigemId = origemIdLocal;
            _statusParticipante = 'accepted';
          });
        }

        if (ehCriadorLocal) {
          evidenciaCriadorLocal = true;
        }

        codigo = codigoLocal;
      } catch (_) {
        // Em caso de falha local, segue para fallback existente.
      }
    }

    if (codigo.isEmpty) {
      if (!_temDesafioCompartilhado) return true;
      return evidenciaCriadorLocal;
    }

    try {
      final compartilhadoSnap = await widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .get();
      if (!compartilhadoSnap.exists) return false;

      final data = compartilhadoSnap.data() ?? <String, dynamic>{};
      var ownerUidRemoto = _primeiroTextoNaoVazio([
        data['desafioOrigemUid'],
        data['ownerUid'],
      ]);
      var origemUidRemota = (data['desafioOrigemUid'] ?? '').toString().trim();
      var origemIdRemota = (data['desafioOrigemId'] ?? '').toString().trim();
      final ownerRemotoDefinido =
          ownerUidRemoto.isNotEmpty || origemUidRemota.isNotEmpty;
      var ehCriadorRemoto =
          (ownerUidRemoto.isNotEmpty && ownerUidRemoto == user.uid) ||
          (origemUidRemota.isNotEmpty && origemUidRemota == user.uid);

      if (ownerRemotoDefinido && !ehCriadorRemoto) {
        return false;
      }

      if (ehCriadorRemoto && mounted) {
        setState(() {
          if (codigo.isNotEmpty) {
            _codigoCompartilhado = codigo;
            _desafioCompartilhado = true;
          }
          if (ownerUidRemoto.isNotEmpty) _ownerUid = ownerUidRemoto;
          if (origemUidRemota.isNotEmpty) _desafioOrigemUid = origemUidRemota;
          if (origemIdRemota.isNotEmpty) _desafioOrigemId = origemIdRemota;
          _statusParticipante = 'accepted';
        });
      }

      if (ehCriadorRemoto) return true;
      return evidenciaCriadorLocal;
    } catch (_) {
      if (evidenciaCriadorLocal) return true;
      return _usuarioEhCriador(user);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    nomeDesafio = widget.nomeInicial;
    quantidadeDepositos = widget.quantidadeDepositosInicial;
    depositos = List.generate(quantidadeDepositos, (_) => false);

    // Calcular valor total possível
    totalValorPossivel = (quantidadeDepositos * (quantidadeDepositos + 1)) ~/ 2;

    // Inicializar animation controller
    _progressAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _sugestaoAnimController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat(reverse: true);
    _sugestaoPulseAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(parent: _sugestaoAnimController, curve: Curves.easeInOut),
    );

    _agendarFraseMotivacionalAutomatica();
    carregarDados();
    _inicializarNotificacoes();
    if (widget.abrirFluxoDepositoAoAbrir) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _fluxoDepositoInicialDisparado) return;
        _fluxoDepositoInicialDisparado = true;
        unawaited(
          depositarValor(
            valorSugestaoCentavos: widget.sugestaoValorCentavos,
          ),
        );
      });
    } else {
      _dispararOnboardingPrimeiroAcesso(
        context,
        chave: 'challenge',
        titulo: 'Seu desafio financeiro',
        mensagem:
            'Esta tela concentra depósitos, progresso, rendimento simulado e ações de gestão do desafio.',
        destaques: const [
          'Marque depósitos concluídos para avançar no objetivo.',
          'Use o painel de ações para compartilhar, ajustar ou administrar o desafio.',
          'A barra superior mostra notificações e atalhos importantes do desafio atual.',
        ],
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelarFraseMotivacionalAutomatica();
    unawaited(_desafioCompartilhadoSubscription?.cancel());
    unawaited(_participanteCompartilhadoSubscription?.cancel());
    _progressAnimController.dispose();
    _sugestaoAnimController.dispose();
    super.dispose();
  }

  void _cancelarMonitoramentoDesafioCompartilhado() {
    _codigoCompartilhadoMonitorado = '';
    unawaited(_desafioCompartilhadoSubscription?.cancel());
    unawaited(_participanteCompartilhadoSubscription?.cancel());
    _desafioCompartilhadoSubscription = null;
    _participanteCompartilhadoSubscription = null;
  }

  void _agendarFraseMotivacionalAutomatica() {
    _cancelarFraseMotivacionalAutomatica();
    _timerFraseMotivacionalAutomatica = Timer(const Duration(seconds: 3), () {
      _timerFraseMotivacionalAutomatica = null;
      if (!mounted) return;
      _mostrarProximaFraseMotivacional();
    });
  }

  void _cancelarFraseMotivacionalAutomatica() {
    _timerFraseMotivacionalAutomatica?.cancel();
    _timerFraseMotivacionalAutomatica = null;
  }

  void _monitorarDesafioCompartilhado(String codigoCompartilhado) {
    if (!_desafiosCompartilhadosHabilitadosNoDispositivoAtual) {
      _cancelarMonitoramentoDesafioCompartilhado();
      return;
    }

    final codigoLimpo = codigoCompartilhado.trim();
    if (codigoLimpo.isEmpty) {
      _cancelarMonitoramentoDesafioCompartilhado();
      return;
    }

    if (_codigoCompartilhadoMonitorado == codigoLimpo &&
        _desafioCompartilhadoSubscription != null &&
        _participanteCompartilhadoSubscription != null) {
      return;
    }

    _cancelarMonitoramentoDesafioCompartilhado();
    _codigoCompartilhadoMonitorado = codigoLimpo;

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoLimpo);

    _desafioCompartilhadoSubscription = compartilhadoRef.snapshots().listen(
      (_) {
        if (!mounted) return;
        unawaited(carregarDados(mostrarCarregando: false));
      },
      onError: (Object erro) {
        if (kDebugMode) {
          debugPrint('Falha ao monitorar desafio compartilhado: $erro');
        }
      },
    );

    final user = widget.auth.currentUser;
    if (user != null) {
      _participanteCompartilhadoSubscription = compartilhadoRef
          .collection('participantes')
          .snapshots()
          .listen(
            (_) {
              if (!mounted) return;
              unawaited(carregarDados(mostrarCarregando: false));
            },
            onError: (Object erro) {
              if (kDebugMode) {
                debugPrint(
                  'Falha ao monitorar participação compartilhada: $erro',
                );
              }
            },
          );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _aguardandoConfirmacaoDeposito &&
        _indiceDepositoPendente != null) {
      final indice = _indiceDepositoPendente!;
      _aguardandoConfirmacaoDeposito = false;
      _indiceDepositoPendente = null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_solicitarConfirmacaoDepositoPosBanco(indice));
      });
    }
  }

  /// Inicializa o sistema de notificações locais
  Future<void> _inicializarNotificacoes() async {
    // Mantido para futura integração com notificações do sistema.
  }

  DocumentReference<Map<String, dynamic>>? get _desafioDoc {
    final user = widget.auth.currentUser;
    if (user == null) return null;
    return widget.firestore
        .collection('usuarios')
        .doc(user.uid)
        .collection('desafios')
        .doc(widget.desafioId);
  }

  CollectionReference<Map<String, dynamic>> _desafiosRef(String uid) {
    return widget.firestore
        .collection('usuarios')
        .doc(uid)
        .collection('desafios');
  }

  Future<String?> _pedirSenhaSaque({
    required String titulo,
    required String acao,
    bool permitirCancelar = true,
  }) async {
    final controller = TextEditingController();
    final senha = await showDialog<String>(
      context: context,
      barrierDismissible: permitirCancelar,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: _PasswordField(
          controller: controller,
          labelText: 'Senha de saque',
        ),
        actions: [
          if (permitirCancelar)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(acao),
          ),
        ],
      ),
    );

    final senhaLimpa = (senha ?? '').trim();
    if (senhaLimpa.isEmpty) return null;
    return senhaLimpa;
  }

  bool get _temBancoSelecionado => _bancoId.isNotEmpty;

  BankOption? get _bancoSelecionado =>
      _temBancoSelecionado ? _obterBancoPorId(_bancoId) : null;

  Future<void> _sincronizarBackupPerfilTesteAnonimo() async {
    final user = widget.auth.currentUser;
    if (user == null || !user.isAnonymous) return;

    if (!await _perfilTesteEstaAtivo()) return;

    try {
      await _salvarBackupDadosAnonimosDoDispositivo(
        auth: widget.auth,
        firestore: widget.firestore,
      );
      await _aguardarPersistenciaBackup(widget.firestore);
    } catch (_) {}
  }

  Future<void> _atualizarResumoMedalhaPerfil() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    await _sincronizarResumoPerfilDoUsuario(
      firestore: widget.firestore,
      uid: user.uid,
    );

    await _sincronizarBackupPerfilTesteAnonimo();
  }

  Future<bool> _abrirBancoSelecionado() async {
    final banco = _bancoSelecionado;
    if (banco == null) return false;

    await _minimizarAppAndroid();

    final appUri = Uri.parse(banco.appUri);
    try {
      if (await launchUrl(appUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {}

    final fallbackUri = Uri.parse(banco.fallbackUrl);
    try {
      return await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _concluirDepositoConfirmado(int idx) async {
    if (idx < 0 || idx >= depositos.length) return;

    await carregarDados();
    if (idx < 0 || idx >= depositos.length) return;

    setState(() {
      depositos[idx] = true;
      atualizarTotal();
    });

    await salvarDados(
      mesclarDepositosCompartilhados: _temDesafioCompartilhado,
      atualizarResumoPerfil: false,
    );

    try {
      await _registrarHistoricoDeposito(
        valorCentavos: (idx + 1) * 100,
        tipo: 'indice_manual',
        marcouIndice: true,
        quantidadeDepositosMarcados: 1,
        descricao: 'Depósito manual no índice ${idx + 1}',
      );
    } catch (_) {
      // Mantém o fluxo do depósito mesmo se falhar no histórico.
    }

    await _atualizarResumoMedalhaPerfil();

    try {
      await _registrarNotificacaoDeposito(
        valorCentavos: (idx + 1) * 100,
        descricao: 'Índice ${idx + 1}',
      );
    } catch (_) {
      // Não interrompe o fluxo se falhar ao registrar notificação.
    }

    await _processarConquistasENotificar();
    await _sincronizarNotificacoesInteligentesPosDeposito(
      valorCentavos: (idx + 1) * 100,
    );
    await mostrarPopupIndice(idx, (idx + 1) * 100);
  }

  Future<void> _solicitarConfirmacaoDepositoPosBanco(int idx) async {
    if (!mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar depósito realizado'),
        content: Text(
          'Você conseguiu fazer o depósito de ${formatarMoedaCentavos((idx + 1) * 100)} no $_bancoNome?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Não'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sim'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _concluirDepositoConfirmado(idx);
    }
  }

  void _iniciarFluxoDepositoEmBanco(int idx) {
    final banco = _bancoSelecionado;
    if (banco == null) {
      unawaited(_concluirDepositoConfirmado(idx));
      return;
    }

    _indiceDepositoPendente = idx;
    _aguardandoConfirmacaoDeposito = true;

    unawaited(() async {
      final abriu = await _abrirBancoSelecionado();
      if (!abriu && mounted) {
        setState(() {
          _aguardandoConfirmacaoDeposito = false;
          _indiceDepositoPendente = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível abrir ${banco.name}. Tente novamente.',
            ),
          ),
        );
      }
    }());
  }

  Future<void> _salvarSenhaSaque(String novaSenha) async {
    final doc = _desafioDoc;
    if (doc == null) return;

    await doc.set({
      'senhaSaque': novaSenha,
      'senhaSaqueAtualizadaAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _senhaSaque = novaSenha;
  }

  Future<void> _garantirSenhaSaqueDoPrincipal() async {
    if (!_isPadrao || _senhaSaque.isNotEmpty || _solicitandoSenhaPadrao) return;

    _solicitandoSenhaPadrao = true;
    final senha = await _pedirSenhaSaque(
      titulo: 'Crie a senha de saque do desafio principal',
      acao: 'Salvar senha',
      permitirCancelar: false,
    );
    _solicitandoSenhaPadrao = false;

    if (senha == null) return; // usuário fechou o diálogo
    // Permite senha em branco
    await _salvarSenhaSaque(senha);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Senha de saque do desafio principal definida.'),
      ),
    );
  }

  Future<bool> _confirmarSenhaParaSaque() async {
    final user = widget.auth.currentUser;
    if (user == null) return false;
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();

    if (_senhaSaque.isEmpty) {
      if (_temDesafioCompartilhado && !ehCriador) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Este desafio ainda não possui senha de saque definida pelo criador.',
            ),
          ),
        );
        return false;
      }
      // Sugere criar senha, mas permite deixar em branco
      final novaSenha = await _pedirSenhaSaque(
        titulo: 'Defina a senha de saque (opcional)',
        acao: 'Salvar',
      );
      if (novaSenha != null) {
        await _salvarSenhaSaque(novaSenha);
      }
    }

    // Se ainda está em branco, permite sacar normalmente
    if (_senhaSaque.isEmpty) {
      return true;
    }

    final senhaInformada = await _pedirSenhaSaque(
      titulo: 'Informe a senha para realizar o saque',
      acao: 'Confirmar',
    );
    if (senhaInformada == null) return false;

    if (senhaInformada != _senhaSaque) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Senha de saque inválida.')));
      return false;
    }

    return true;
  }

  Future<bool> _confirmarSenhaParaEdicaoDesafioCompartilhado() async {
    final user = widget.auth.currentUser;
    if (user == null) return false;

    if (!_temDesafioCompartilhado) return true;

    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    if (ehCriador) return true;

    if (_senhaSaque.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Este desafio ainda não possui senha de saque definida pelo criador.',
          ),
        ),
      );
      return false;
    }

    final senhaInformada = await _pedirSenhaSaque(
      titulo: 'Informe a senha para editar o desafio',
      acao: 'Confirmar',
    );
    if (senhaInformada == null) return false;

    if (senhaInformada != _senhaSaque) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Senha de saque inválida.')));
      return false;
    }

    return true;
  }

  Future<String> _resolverCodigoCompartilhadoDesafioAtual({
    Map<String, dynamic>? dadosLocais,
  }) async {
    String normalizar(dynamic valor) {
      return (valor ?? '').toString().trim();
    }

    final desafioIdLocal = widget.desafioId.trim();
    if (desafioIdLocal.isNotEmpty) {
      try {
        final snapshotDireto = await widget.firestore
            .collection('desafios_compartilhados')
            .doc(desafioIdLocal)
            .get();
        if (snapshotDireto.exists) {
          return desafioIdLocal;
        }
      } catch (_) {}
    }

    final candidatos = <String>{
      _codigoCompartilhado.trim(),
      normalizar(dadosLocais?['codigoCompartilhado']),
    }..removeWhere((valor) => valor.isEmpty);

    if (candidatos.isNotEmpty) {
      return candidatos.first;
    }

    final origemId = _primeiroTextoNaoVazio([
      dadosLocais?['desafioOrigemId'],
      _desafioOrigemId,
    ]).toString().trim();
    if (origemId.isNotEmpty) {
      try {
        final snapshot = await widget.firestore
            .collection('desafios_compartilhados')
            .where('desafioOrigemId', isEqualTo: origemId)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          return snapshot.docs.first.id.trim();
        }
      } catch (_) {}
    }

    final userUid = (widget.auth.currentUser?.uid ?? '').trim();
    final nomeLocal = normalizar(dadosLocais?['nome']).isNotEmpty
        ? normalizar(dadosLocais?['nome'])
        : nomeDesafio.trim();
    final quantidadeLocal =
        (dadosLocais?['quantidadeDepositos'] as num?)?.toInt() ??
        quantidadeDepositos;
    final bancoIdLocal = normalizar(dadosLocais?['bancoId']).isNotEmpty
        ? normalizar(dadosLocais?['bancoId'])
        : _bancoId.trim();
    final senhaLocal = normalizar(dadosLocais?['senhaSaque']).isNotEmpty
        ? normalizar(dadosLocais?['senhaSaque'])
        : _senhaSaque.trim();
    final origemIdLocal = _primeiroTextoNaoVazio([
      dadosLocais?['desafioOrigemId'],
      _desafioOrigemId,
      widget.desafioId,
    ]).toString().trim();

    Future<QuerySnapshot<Map<String, dynamic>>?> consultarCandidatos(
      Query<Map<String, dynamic>> query,
    ) async {
      try {
        return await query.limit(10).get();
      } catch (_) {
        return null;
      }
    }

    final candidatosCompartilhados =
        <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    final consultas = <Future<QuerySnapshot<Map<String, dynamic>>?>>[
      if (userUid.isNotEmpty)
        consultarCandidatos(
          widget.firestore
              .collection('desafios_compartilhados')
              .where('ownerUid', isEqualTo: userUid),
        ),
      if (userUid.isNotEmpty)
        consultarCandidatos(
          widget.firestore
              .collection('desafios_compartilhados')
              .where('desafioOrigemUid', isEqualTo: userUid),
        ),
      if (nomeLocal.isNotEmpty)
        consultarCandidatos(
          widget.firestore
              .collection('desafios_compartilhados')
              .where('nome', isEqualTo: nomeLocal),
        ),
    ];

    for (final resultado in await Future.wait(consultas)) {
      if (resultado == null) continue;
      for (final doc in resultado.docs) {
        candidatosCompartilhados.putIfAbsent(doc.id, () => doc);
      }
    }

    if (candidatosCompartilhados.isNotEmpty) {
      int pontuarCandidato(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
        final data = doc.data();
        var pontuacao = 0;

        final codigoIdentificacao = normalizar(data['codigoIdentificacao']);
        final desafioOrigemId = normalizar(data['desafioOrigemId']);
        final ownerUid = _primeiroTextoNaoVazio([
          data['desafioOrigemUid'],
          data['ownerUid'],
        ]).toString().trim();
        final nomeCandidato = normalizar(data['nome']);
        final quantidadeCandidato =
            (data['quantidadeDepositos'] as num?)?.toInt() ?? -1;
        final bancoIdCandidato = normalizar(data['bancoId']);
        final senhaCandidato = normalizar(data['senhaSaque']);

        if (origemIdLocal.isNotEmpty &&
            (desafioOrigemId == origemIdLocal ||
                codigoIdentificacao == origemIdLocal ||
                doc.id == origemIdLocal)) {
          pontuacao += 10;
        }

        if (userUid.isNotEmpty && ownerUid == userUid) {
          pontuacao += 4;
        }

        if (nomeLocal.isNotEmpty && nomeCandidato == nomeLocal) {
          pontuacao += 3;
        }

        if (quantidadeCandidato == quantidadeLocal) {
          pontuacao += 2;
        }

        if (bancoIdLocal.isNotEmpty && bancoIdCandidato == bancoIdLocal) {
          pontuacao += 1;
        }

        if (senhaLocal.isNotEmpty && senhaCandidato == senhaLocal) {
          pontuacao += 1;
        }

        return pontuacao;
      }

      final melhorCandidato = candidatosCompartilhados.values.where((doc) {
        final data = doc.data();
        final nomeCandidato = normalizar(data['nome']);
        final quantidadeCandidato =
            (data['quantidadeDepositos'] as num?)?.toInt() ?? -1;
        if (nomeLocal.isNotEmpty && nomeCandidato != nomeLocal) {
          return false;
        }
        return quantidadeCandidato == quantidadeLocal || nomeLocal.isNotEmpty;
      }).toList();

      if (melhorCandidato.isNotEmpty) {
        melhorCandidato.sort((a, b) {
          final pontuacaoA = pontuarCandidato(a);
          final pontuacaoB = pontuarCandidato(b);
          return pontuacaoB.compareTo(pontuacaoA);
        });

        final escolhido = melhorCandidato.first;
        if (pontuarCandidato(escolhido) >= 6) {
          return escolhido.id.trim();
        }
      }
    }

    return '';
  }

  Future<void> carregarDados({bool mostrarCarregando = true}) async {
    final doc = _desafioDoc;
    if (doc == null) return;

    if (mostrarCarregando && mounted) {
      setState(() => carregando = true);
    }
    late final DocumentSnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await doc.get();
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => carregando = false);
        final mensagem = e.code == 'permission-denied'
            ? 'Sem permissão para carregar este desafio.'
            : 'Falha ao carregar os dados do desafio.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagem)));
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() => carregando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Falha ao carregar os dados do desafio.'),
          ),
        );
      }
      return;
    }
    if (!snapshot.exists) {
      if (_codigoCompartilhadoMonitorado.isNotEmpty ||
          _codigoCompartilhado.isNotEmpty ||
          _desafioCompartilhado) {
        _cancelarMonitoramentoDesafioCompartilhado();
        if (mounted) setState(() => carregando = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Este desafio compartilhado não está mais disponível.',
              ),
            ),
          );
          Navigator.of(context).maybePop();
        }
        return;
      }

      final user = widget.auth.currentUser;
      final bancoPadrao = _bancoSelecionado;
      await doc.set({
        'nome': nomeDesafio,
        'quantidadeDepositos': quantidadeDepositos,
        'listaDepositos': List.generate(quantidadeDepositos, (_) => false),
        'total': 0,
        'excedenteCentavos': 0,
        'isPadrao': widget.desafioId == _HomePageState.desafioPadraoId,
        'desafioCompartilhado': false,
        'ownerUid': user?.uid ?? '',
        'statusParticipante': 'accepted',
        'senhaSaque': '',
        ..._camposBancoParaSalvar(bancoPadrao),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => carregando = false);
      return;
    }

    final dadosLocais = snapshot.data()!;
    var codigoCompartilhado = (dadosLocais['codigoCompartilhado'] ?? '')
        .toString()
        .trim();
    final data = Map<String, dynamic>.from(dadosLocais);
    final isPadraoDocumento =
        data['isPadrao'] == true ||
        widget.desafioId == _HomePageState.desafioPadraoId;
    var codigoIdentificacaoResolvido = _primeiroTextoNaoVazio([
      data['codigoIdentificacao'],
      data['desafioOrigemId'],
      codigoCompartilhado,
      widget.desafioId,
    ]).trim();
    final userAtual = widget.auth.currentUser;
    final uidAtual = userAtual?.uid ?? '';
    Timestamp? resetAtCompartilhado;
    Map<String, dynamic> compartilhadoData = <String, dynamic>{};
    final statusLocalParticipante = (data['statusParticipante'] ?? 'accepted')
        .toString()
        .trim()
        .toLowerCase();
    String statusParticipanteRemoto = statusLocalParticipante;

    if (isPadraoDocumento) {
      codigoCompartilhado = '';
      data['codigoCompartilhado'] = '';
      data['desafioCompartilhado'] = false;
    }

    if (!isPadraoDocumento && codigoCompartilhado.isEmpty) {
      try {
        final codigoResolvido = await _resolverCodigoCompartilhadoDesafioAtual(
          dadosLocais: data,
        );
        if (codigoResolvido.isNotEmpty) {
          codigoCompartilhado = codigoResolvido;
          data['codigoCompartilhado'] = codigoCompartilhado;
          data['desafioCompartilhado'] = true;
          try {
            await snapshot.reference.set({
              'codigoCompartilhado': codigoCompartilhado,
              'desafioCompartilhado': true,
            }, SetOptions(merge: true));
          } catch (_) {}
        }
      } catch (_) {
        // Se o fallback falhar, a tela continua usando a cópia local.
      }
    }

    codigoIdentificacaoResolvido = _primeiroTextoNaoVazio([
      data['codigoIdentificacao'],
      data['desafioOrigemId'],
      codigoCompartilhado,
      widget.desafioId,
    ]).trim();

    if (codigoIdentificacaoResolvido.isNotEmpty &&
        (data['codigoIdentificacao'] ?? '').toString().trim() !=
            codigoIdentificacaoResolvido) {
      data['codigoIdentificacao'] = codigoIdentificacaoResolvido;
      try {
        await snapshot.reference.set({
          'codigoIdentificacao': codigoIdentificacaoResolvido,
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    if (!isPadraoDocumento && codigoCompartilhado.isNotEmpty) {
      try {
        final compartilhadoSnap = await widget.firestore
            .collection('desafios_compartilhados')
            .doc(codigoCompartilhado)
            .get();
        if (compartilhadoSnap.exists) {
          compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
          final ownerUidCompartilhado = _primeiroTextoNaoVazio([
            compartilhadoData['desafioOrigemUid'],
            compartilhadoData['ownerUid'],
          ]);
          var ownerNomeCompartilhado = (compartilhadoData['ownerNome'] ?? '')
              .toString()
              .trim();
          if (ownerNomeCompartilhado.isEmpty &&
              ownerUidCompartilhado.isNotEmpty &&
              widget.auth.currentUser?.uid == ownerUidCompartilhado) {
            ownerNomeCompartilhado = await _obterNomeUsuarioParaExibicao(
              ownerUidCompartilhado,
            );
            if (ownerNomeCompartilhado.isNotEmpty &&
                ownerNomeCompartilhado != 'Participante') {
              await widget.firestore
                  .collection('desafios_compartilhados')
                  .doc(codigoCompartilhado)
                  .set({
                    'ownerNome': ownerNomeCompartilhado,
                    'updatedAt': FieldValue.serverTimestamp(),
                  }, SetOptions(merge: true));
            }
          }

          for (final campo in [
            'nome',
            'quantidadeDepositos',
            'listaDepositos',
            'total',
            'excedenteCentavos',
            'senhaSaque',
            'ownerUid',
            'ownerNome',
            'desafioOrigemId',
            'desafioOrigemUid',
            'bancoId',
            'bancoNome',
            'bancoLogoUrl',
            'bancoAppUri',
            'bancoFallbackUrl',
          ]) {
            final valorCompartilhado = compartilhadoData[campo];
            if (valorCompartilhado != null) {
              data[campo] = valorCompartilhado;
            }
          }

          if (ownerNomeCompartilhado.isNotEmpty) {
            data['ownerNome'] = ownerNomeCompartilhado;
          }

          resetAtCompartilhado = compartilhadoData['resetAt'] as Timestamp?;
        }
      } catch (_) {
        // Mantém os dados locais se a sincronização remota falhar.
      }
    }

    var desafioOrigemIdAtual = (data['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    var desafioOrigemUidAtual = (data['desafioOrigemUid'] ?? '')
        .toString()
        .trim();
    var ownerUidResolvido = _primeiroTextoNaoVazio([
      desafioOrigemUidAtual,
      data['ownerUid'],
    ]);
    final temCompartilhadoAtual =
        data['desafioCompartilhado'] == true || codigoCompartilhado.isNotEmpty;
    final ownerUidBruto = (data['ownerUid'] ?? '').toString().trim();
    final origemUidBruto = (data['desafioOrigemUid'] ?? '').toString().trim();
    final camposCriadorConflitamComUsuario =
        uidAtual.isNotEmpty &&
        ((ownerUidBruto.isNotEmpty && ownerUidBruto != uidAtual) ||
            (origemUidBruto.isNotEmpty && origemUidBruto != uidAtual));

    var pareceCriador =
        uidAtual.isNotEmpty &&
        ((ownerUidResolvido.isNotEmpty && ownerUidResolvido == uidAtual) ||
            (desafioOrigemUidAtual.isNotEmpty &&
                desafioOrigemUidAtual == uidAtual));

    var alterouCamposCriador = false;

    if (temCompartilhadoAtual &&
        pareceCriador &&
        uidAtual.isNotEmpty &&
        !camposCriadorConflitamComUsuario) {
      if (ownerUidResolvido != uidAtual) {
        ownerUidResolvido = uidAtual;
        data['ownerUid'] = ownerUidResolvido;
        alterouCamposCriador = true;
      }

      if (desafioOrigemUidAtual != uidAtual) {
        desafioOrigemUidAtual = uidAtual;
        data['desafioOrigemUid'] = desafioOrigemUidAtual;
        alterouCamposCriador = true;
      }

      if (desafioOrigemIdAtual.isEmpty) {
        desafioOrigemIdAtual = widget.desafioId;
        data['desafioOrigemId'] = widget.desafioId;
        alterouCamposCriador = true;
      }

      statusParticipanteRemoto = 'accepted';
    }

    if (temCompartilhadoAtual && alterouCamposCriador) {
      try {
        await doc.set({
          'ownerUid': ownerUidResolvido,
          'desafioOrigemUid': desafioOrigemUidAtual,
          'desafioOrigemId': desafioOrigemIdAtual,
          'statusParticipante': statusParticipanteRemoto,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    if (temCompartilhadoAtual &&
        userAtual != null &&
        codigoCompartilhado.isNotEmpty &&
        !pareceCriador &&
        statusParticipanteRemoto == 'accepted' &&
        statusLocalParticipante != 'accepted') {
      try {
        await doc.set({
          'statusParticipante': 'accepted',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    final resetAtCompartilhadoEmDateTime = resetAtCompartilhado?.toDate();

    if (codigoCompartilhado.isNotEmpty &&
        (resetAtCompartilhadoEmDateTime != null ||
            _ultimoResetCompartilhadoAt != null) &&
        resetAtCompartilhadoEmDateTime != _ultimoResetCompartilhadoAt) {
      _ultimoResetCompartilhadoAt = resetAtCompartilhadoEmDateTime;
      historicoSaques.clear();
      _achievementsDesbloqueados.clear();
      try {
        await _limparSubcolecao(doc.collection('historico_depositos'));
      } catch (_) {}
    }

    if (temCompartilhadoAtual &&
        userAtual != null &&
        codigoCompartilhado.isNotEmpty &&
        !pareceCriador) {
      try {
        statusParticipanteRemoto = await _obterStatusParticipanteCompartilhado(
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: userAtual.uid,
          fallbackStatus: statusParticipanteRemoto,
          participanteEmail: (userAtual.email ?? '').trim(),
          participanteNome: (userAtual.displayName ?? '').trim(),
          statusQuandoAusente: 'pending',
        );
      } catch (_) {
        // Em caso de falha de rede, mantém o status local atual.
      }
    }

    if (temCompartilhadoAtual &&
        userAtual != null &&
        codigoCompartilhado.isNotEmpty &&
        !pareceCriador &&
        statusParticipanteRemoto == 'accepted' &&
        statusLocalParticipante != 'accepted') {
      try {
        await doc.set({
          'statusParticipante': 'accepted',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    if (temCompartilhadoAtual &&
        userAtual != null &&
        codigoCompartilhado.isNotEmpty &&
        !pareceCriador &&
        statusParticipanteRemoto != 'accepted') {
      try {
        await doc.set({
          'statusParticipante': statusParticipanteRemoto,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _statusParticipante = statusParticipanteRemoto;
        carregando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _mensagemBloqueioAcessoCompartilhado(statusParticipanteRemoto),
          ),
        ),
      );
      Navigator.of(context).maybePop();
      return;
    }

    final quantidade =
        (data['quantidadeDepositos'] as num?)?.toInt() ?? quantidadeDepositos;
    final listaLocalBruta = List.of(
      dadosLocais['listaDepositos'] ??
          dadosLocais['depositos'] ??
          const <dynamic>[],
    );
    final listaCompartilhadaBruta = List.of(
      compartilhadoData['listaDepositos'] ??
          compartilhadoData['depositos'] ??
          const <dynamic>[],
    );
    final mergeResult = mergeSharedChallengeDeposits(
      quantidadeLocal:
          (dadosLocais['quantidadeDepositos'] as num?)?.toInt() ??
          listaLocalBruta.length,
      listaLocal: List<bool>.from(
        listaLocalBruta.map((valor) => valor == true),
      ),
      quantidadeRemota: (compartilhadoData['quantidadeDepositos'] as num?)
          ?.toInt(),
      listaRemotaRaw: listaCompartilhadaBruta,
    );
    final loaded = mergeResult.listaDepositos;

    // Evita re-notificar conquistas já atingidas antes da sessão atual.
    final depositosConcluidosNoCarregamento = loaded.where((d) => d).length;
    final percentualNoCarregamento = quantidade > 0
        ? (depositosConcluidosNoCarregamento / quantidade) * 100
        : 0.0;
    _achievementsDesbloqueados.addAll(
      achievements
          .where(
            (a) => a.isAchieved(
              depositosConcluidosNoCarregamento,
              percentualNoCarregamento,
            ),
          )
          .map((a) => a.id),
    );

    if (!mounted) return;
    setState(() {
      nomeDesafio = data['nome'] ?? nomeDesafio;
      quantidadeDepositos = quantidade;
      totalValorPossivel =
          (quantidadeDepositos * (quantidadeDepositos + 1)) ~/ 2;
      depositos = loaded;
      total = depositos.where((d) => d).length;
      excedenteCentavos = data['excedenteCentavos'] ?? 0;
      _isPadrao = isPadraoDocumento;
      _codigoIdentificacao = codigoIdentificacaoResolvido;
      _codigoCompartilhado = isPadraoDocumento
          ? ''
          : (data['codigoCompartilhado'] ?? '').toString();
      _desafioCompartilhado =
          !isPadraoDocumento &&
          (data['desafioCompartilhado'] == true ||
              _codigoCompartilhado.isNotEmpty);
      _ownerUid = ownerUidResolvido;
      _desafioOrigemUid = (data['desafioOrigemUid'] ?? '').toString();
      _desafioOrigemId = (data['desafioOrigemId'] ?? '').toString();
      _statusParticipante = statusParticipanteRemoto;
      _senhaSaque = (data['senhaSaque'] ?? '').toString();
      final bancoFields = _camposBancoDoDocumento(data);
      _bancoId = bancoFields['bancoId'].toString();
      _bancoNome = bancoFields['bancoNome'].toString();
      _bancoLogoUrl = bancoFields['bancoLogoUrl'].toString();
      _bancoAppUri = bancoFields['bancoAppUri'].toString();
      _bancoFallbackUrl = bancoFields['bancoFallbackUrl'].toString();
      carregando = false;
    });

    if (_temDesafioCompartilhado && codigoCompartilhado.isNotEmpty) {
      _monitorarDesafioCompartilhado(codigoCompartilhado);
    } else {
      _cancelarMonitoramentoDesafioCompartilhado();
    }

    await _garantirSenhaSaqueDoPrincipal();
  }

  Future<void> salvarDados({
    bool mesclarDepositosCompartilhados = false,
    bool forcarSobrescritaCompartilhada = false,
    List<bool>? listaDepositosAntesDaMutacao,
    bool atualizarResumoPerfil = true,
  }) async {
    final doc = _desafioDoc;
    if (doc == null) return;

    if (kDebugMode) {
      debugPrint(
        '[salvarDados] inicio: desafio=${widget.desafioId} compartilhado=$_temDesafioCompartilhado atualizarResumoPerfil=$atualizarResumoPerfil',
      );
    }

    final dadosAtuais = (await doc.get()).data() ?? <String, dynamic>{};
    final desafioEhPadrao =
        _isPadrao || widget.desafioId == _HomePageState.desafioPadraoId;
    var codigoCompartilhadoParaSalvar = desafioEhPadrao
        ? ''
        : _primeiroTextoNaoVazio([
            _codigoCompartilhado,
            dadosAtuais['codigoCompartilhado'],
          ]).trim();
    if (!desafioEhPadrao && codigoCompartilhadoParaSalvar.isEmpty) {
      try {
        codigoCompartilhadoParaSalvar =
            await _resolverCodigoCompartilhadoDesafioAtual(
              dadosLocais: dadosAtuais,
            );
      } catch (_) {}
    }
    final codigoIdentificacaoParaSalvar = _primeiroTextoNaoVazio([
      dadosAtuais['codigoIdentificacao'],
      _codigoIdentificacao,
      _desafioOrigemId,
      codigoCompartilhadoParaSalvar,
      widget.desafioId,
    ]).trim();
    final desafioCompartilhadoParaSalvar =
        !desafioEhPadrao &&
        (_temDesafioCompartilhado || codigoCompartilhadoParaSalvar.isNotEmpty);

    if (codigoCompartilhadoParaSalvar.isNotEmpty) {
      _codigoCompartilhado = codigoCompartilhadoParaSalvar;
    } else if (desafioEhPadrao || _codigoCompartilhado.isNotEmpty) {
      _codigoCompartilhado = '';
    }
    if (codigoIdentificacaoParaSalvar.isNotEmpty) {
      _codigoIdentificacao = codigoIdentificacaoParaSalvar;
    }
    _desafioCompartilhado = desafioCompartilhadoParaSalvar;

    final userAtual = widget.auth.currentUser;
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    final ownerUidParaSalvar = _ownerUid.isNotEmpty
        ? _ownerUid
        : (ehCriador ? (userAtual?.uid ?? '') : _desafioOrigemUid);

    await doc.set({
      'nome': nomeDesafio,
      'quantidadeDepositos': quantidadeDepositos,
      'listaDepositos': depositos,
      'total': total,
      'excedenteCentavos': excedenteCentavos,
      'isPadrao': _isPadrao,
      'desafioCompartilhado': desafioCompartilhadoParaSalvar,
      if (codigoIdentificacaoParaSalvar.isNotEmpty)
        'codigoIdentificacao': codigoIdentificacaoParaSalvar,
      'codigoCompartilhado': codigoCompartilhadoParaSalvar,
      'ownerUid': ownerUidParaSalvar,
      if (_desafioOrigemUid.isNotEmpty) 'desafioOrigemUid': _desafioOrigemUid,
      if (_desafioOrigemId.isNotEmpty) 'desafioOrigemId': _desafioOrigemId,
      'statusParticipante': _statusParticipante,
      'senhaSaque': _senhaSaque,
      ..._camposBancoParaSalvar(_bancoSelecionado),
    }, SetOptions(merge: true));

    if (kDebugMode) {
      debugPrint(
        '[salvarDados] doc local salvo: desafio=${widget.desafioId} total=$total depositos=${depositos.where((d) => d).length}',
      );
    }

    if (desafioCompartilhadoParaSalvar &&
        codigoCompartilhadoParaSalvar.isNotEmpty) {
      final compartilhadoRef = widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigoCompartilhadoParaSalvar);

      Future<void> salvarNoCompartilhado({
        required bool incluirCamposCriador,
      }) async {
        if (forcarSobrescritaCompartilhada) {
          await compartilhadoRef.set({
            'nome': nomeDesafio,
            'quantidadeDepositos': quantidadeDepositos,
            'listaDepositos': depositos,
            'total': total,
            'excedenteCentavos': excedenteCentavos,
            if (incluirCamposCriador && ownerUidParaSalvar.isNotEmpty)
              'ownerUid': ownerUidParaSalvar,
            if (incluirCamposCriador && _desafioOrigemUid.isNotEmpty)
              'desafioOrigemUid': _desafioOrigemUid,
            if (incluirCamposCriador && _desafioOrigemId.isNotEmpty)
              'desafioOrigemId': _desafioOrigemId,
            'senhaSaque': _senhaSaque,
            ..._camposBancoParaSalvar(_bancoSelecionado),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          return;
        }

        var quantidadeMesclada = quantidadeDepositos;
        var totalMesclado = total;
        var depositosMesclados = List<bool>.from(depositos);

        await widget.firestore.runTransaction((transaction) async {
          final compartilhadoSnap = await transaction.get(compartilhadoRef);
          final compartilhadoData =
              compartilhadoSnap.data() ?? <String, dynamic>{};

          final listaRemotaBruta = List.of(
            compartilhadoData['listaDepositos'] ??
                compartilhadoData['depositos'] ??
                const <bool>[],
          );

          final mergeResult = mergeSharedChallengeDeposits(
            quantidadeLocal: quantidadeDepositos,
            listaLocal: depositos,
            quantidadeRemota: (compartilhadoData['quantidadeDepositos'] as num?)
                ?.toInt(),
            listaRemotaRaw: listaRemotaBruta,
            listaBaseAntesDaMutacao: listaDepositosAntesDaMutacao,
          );

          quantidadeMesclada = mergeResult.quantidadeDepositos;
          depositosMesclados = mergeResult.listaDepositos;
          totalMesclado = mergeResult.total;

          transaction.set(compartilhadoRef, {
            'nome': nomeDesafio,
            'quantidadeDepositos': quantidadeMesclada,
            'listaDepositos': depositosMesclados,
            'total': totalMesclado,
            'excedenteCentavos': excedenteCentavos,
            if (incluirCamposCriador && ownerUidParaSalvar.isNotEmpty)
              'ownerUid': ownerUidParaSalvar,
            if (incluirCamposCriador && _desafioOrigemUid.isNotEmpty)
              'desafioOrigemUid': _desafioOrigemUid,
            if (incluirCamposCriador && _desafioOrigemId.isNotEmpty)
              'desafioOrigemId': _desafioOrigemId,
            'senhaSaque': _senhaSaque,
            ..._camposBancoParaSalvar(_bancoSelecionado),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });

        final houveMudancaLocal =
            quantidadeMesclada != quantidadeDepositos ||
            totalMesclado != total ||
            !listEquals(depositosMesclados, depositos);
        if (!houveMudancaLocal) return;

        if (mounted) {
          setState(() {
            quantidadeDepositos = quantidadeMesclada;
            totalValorPossivel =
                (quantidadeDepositos * (quantidadeDepositos + 1)) ~/ 2;
            depositos = List<bool>.from(depositosMesclados);
            total = totalMesclado;
          });
        } else {
          quantidadeDepositos = quantidadeMesclada;
          totalValorPossivel =
              (quantidadeDepositos * (quantidadeDepositos + 1)) ~/ 2;
          depositos = List<bool>.from(depositosMesclados);
          total = totalMesclado;
        }

        await doc.set({
          'quantidadeDepositos': quantidadeDepositos,
          'listaDepositos': depositos,
          'total': total,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      try {
        await salvarNoCompartilhado(incluirCamposCriador: ehCriador);
        if (kDebugMode) {
          debugPrint(
            '[salvarDados] compartilhado salvo: codigo=$codigoCompartilhadoParaSalvar total=$total',
          );
        }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;

        final candidatoCriador =
            ehCriador ||
            (_desafioOrigemId.isNotEmpty &&
                _desafioOrigemId == widget.desafioId);
        await _tentarAutorreparoPermissaoCompartilhado(
          codigoCompartilhado: codigoCompartilhadoParaSalvar,
          candidatoCriador: candidatoCriador,
        );

        final ehCriadorAtualizado = await _usuarioEhCriadorNoDesafioAtual();
        await salvarNoCompartilhado(incluirCamposCriador: ehCriadorAtualizado);
      }
    }

    await _sincronizarResumoPerfilDoUsuario(
      firestore: widget.firestore,
      uid: widget.auth.currentUser?.uid ?? '',
    );

    if (atualizarResumoPerfil) {
      await _atualizarResumoMedalhaPerfil();
    }

    if (kDebugMode) {
      debugPrint('[salvarDados] fim: desafio=${widget.desafioId}');
    }
  }

  Future<void> _tentarAutorreparoPermissaoCompartilhado({
    required String codigoCompartilhado,
    required bool candidatoCriador,
  }) async {
    final user = widget.auth.currentUser;
    final codigo = codigoCompartilhado.trim();
    if (user == null || codigo.isEmpty) return;

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigo);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) return;

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final ownerUidRemoto = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
    ]).trim();
    if (ownerUidRemoto.isNotEmpty) return;
    if (!candidatoCriador) return;

    final participantesRef = compartilhadoRef.collection('participantes');
    var participanteSnap = await participantesRef.doc(user.uid).get();

    if (!participanteSnap.exists) {
      final entradaDiretaCodigo =
          (compartilhadoData['entradaDiretaCodigo'] ?? '')
              .toString()
              .trim()
              .toUpperCase();

      if (entradaDiretaCodigo.isNotEmpty) {
        try {
          await participantesRef.doc(user.uid).set({
            'uid': user.uid,
            'nome': await _obterNomeUsuarioParaExibicao(user.uid),
            'email': (user.email ?? '').trim().toLowerCase(),
            'status': 'accepted',
            'entradaDiretaCodigo': entradaDiretaCodigo,
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          participanteSnap = await participantesRef.doc(user.uid).get();
        } catch (_) {}
      }
    }

    final statusParticipanteAtual = (participanteSnap.data()?['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final podePromoverOwner =
        !participanteSnap.exists || statusParticipanteAtual == 'accepted';
    if (!podePromoverOwner) return;

    final origemIdParaSalvar = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemId'],
      _desafioOrigemId,
      widget.desafioId,
    ]);

    await compartilhadoRef.set({
      'ownerUid': user.uid,
      'desafioOrigemUid': user.uid,
      'desafioOrigemId': origemIdParaSalvar,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (mounted) {
      setState(() {
        _ownerUid = user.uid;
        _desafioOrigemUid = user.uid;
        if (origemIdParaSalvar.isNotEmpty) {
          _desafioOrigemId = origemIdParaSalvar;
        }
        _statusParticipante = 'accepted';
      });
    } else {
      _ownerUid = user.uid;
      _desafioOrigemUid = user.uid;
      if (origemIdParaSalvar.isNotEmpty) {
        _desafioOrigemId = origemIdParaSalvar;
      }
      _statusParticipante = 'accepted';
    }

    final doc = _desafioDoc;
    if (doc != null) {
      try {
        await doc.set({
          'ownerUid': user.uid,
          'desafioOrigemUid': user.uid,
          if (origemIdParaSalvar.isNotEmpty)
            'desafioOrigemId': origemIdParaSalvar,
          'statusParticipante': 'accepted',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }
  }

  void atualizarTotal() {
    total = depositos.where((d) => d).length;
  }

  String formatarMoedaCentavos(int valorCentavos) {
    final reais = valorCentavos ~/ 100;
    final centavos = valorCentavos % 100;
    final reaisFormatado = _formatarInteiroComPontos(reais);
    return 'R\$ $reaisFormatado,${centavos.toString().padLeft(2, '0')}';
  }

  String _formatarInteiroComPontos(int valor) {
    final texto = valor.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < texto.length; i++) {
      final idx = texto.length - i;
      buffer.write(texto[i]);
      if (idx > 1 && idx % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  String formatarMoedaDouble(double valorReais) {
    return formatarMoedaCentavos((valorReais * 100).round());
  }

  int? parseValorParaCentavos(String texto) {
    final limpo = texto.replaceAll(RegExp(r'[^0-9,\.]'), '');
    if (limpo.isEmpty) return null;

    final decimalSimples = RegExp(r'^\d+[,.]\d{1,2}$');
    if (decimalSimples.hasMatch(limpo)) {
      final separador = limpo.contains(',') ? ',' : '.';
      final partes = limpo.split(separador);
      final parteInteira = int.tryParse(partes[0]);
      final parteDecimal = int.tryParse(partes[1].padRight(2, '0'));
      if (parteInteira == null || parteDecimal == null) return null;
      return parteInteira * 100 + parteDecimal;
    }

    final ultimaVirgula = limpo.lastIndexOf(',');
    final ultimoPonto = limpo.lastIndexOf('.');
    final indiceDecimal = max(ultimaVirgula, ultimoPonto);

    if (indiceDecimal == -1) {
      final inteiro = int.tryParse(limpo.replaceAll(RegExp(r'[^0-9]'), ''));
      if (inteiro == null) return null;
      return inteiro * 100;
    }

    final parteInteiraTexto = limpo
        .substring(0, indiceDecimal)
        .replaceAll(RegExp(r'[^0-9]'), '');
    final parteDecimalTexto = limpo
        .substring(indiceDecimal + 1)
        .replaceAll(RegExp(r'[^0-9]'), '');

    final parteInteira = int.tryParse(
      parteInteiraTexto.isEmpty ? '0' : parteInteiraTexto,
    );
    if (parteInteira == null) return null;

    final parteDecimalAjustada = parteDecimalTexto.isEmpty
        ? '00'
        : parteDecimalTexto.length == 1
        ? '${parteDecimalTexto}0'
        : parteDecimalTexto.substring(0, 2);
    final parteDecimal = int.tryParse(parteDecimalAjustada);
    if (parteDecimal == null) return null;

    return parteInteira * 100 + parteDecimal;
  }

  int calcularValorEstimadoCentavos() {
    var somaCentavos = 0;
    for (var i = 0; i < depositos.length; i++) {
      if (depositos[i]) somaCentavos += (i + 1) * 100;
    }
    return somaCentavos + excedenteCentavos;
  }

  List<int>? encontrarDepositosParaSaque(int valorDesejado) {
    final indicesMarcados = <int>[];
    for (var i = 0; i < depositos.length; i++) {
      if (depositos[i]) indicesMarcados.add(i);
    }

    final alcancavel = List<bool>.filled(valorDesejado + 1, false);
    final itemAnterior = List<int?>.filled(valorDesejado + 1, null);
    final somaAnterior = List<int?>.filled(valorDesejado + 1, null);

    alcancavel[0] = true;

    for (final idx in indicesMarcados) {
      final valor = idx + 1;
      for (var soma = valorDesejado; soma >= valor; soma--) {
        if (!alcancavel[soma] && alcancavel[soma - valor]) {
          alcancavel[soma] = true;
          itemAnterior[soma] = idx;
          somaAnterior[soma] = soma - valor;
        }
      }
    }

    if (!alcancavel[valorDesejado]) return null;

    final selecionados = <int>[];
    var somaAtual = valorDesejado;
    while (somaAtual > 0) {
      final idx = itemAnterior[somaAtual];
      final somaPrev = somaAnterior[somaAtual];
      if (idx == null || somaPrev == null) return null;
      selecionados.add(idx);
      somaAtual = somaPrev;
    }

    return selecionados;
  }

  List<int>? encontrarDepositosParaDeposito(int valorDesejado) {
    final indicesDisponiveis = <int>[];
    for (var i = depositos.length - 1; i >= 0; i--) {
      if (!depositos[i]) indicesDisponiveis.add(i);
    }

    final alcancavel = List<bool>.filled(valorDesejado + 1, false);
    final itemAnterior = List<int?>.filled(valorDesejado + 1, null);
    final somaAnterior = List<int?>.filled(valorDesejado + 1, null);

    alcancavel[0] = true;

    for (final idx in indicesDisponiveis) {
      final valor = idx + 1;
      for (var soma = valorDesejado; soma >= valor; soma--) {
        if (!alcancavel[soma] && alcancavel[soma - valor]) {
          alcancavel[soma] = true;
          itemAnterior[soma] = idx;
          somaAnterior[soma] = soma - valor;
        }
      }
    }

    if (!alcancavel[valorDesejado]) return null;

    final selecionados = <int>[];
    var somaAtual = valorDesejado;
    while (somaAtual > 0) {
      final idx = itemAnterior[somaAtual];
      final somaPrev = somaAnterior[somaAtual];
      if (idx == null || somaPrev == null) return null;
      selecionados.add(idx);
      somaAtual = somaPrev;
    }

    return selecionados;
  }

  Future<void> mostrarPopupIndice(int idx, int valorCentavosDigitado) async {
    // Popup de confirmação de depósito realizado temporariamente desativado
    // final mensagem =
    //     'Índice \\${idx + 1} marcado como pago\\nValor depositado: \\${formatarMoedaCentavos(valorCentavosDigitado)}';
    // if (!mounted) return;
    // showDialog<void>(
    //   context: context,
    //   barrierDismissible: false,
    //   builder: (_) => AlertDialog(
    //     title: const Text('Depósito Realizado!'),
    //     content: Text(mensagem),
    //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    //   ),
    // );
    // await Future.delayed(const Duration(seconds: 2));
    // if (mounted) {
    //   Navigator.of(context).pop();
    // }
  }

  Future<void> toggleDeposito(int idx) async {
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    if (ehCriador && _statusParticipante != 'accepted' && mounted) {
      setState(() => _statusParticipante = 'accepted');
      unawaited(salvarDados());
    }

    if (_temDesafioCompartilhado &&
        !ehCriador &&
        _statusParticipante != 'accepted') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aguarde a aprovação do criador para marcar depósitos.',
          ),
        ),
      );
      return;
    }

    if (depositos[idx]) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esse índice já está marcado. Para desmarcar, use Saque de emergência.',
          ),
        ),
      );
      return;
    }

    final banco = _bancoSelecionado;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar depósito'),
        content: Text(
          banco == null
              ? 'Você deseja marcar o depósito de ${formatarMoedaCentavos((idx + 1) * 100)}?\n\nEsse desafio foi criado sem instituição bancária, então a marcação será feita diretamente no app.'
              : 'Você deseja abrir ${banco.name} para realizar o depósito de ${formatarMoedaCentavos((idx + 1) * 100)}?\n\nO app será minimizado e, ao retornar, será solicitado que você confirme se o depósito foi realizado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Não'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sim'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await carregarDados();
    if (idx < 0 || idx >= depositos.length) return;

    if (depositos[idx]) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esse índice já está marcado. Para desmarcar, use Saque de emergência.',
          ),
        ),
      );
      return;
    }

    if (banco == null) {
      await _concluirDepositoConfirmado(idx);
      return;
    }

    _iniciarFluxoDepositoEmBanco(idx);
  }

  Future<void> randomDeposito() async {
    final indicesDisponiveis = <int>[];
    for (var i = 0; i < depositos.length; i++) {
      if (!depositos[i]) indicesDisponiveis.add(i);
    }

    if (indicesDisponiveis.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todos os depósitos já foram marcados.')),
      );
      return;
    }

    final random = Random();
    int? idxAnterior;
    var idx = indicesDisponiveis[random.nextInt(indicesDisponiveis.length)];

    while (true) {
      final acao = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Depósito aleatório'),
          content: Text(
            'Marcar depósito de ${formatarMoedaCentavos((idx + 1) * 100)}?\n\n'
            'Faça o depósito no cofrinho agora.\n\n'
            'Deseja continuar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'cancelar'),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'outro'),
              child: const Text('Outro índice'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'confirmar'),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (acao == 'confirmar') break;
      if (acao != 'outro') return;

      if (indicesDisponiveis.length == 1) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Só há um índice disponível no momento.'),
          ),
        );
        continue;
      }

      idxAnterior = idx;
      while (true) {
        final novoIdx =
            indicesDisponiveis[random.nextInt(indicesDisponiveis.length)];
        if (novoIdx != idxAnterior) {
          idx = novoIdx;
          break;
        }
      }
    }

    setState(() {
      depositos[idx] = true;
      atualizarTotal();
    });
    await salvarDados(
      mesclarDepositosCompartilhados: _temDesafioCompartilhado,
      atualizarResumoPerfil: false,
    );
    try {
      await _registrarHistoricoDeposito(
        valorCentavos: (idx + 1) * 100,
        tipo: 'indice_aleatorio',
        marcouIndice: true,
        quantidadeDepositosMarcados: 1,
        descricao: 'Depósito aleatório no índice ${idx + 1}',
      );
    } catch (_) {
      // Mantém o fluxo do depósito mesmo se falhar no histórico.
    }

    await _atualizarResumoMedalhaPerfil();
    try {
      await _registrarNotificacaoDeposito(
        valorCentavos: (idx + 1) * 100,
        descricao: 'Depósito aleatório no índice ${idx + 1}',
      );
    } catch (_) {
      // Não interrompe o fluxo se falhar ao registrar notificação.
    }
    await _processarConquistasENotificar();
    await mostrarPopupIndice(idx, (idx + 1) * 100);
    await _sincronizarNotificacoesInteligentesPosDeposito(
      valorCentavos: (idx + 1) * 100,
    );
  }

  /// Distribui automaticamente o valor entre múltiplos índices
  Future<void> depositarValorComDistribuicao(int valorCentavos) async {
    final valorReaisInformado = valorCentavos ~/ 100;
    final centavosRestantes = valorCentavos % 100;

    // Encontrar índices que somem o valor desejado
    final indicesDisponiveis = <int>[];
    for (var i = 0; i < depositos.length; i++) {
      if (!depositos[i]) indicesDisponiveis.add(i);
    }

    if (indicesDisponiveis.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todos os depósitos já foram marcados.')),
      );
      return;
    }
    // escolhe a melhor aproximação sem ultrapassar o valor.
    final random = Random();
    List<int> melhorCombinacao = [];
    var melhorSoma = -1;
    const tentativasAleatorias = 60;

    for (var tentativa = 0; tentativa < tentativasAleatorias; tentativa++) {
      final indicesEmbaralhados = [...indicesDisponiveis]..shuffle(random);

      final combinacaoExata = encontrarSomaExata(
        indicesEmbaralhados,
        valorReaisInformado,
      );
      if (combinacaoExata != null && combinacaoExata.isNotEmpty) {
        melhorCombinacao = combinacaoExata;
        melhorSoma = valorReaisInformado;
        break;
      }

      var somaAtual = 0;
      final usados = <int>[];
      for (final idx in indicesEmbaralhados) {
        final valorIndice = idx + 1;
        if (somaAtual + valorIndice <= valorReaisInformado) {
          somaAtual += valorIndice;
          usados.add(idx);
        }
      }

      if (usados.isEmpty) continue;

      if (somaAtual > melhorSoma ||
          (somaAtual == melhorSoma && random.nextBool())) {
        melhorSoma = somaAtual;
        melhorCombinacao = usados;
      }
    }

    if (melhorCombinacao.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível encontrar uma combinação de índices para R\$ ${(valorReaisInformado)},00.',
          ),
        ),
      );
      return;
    }

    final totalIndices = melhorCombinacao.fold<int>(0, (a, b) => a + (b + 1));
    var novoExcedenteCentavos = centavosRestantes;
    if (totalIndices != valorReaisInformado) {
      novoExcedenteCentavos += (valorReaisInformado - totalIndices).abs() * 100;
    }

    // Confirmação
    if (!mounted) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Distribuição de Depósitos'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Valor digitado: ${formatarMoedaCentavos(valorCentavos)}'),
              const SizedBox(height: 12),
              Text(
                'Índices a serem marcados (${melhorCombinacao.length}):',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                melhorCombinacao.map((i) => '${i + 1}').join(', '),
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text(
                'Total dos índices: ${formatarMoedaCentavos(totalIndices * 100)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (novoExcedenteCentavos > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Excedente: ${formatarMoedaCentavos(novoExcedenteCentavos)}',
                  style: const TextStyle(color: Colors.orange),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final indicesSeguros = melhorCombinacao
        .where((idx) => idx >= 0 && idx < depositos.length)
        .toList();

    if (indicesSeguros.length != melhorCombinacao.length) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A lista de depósitos mudou. Tente novamente.'),
        ),
      );
      return;
    }

    setState(() {
      for (final idx in indicesSeguros) {
        depositos[idx] = true;
      }
      total = depositos.where((d) => d).length;
      excedenteCentavos += novoExcedenteCentavos;
    });
    await salvarDados(
      mesclarDepositosCompartilhados: _temDesafioCompartilhado,
      atualizarResumoPerfil: false,
    );
    try {
      await _registrarHistoricoDeposito(
        valorCentavos: valorCentavos,
        tipo: 'distribuicao',
        marcouIndice: true,
        quantidadeDepositosMarcados: indicesSeguros.length,
        descricao: '${indicesSeguros.length} índice(s) marcados',
      );
    } catch (_) {
      // Mantém o fluxo do depósito mesmo se falhar no histórico.
    }

    await _atualizarResumoMedalhaPerfil();
    try {
      await _registrarNotificacaoDeposito(
        valorCentavos: valorCentavos,
        descricao: '${indicesSeguros.length} índice(s) marcados',
      );
    } catch (_) {
      // Não interrompe o fluxo se falhar ao registrar notificação.
    }
    await _processarConquistasENotificar();

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Depósitos Realizados'),
        content: Text(
          'Você distribuiu ${formatarMoedaCentavos(valorCentavos)} entre ${indicesSeguros.length} depósito(s):\n\n'
          '${indicesSeguros.map((i) => 'Índice ${i + 1} (R\$ ${(i + 1)},00)').join('\n')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    await _sincronizarNotificacoesInteligentesPosDeposito(
      valorCentavos: valorCentavos,
    );
  }

  /// Encontra uma combinação de índices que soma exatamente o valor desejado
  /// Retorna null se não encontrar combinação exata
  List<int>? encontrarSomaExata(List<int> indices, int valorAlvo) {
    if (indices.isEmpty) return null;

    // Usar programação dinâmica para encontrar se é possível
    final dp = <int, List<int>?>{};
    dp[0] = [];

    for (final idx in indices) {
      final valor = idx + 1;
      // Iterar de trás para frente para evitar usar o mesmo índice duas vezes
      final novasChaves = <int>[];
      for (final soma in dp.keys) {
        final novaSoma = soma + valor;
        if (novaSoma <= valorAlvo && !dp.containsKey(novaSoma)) {
          novasChaves.add(novaSoma);
        }
      }

      for (final novaSoma in novasChaves) {
        dp[novaSoma] = [...?dp[novaSoma - valor], idx];
      }

      if (dp.containsKey(valorAlvo) && dp[valorAlvo]!.isNotEmpty) {
        return dp[valorAlvo];
      }
    }

    return dp[valorAlvo];
  }

  /// Permite seleção de um único índice para depositar
  /// Escolhe automaticamente o índice de MAIOR PROXIMIDADE com o valor informado
  Future<void> depositarValorUnicoIndice(int valorCentavos) async {
    final valorReaisInformado = valorCentavos ~/ 100;

    final indicesDisponiveis = <int>[];
    for (var i = 0; i < depositos.length; i++) {
      if (!depositos[i]) indicesDisponiveis.add(i);
    }

    if (indicesDisponiveis.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todos os depósitos já foram marcados.')),
      );
      return;
    }

    // Encontrar o índice de MAIOR PROXIMIDADE com o valor informado
    int? indiceEscolhido;
    var menorDiferenca = 1 << 30;

    for (final idx in indicesDisponiveis) {
      final valorIndice = idx + 1;
      final diferenca = (valorIndice - valorReaisInformado).abs();

      if (diferenca < menorDiferenca) {
        menorDiferenca = diferenca;
        indiceEscolhido = idx;
      } else if (diferenca == menorDiferenca && indiceEscolhido != null) {
        // Se tiver empate de diferença, escolher o maior valor
        if (valorIndice > (indiceEscolhido + 1)) {
          indiceEscolhido = idx;
        }
      }
    }

    if (indiceEscolhido == null) return;

    // Garantir que indiceEscolhido é not-null
    final indiceEscolhidoFinal = indiceEscolhido;

    // Calcular excedente
    var novoExcedenteCentavos = valorCentavos;
    final valorIndice = (indiceEscolhidoFinal + 1) * 100;
    if (valorCentavos > valorIndice) {
      novoExcedenteCentavos = valorCentavos - valorIndice;
    } else if (valorCentavos < valorIndice) {
      novoExcedenteCentavos = 0;
    } else {
      novoExcedenteCentavos = 0;
    }

    // Mostrar confirmação com o índice automaticamente escolhido
    if (!mounted) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Depósito Único - Índice Automático'),
        content: Text(
          'Valor digitado: ${formatarMoedaCentavos(valorCentavos)}\n\n'
          'Índice selecionado automaticamente: ${indiceEscolhidoFinal + 1}\n'
          'Valor do índice: ${formatarMoedaCentavos(valorIndice)}\n\n'
          'Diferença: ${formatarMoedaCentavos((menorDiferenca * 100).abs())}\n'
          '${novoExcedenteCentavos > 0 ? "Excedente: ${formatarMoedaCentavos(novoExcedenteCentavos)}" : ""}\n\n'
          'Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await carregarDados();
    if (indiceEscolhidoFinal < 0 || indiceEscolhidoFinal >= depositos.length) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A lista de depósitos mudou. Tente novamente.'),
        ),
      );
      return;
    }
    if (depositos[indiceEscolhidoFinal]) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esse índice já foi marcado por outra conta. Tente novamente.',
          ),
        ),
      );
      return;
    }

    setState(() {
      depositos[indiceEscolhidoFinal] = true;
      total = depositos.where((d) => d).length;
      excedenteCentavos += novoExcedenteCentavos;
    });
    await salvarDados(
      mesclarDepositosCompartilhados: _temDesafioCompartilhado,
      atualizarResumoPerfil: false,
    );
    try {
      await _registrarHistoricoDeposito(
        valorCentavos: valorCentavos,
        tipo: 'indice_unico',
        marcouIndice: true,
        quantidadeDepositosMarcados: 1,
        descricao: 'Depósito único no índice ${indiceEscolhidoFinal + 1}',
      );
    } catch (_) {
      // Mantém o fluxo do depósito mesmo se falhar no histórico.
    }

    await _atualizarResumoMedalhaPerfil();
    try {
      await _registrarNotificacaoDeposito(
        valorCentavos: valorCentavos,
        descricao: 'Depósito único no índice ${indiceEscolhidoFinal + 1}',
      );
    } catch (_) {
      // Não interrompe o fluxo se falhar ao registrar notificação.
    }
    await _processarConquistasENotificar();
    await mostrarPopupIndice(indiceEscolhidoFinal, valorCentavos);
    await _sincronizarNotificacoesInteligentesPosDeposito(
      valorCentavos: valorCentavos,
    );
  }

  Future<void> depositarValor({int? valorSugestaoCentavos}) async {
    final valorInicial = valorSugestaoCentavos != null &&
            valorSugestaoCentavos > 0
        ? formatarMoedaCentavos(valorSugestaoCentavos)
        : '';
    final valorController = TextEditingController(text: valorInicial);

    final valorInformado = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Depositar valor'),
        content: TextField(
          controller: valorController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [CurrencyPtBrInputFormatter()],
          decoration: InputDecoration(
            labelText: 'Informe o valor total (ex.: 50,50)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, valorController.text),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );

    final entrada = valorInformado?.trim() ?? '';
    if (entrada.isEmpty) return;

    final valorCentavos = parseValorParaCentavos(entrada);
    if (valorCentavos == null) {
      return;
    }

    await carregarDados();

    if (valorCentavos < 100) {
      setState(() {
        excedenteCentavos += valorCentavos;
      });
      await salvarDados(atualizarResumoPerfil: false);

      try {
        await _registrarHistoricoDeposito(
          valorCentavos: valorCentavos,
          tipo: 'cofre_centavos',
          marcouIndice: false,
          quantidadeDepositosMarcados: 0,
          descricao: 'Entrada no cofre sem marcação de índice',
        );
      } catch (_) {
        // Mantém o fluxo do depósito mesmo se falhar no histórico.
      }

      try {
        await _registrarNotificacaoDeposito(
          valorCentavos: valorCentavos,
          descricao: 'Entrada no cofre sem marcar índice',
        );
      } catch (_) {
        // Mantém o fluxo do depósito mesmo se falhar na notificação.
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Valor ${formatarMoedaCentavos(valorCentavos)} adicionado ao cofre sem marcar índice.',
          ),
        ),
      );
      await _sincronizarNotificacoesInteligentesPosDeposito(
        valorCentavos: valorCentavos,
      );
      return;
    }

    // Mostrar opções de tipo de depósito
    if (!mounted) return;
    final tipoDeposito = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tipo de Depósito'),
        content: const Text('Como você gostaria de depositar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'distribuicao'),
            child: const Text('Distribuição Automática'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'unico'),
            child: const Text('Seleção Única'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (tipoDeposito == 'distribuicao') {
      await depositarValorComDistribuicao(valorCentavos);
    } else if (tipoDeposito == 'unico') {
      await depositarValorUnicoIndice(valorCentavos);
    }
  }

  Future<void> resetarDepositos() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Redefinir tudo'),
        content: const Text('Limpar todos os depósitos?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sim, limpar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() {
      depositos = List.generate(quantidadeDepositos, (_) => false);
      total = 0;
      excedenteCentavos = 0;
    });
    await salvarDados(forcarSobrescritaCompartilhada: true);

    // Também limpa o histórico de depósitos do desafio atual (se existir)
    // para evitar que contagens legadas sejam reaplicadas ao perfil.
    try {
      final doc = _desafioDoc;
      if (doc != null) {
        await _limparSubcolecao(doc.collection('historico_depositos'));
      }
    } catch (_) {}

    // Força atualizar o resumo do perfil após limpeza.
    await _atualizarResumoMedalhaPerfil();
  }

  /// Calcula quais índices desmarcados são necessários para que o total
  /// seja consistente com os depósitos marcados.
  /// Retorna em ordem decrescente de valor.
  List<int> calcularIndicesDesmarca(int valorTotalAtual) {
    // Soma dos depósitos marcados
    var somaDepositos = 0;
    for (var i = 0; i < depositos.length; i++) {
      if (depositos[i]) somaDepositos += (i + 1);
    }

    final diferenca = somaDepositos - valorTotalAtual;
    if (diferenca <= 0) return [];

    // Prioriza sempre o índice 1 (centavos) se ele estiver marcado e a diferença for >= 1
    if (depositos.isNotEmpty && depositos[0] && diferenca >= 1) {
      // Se a diferença for exatamente 1, desmarque só o índice 1
      if (diferenca == 1) {
        return [0];
      }
      // Se a diferença for maior, tenta incluir o índice 1 em combinações
      final restantes = <int>[];
      for (var i = 1; i < depositos.length; i++) {
        if (depositos[i]) restantes.add(i);
      }
      // Tenta encontrar combinação exata incluindo o índice 1
      final combinacaoCom1 = encontrarSomaExata([0, ...restantes], diferenca);
      if (combinacaoCom1 != null && combinacaoCom1.isNotEmpty) {
        return combinacaoCom1;
      }
    }

    // Tenta combinação exata determinística (menor quantidade de índices, menor valor total)
    final combinacaoExata = encontrarDepositosParaSaque(diferenca);
    if (combinacaoExata != null && combinacaoExata.isNotEmpty) {
      // Ordena para sempre pegar a menor combinação possível
      combinacaoExata.sort();
      return combinacaoExata;
    }

    // Fallback: remove o menor índice capaz de cobrir a diferença (prioriza índice 1)
    for (var i = 0; i < depositos.length; i++) {
      if (depositos[i] && (i + 1) >= diferenca) {
        return <int>[i];
      }
    }

    // Último fallback: estratégia gulosa crescente, sempre começando pelo índice 1
    final indices = <int>[];
    var resto = diferenca;
    for (var i = 0; i < depositos.length; i++) {
      if (resto <= 0) break;
      if (depositos[i]) {
        indices.add(i);
        resto -= (i + 1);
      }
    }

    return indices;
  }

  bool _cofreSuperiorASomaTodosIndices() {
    final somaTodosIndicesCentavos = totalValorPossivel * 100;
    return excedenteCentavos > somaTodosIndicesCentavos;
  }

  List<int>? _selecionarIndicesParaSaqueCentavos(int valorSaqueCentavos) {
    if (valorSaqueCentavos <= 0) return <int>[];

    final indicesMarcados = <int>[];
    for (var i = 0; i < depositos.length; i++) {
      if (depositos[i]) indicesMarcados.add(i);
    }
    if (indicesMarcados.isEmpty) return null;

    final selecionados = <int>[];
    final disponiveis = <int>[...indicesMarcados];
    var restanteCentavos = valorSaqueCentavos;

    // Escolhe o índice mais próximo do restante:
    // 1) maior valor <= restante; se não existir,
    // 2) menor valor > restante.
    while (restanteCentavos > 0 && disponiveis.isNotEmpty) {
      int? escolhido;

      for (final idx in disponiveis) {
        final valor = (idx + 1) * 100;
        if (valor <= restanteCentavos) {
          if (escolhido == null || valor > ((escolhido + 1) * 100)) {
            escolhido = idx;
          }
        }
      }

      if (escolhido == null) {
        for (final idx in disponiveis) {
          final valor = (idx + 1) * 100;
          if (escolhido == null || valor < ((escolhido + 1) * 100)) {
            escolhido = idx;
          }
        }
      }

      if (escolhido == null) break;

      selecionados.add(escolhido);
      disponiveis.remove(escolhido);
      restanteCentavos -= (escolhido + 1) * 100;
    }

    if (selecionados.isEmpty) return null;
    return selecionados;
  }

  /// Executa a lógica do saque de emergência conforme as regras especificadas
  ResultadoSaque executarSaqueComNovaLogica(int valorSaqueReais) {
    const limiteRecarga = 20100; // R$ 20.100,00

    final totalAntesSaqueCentavos = calcularValorEstimadoCentavos();
    final totalAntesSaqueReais = totalAntesSaqueCentavos ~/ 100;

    var indicesDesmarcados = <int>[];
    var totalDesmarcado = 0;
    var novoExcedente = excedenteCentavos;

    if (totalAntesSaqueReais < limiteRecarga) {
      // Regra 1: Se total ANTES < R$ 20.100, desmarcar índices necessários
      final totalAposSaque = totalAntesSaqueReais - valorSaqueReais;

      indicesDesmarcados = calcularIndicesDesmarca(totalAposSaque);
      for (final idx in indicesDesmarcados) {
        totalDesmarcado += (idx + 1);
      }

      // Reduzir o valor total
      novoExcedente -= (valorSaqueReais * 100);
      if (novoExcedente < 0) {
        novoExcedente = 0; // Não deve ficar negativo
      }
    } else {
      // Regra 2: Se total ANTES >= R$ 20.100
      final totalAposSaque = totalAntesSaqueReais - valorSaqueReais;

      if (totalAposSaque >= limiteRecarga) {
        // Regra 2a: Se APÓS >= R$ 20.100, apenas reduzir o excedente
        novoExcedente -= (valorSaqueReais * 100);
        if (novoExcedente < 0) {
          novoExcedente = 0;
        }
        indicesDesmarcados = [];
        totalDesmarcado = 0;
      } else {
        // Regra 2b: Se APÓS < R$ 20.100, desmarcar índices necessários
        indicesDesmarcados = calcularIndicesDesmarca(totalAposSaque);
        for (final idx in indicesDesmarcados) {
          totalDesmarcado += (idx + 1);
        }

        novoExcedente -= (valorSaqueReais * 100);
        if (novoExcedente < 0) {
          novoExcedente = 0;
        }
      }
    }

    return ResultadoSaque(
      valorSacadoReais: valorSaqueReais,
      indicesDesmarcados: indicesDesmarcados,
      totalDesmarcado: totalDesmarcado,
      mostrarExcedente: novoExcedente > 0,
      descricaoExcedente: 'R\$ ${(novoExcedente / 100).toStringAsFixed(2)}',
    );
  }

  /// Mostra um popup temporário com informações sobre o saque
  Future<void> mostrarPopupSaque(ResultadoSaque resultado) async {
    final mensagem = resultado.obterMensagem();

    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        title: const Text('Saque Realizado'),
        content: Text(mensagem),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      await Navigator.of(context).maybePop();
    }
  }

  /// Calcula o percentual de conclusão do desafio
  double obterPercentualConclusao() {
    if (totalValorPossivel <= 0) return 0.0;
    final totalAtual = calcularValorEstimadoCentavos() ~/ 100;
    return (totalAtual / totalValorPossivel).clamp(0.0, 1.0);
  }

  /// Obtém o valor restante para completar o desafio
  int obterValorRestante() {
    final totalAtual = calcularValorEstimadoCentavos() ~/ 100;
    return (totalValorPossivel - totalAtual).clamp(0, totalValorPossivel);
  }

  /// Mostra popup melhorado de saque com data/hora
  Future<void> mostrarPopupSaqueComData(ResultadoSaque resultado) async {
    final agora = DateTime.now();
    final dataFormatada = _formatarDataHora(agora);

    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        title: const Text('✅ Saque Realizado'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoItem(
                'Valor Sacado:',
                formatarMoedaCentavos(resultado.valorSacadoReais * 100),
              ),
              const SizedBox(height: 12),
              _buildInfoItem('Data e Hora:', dataFormatada),
              const SizedBox(height: 12),
              if (resultado.indicesDesmarcados.isNotEmpty) ...[
                _buildInfoItem(
                  'Índices Desmarcados (${resultado.indicesDesmarcados.length}):',
                  resultado.indicesDesmarcados
                      .map((i) => (i + 1).toString())
                      .join(', '),
                ),
                const SizedBox(height: 12),
              ],
              _buildInfoItem(
                'Saldo Restante:',
                formatarMoedaCentavos(calcularValorEstimadoCentavos()),
              ),
              const SizedBox(height: 12),
              _buildInfoItem(
                'Progresso:',
                '${(obterPercentualConclusao() * 100).toStringAsFixed(1)}%',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      try {
        await Navigator.of(context).maybePop();
      } catch (e) {
        // Dialog já foi fechada
      }
    }
  }

  /// Widget para exibir itens de informação
  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        const SizedBox(height: 4),
        SelectableText(value, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  /// Exibe uma frase motivacional sem repetir a última imediatamente.
  void _mostrarProximaFraseMotivacional() {
    _cancelarFraseMotivacionalAutomatica();
    if (_frasesMotivacionais.isEmpty) return;

    final random = Random();
    var novoIndice = random.nextInt(_frasesMotivacionais.length);

    if (_frasesMotivacionais.length > 1) {
      while (novoIndice == _indiceFraseAtual) {
        novoIndice = random.nextInt(_frasesMotivacionais.length);
      }
    }

    setState(() {
      _indiceFraseAtual = novoIndice;
      _fraseMotivacionalVisivel = _frasesMotivacionais[novoIndice];
    });
  }

  void _ocultarFraseMotivacional() {
    if (!mounted || _fraseMotivacionalVisivel == null) return;

    setState(() {
      _fraseMotivacionalVisivel = null;
    });
  }

  /// Obtém lista de achievements conquistados
  List<Achievement> obterAchievementsConcluidos() {
    final percentual = obterPercentualConclusao();
    final depositosCompletos = depositos.where((d) => d).length;

    return achievements
        .where((a) => a.isAchieved(depositosCompletos, percentual * 100))
        .toList();
  }

  /// Simula rendimento do valor guardado
  ProjecaoRendimento simularRendimento(String tipo, int meses) {
    final valorAtual = calcularValorEstimadoCentavos() / 100;
    return ProjecaoRendimento.calcular(
      valorInicial: valorAtual,
      meses: meses,
      tipo: tipo,
    );
  }

  /// Envia notificação local
  Future<void> enviarNotificacao(String titulo, String mensagem) async {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$titulo: $mensagem')));
  }

  Future<void> _registrarNotificacaoDeposito({
    required int valorCentavos,
    required String descricao,
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final codigoCompartilhado = _codigoCompartilhado.trim();
    if (codigoCompartilhado.isNotEmpty) {
      final autorNome = await _obterNomeUsuarioParaExibicao(user.uid);
      await _notificarMembrosDesafioCompartilhado(
        codigoCompartilhado: codigoCompartilhado,
        titulo: 'Depósito compartilhado',
        mensagem:
            '$autorNome registrou um depósito de ${formatarMoedaCentavos(valorCentavos)} em "$nomeDesafio" ($descricao).',
        tipo: 'deposito_concluido',
        extras: {
          'desafioId': widget.desafioId,
          'codigoCompartilhado': codigoCompartilhado,
          'valorCentavos': valorCentavos,
          'descricao': descricao,
        },
      );
      await _sincronizarBackupPerfilTesteAnonimo();
      return;
    }

    await _usuarioDocRef(user.uid).collection('notificacoes').add({
      'titulo': 'Depósito concluído',
      'mensagem':
          'Você concluiu um depósito de ${formatarMoedaCentavos(valorCentavos)} em "$nomeDesafio" ($descricao).',
      'tipo': 'deposito_concluido',
      'lida': false,
      'payload': {
        'desafioId': widget.desafioId,
        'desafioNome': nomeDesafio,
        'valorCentavos': valorCentavos,
        'descricao': descricao,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _sincronizarBackupPerfilTesteAnonimo();
  }

  Future<void> _registrarNotificacaoSaque({
    required int valorSaqueCentavos,
    required ResultadoSaque resultado,
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final codigoCompartilhado = _codigoCompartilhado.trim();

    final listaIndices = resultado.indicesDesmarcados
        .map((i) => (i + 1).toString())
        .join(', ');
    final detalhesIndices = resultado.indicesDesmarcados.isEmpty
        ? 'Nenhum índice foi desmarcado.'
        : 'Índices desmarcados: $listaIndices.';

    if (codigoCompartilhado.isNotEmpty) {
      final autorNome = await _obterNomeUsuarioParaExibicao(user.uid);
      await _notificarMembrosDesafioCompartilhado(
        codigoCompartilhado: codigoCompartilhado,
        titulo: 'Saque de emergência',
        mensagem:
            '$autorNome registrou um saque de ${formatarMoedaCentavos(valorSaqueCentavos)} em "$nomeDesafio". $detalhesIndices',
        tipo: 'saque_realizado',
        extras: {
          'desafioId': widget.desafioId,
          'codigoCompartilhado': codigoCompartilhado,
          'valorSaqueCentavos': valorSaqueCentavos,
          'indicesDesmarcados': resultado.indicesDesmarcados,
          'totalDesmarcado': resultado.totalDesmarcado,
        },
      );
      await _sincronizarBackupPerfilTesteAnonimo();
      return;
    }

    await _usuarioDocRef(user.uid).collection('notificacoes').add({
      'titulo': 'Saque de emergência realizado',
      'mensagem':
          'Você sacou ${formatarMoedaCentavos(valorSaqueCentavos)} em "$nomeDesafio". $detalhesIndices',
      'tipo': 'saque_realizado',
      'lida': false,
      'payload': {
        'desafioId': widget.desafioId,
        'desafioNome': nomeDesafio,
        'valorSaqueCentavos': valorSaqueCentavos,
        'indicesDesmarcados': resultado.indicesDesmarcados,
        'totalDesmarcado': resultado.totalDesmarcado,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _sincronizarBackupPerfilTesteAnonimo();
  }

  Future<void> _registrarHistoricoDeposito({
    required int valorCentavos,
    required String tipo,
    required bool marcouIndice,
    required String descricao,
    int quantidadeDepositosMarcados = 0,
  }) async {
    final doc = _desafioDoc;
    if (doc == null) return;
    final user = widget.auth.currentUser;

    final historicoData = <String, dynamic>{
      'valorCentavos': valorCentavos,
      'tipo': tipo,
      'marcouIndice': marcouIndice,
      'quantidadeDepositosMarcados': quantidadeDepositosMarcados,
      'descricao': descricao,
      if (user != null) 'uid': user.uid,
      if (user != null) 'autorUid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (user != null) {
      try {
        await widget.firestore.runTransaction((transaction) async {
          final usuarioRef = widget.firestore
              .collection('usuarios')
              .doc(user.uid);
          final usuarioSnap = await transaction.get(usuarioRef);
          final depositosAtuais =
              (usuarioSnap.data()?['depositosMarcados'] as num?)?.toInt() ?? 0;
          final incremento = quantidadeDepositosMarcados < 0
              ? 0
              : quantidadeDepositosMarcados;
          final novoTotal = depositosAtuais + incremento;

          final historicoRef = doc.collection('historico_depositos').doc();
          transaction.set(historicoRef, historicoData);
          transaction.set(usuarioRef, {
            'depositosMarcados': novoTotal,
            'depositosMarcadosFonte': _kResumoDepositosFonteDireta,
            'nivelMedalha': _nivelMedalhaParaDepositos(novoTotal),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });
        return;
      } catch (e) {
        debugPrint('Falha ao atualizar contador direto do perfil: $e');
      }
    }

    await doc.collection('historico_depositos').add(historicoData);

    if (user != null) {
      await _atualizarResumoDepositosPerfilDireto(
        firestore: widget.firestore,
        uid: user.uid,
        quantidadeAdicional: quantidadeDepositosMarcados,
      );
    }
  }

  int _percentualDepositosAtuais() {
    if (depositos.isEmpty) return 0;
    final concluidos = depositos.where((d) => d).length;
    return ((concluidos / depositos.length) * 100).round();
  }

  Future<void> _sincronizarNotificacoesInteligentesPosDeposito({
    required int valorCentavos,
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    try {
      await RetentionNotifications.instance.onDepositCompleted(
        uid: user.uid,
        amountCentavos: valorCentavos,
        challengeId: widget.desafioId,
        challengeName: nomeDesafio,
        activeChallengeCount: 1,
        progressPercent: _percentualDepositosAtuais(),
        streakDays: 0,
        daysInactive: 0,
        ignoredCount: 0,
        depositedToday: true,
      );
    } catch (_) {}

    if (!mounted) return;
    try {
      await RetentionNotifications.instance.requestFriendlyPermissionPrompt(
        context,
      );
    } catch (_) {}
  }

  DocumentReference<Map<String, dynamic>> _usuarioDocRef(String uid) {
    return widget.firestore.collection('usuarios').doc(uid);
  }

  Future<void> _notificarUsuarioDesafioCompartilhado({
    required String uid,
    required String titulo,
    required String mensagem,
    required String tipo,
    Map<String, dynamic>? extras,
    String? notificationId,
  }) async {
    final uidLimpo = uid.trim();
    if (uidLimpo.isEmpty) return;

    final notificacoesRef = _usuarioDocRef(uidLimpo).collection('notificacoes');
    final dados = {
      'titulo': titulo,
      'mensagem': mensagem,
      'tipo': tipo,
      'createdAt': FieldValue.serverTimestamp(),
      'lida': false,
      ...?extras,
    };

    final notificationIdLimpo = notificationId?.trim() ?? '';
    if (notificationIdLimpo.isNotEmpty) {
      await notificacoesRef
          .doc(notificationIdLimpo)
          .set(dados, SetOptions(merge: true));
      return;
    }

    await notificacoesRef.add(dados);
  }

  Future<void> _limparNotificacoesSolicitacaoParticipante({
    required String criadorUid,
    required String codigoCompartilhado,
    required String participanteUid,
  }) async {
    final uidCriador = criadorUid.trim();
    final codigo = codigoCompartilhado.trim();
    final uidParticipante = participanteUid.trim();

    if (uidCriador.isEmpty || codigo.isEmpty || uidParticipante.isEmpty) {
      return;
    }

    final notificacoesSnap = await _usuarioDocRef(uidCriador)
        .collection('notificacoes')
        .where('tipo', isEqualTo: 'novo_participante')
        .get();

    if (notificacoesSnap.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    var alterou = false;

    for (final notificacaoDoc in notificacoesSnap.docs) {
      final data = notificacaoDoc.data();
      final codigoNotificacao = (data['codigoCompartilhado'] ?? '')
          .toString()
          .trim();
      final participanteNotificacao = (data['participanteUid'] ?? '')
          .toString()
          .trim();

      if (codigoNotificacao != codigo ||
          participanteNotificacao != uidParticipante) {
        continue;
      }

      batch.delete(notificacaoDoc.reference);
      alterou = true;
    }

    if (alterou) {
      await batch.commit();
    }
  }

  Future<Set<String>> _obterDestinatariosAtivosDesafioCompartilhado(
    String codigoCompartilhado, {
    Set<String> excluirUids = const <String>{},
  }) async {
    final destinatarios = <String>{};
    final codigoLimpo = codigoCompartilhado.trim();
    if (codigoLimpo.isEmpty) return destinatarios;

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoLimpo);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) return destinatarios;

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
    ]);
    if (ownerUid.isNotEmpty && !excluirUids.contains(ownerUid)) {
      destinatarios.add(ownerUid);
    }

    final participantesSnap = await compartilhadoRef
        .collection('participantes')
        .get();
    for (final participanteDoc in participantesSnap.docs) {
      final participanteData = participanteDoc.data();
      final participanteUid = _primeiroTextoNaoVazio([
        participanteData['uid'],
        participanteData['participanteUid'],
        participanteDoc.id,
      ]).trim();
      final status = (participanteData['status'] ?? '').toString().trim();
      if (participanteUid.isEmpty || status != 'accepted') continue;
      if (excluirUids.contains(participanteUid)) continue;
      destinatarios.add(participanteUid);
    }

    return destinatarios;
  }

  Future<void> _notificarMembrosDesafioCompartilhado({
    required String codigoCompartilhado,
    required String titulo,
    required String mensagem,
    required String tipo,
    Set<String> excluirUids = const <String>{},
    Map<String, dynamic>? extras,
  }) async {
    final destinatarios = await _obterDestinatariosAtivosDesafioCompartilhado(
      codigoCompartilhado,
      excluirUids: excluirUids,
    );

    if (destinatarios.isEmpty) return;

    await Future.wait(
      destinatarios.map((uid) {
        return _notificarUsuarioDesafioCompartilhado(
          uid: uid,
          titulo: titulo,
          mensagem: mensagem,
          tipo: tipo,
          extras: extras,
        );
      }),
    );
  }

  Future<void> _aprovarSolicitacaoParticipante({
    required String codigoCompartilhado,
    required String participanteUid,
    required String participanteNome,
    String participanteEmail = '',
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) {
      throw StateError('Usuário não autenticado para aprovar solicitação.');
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      throw StateError('Desafio compartilhado não encontrado.');
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final bancoFields = _camposBancoDoDocumento(compartilhadoData);
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    var ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
      _desafioOrigemUid,
      _ownerUid,
    ]);
    final origemIdCompartilhado = (compartilhadoData['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    final participantesRef = compartilhadoRef.collection('participantes');

    Future<bool> usuarioAtualRegistradoComoParticipante() async {
      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists) return true;

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUid.docs.isNotEmpty) return true;

      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUidLegado.docs.isNotEmpty) return true;

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty) {
        final participantePorEmail = await participantesRef
            .where('email', isEqualTo: emailAtual)
            .limit(1)
            .get();
        if (participantePorEmail.docs.isNotEmpty) return true;
      }

      return false;
    }

    Future<bool> usuarioAtualAceitoComoParticipante() async {
      bool statusAceito(Object? status) {
        return (status ?? '').toString().trim().toLowerCase() == 'accepted';
      }

      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists &&
          statusAceito(participantePorId.data()?['status'])) {
        return true;
      }

      Future<bool> existeAceito(Query<Map<String, dynamic>> consulta) async {
        final snap = await consulta.get();
        for (final doc in snap.docs) {
          if (statusAceito(doc.data()['status'])) {
            return true;
          }
        }
        return false;
      }

      if (await existeAceito(
        participantesRef.where('uid', isEqualTo: user.uid),
      )) {
        return true;
      }

      if (await existeAceito(
        participantesRef.where('participanteUid', isEqualTo: user.uid),
      )) {
        return true;
      }

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty &&
          await existeAceito(
            participantesRef.where('email', isEqualTo: emailAtual),
          )) {
        return true;
      }

      return false;
    }

    var origemIdLocal = _desafioOrigemId.trim();
    final origemIdsLocais = <String>{};
    var evidenciaCriadorLocal = false;
    if (origemIdLocal.isNotEmpty) {
      origemIdsLocais.add(origemIdLocal);
    }
    if (origemIdLocal.isEmpty) {
      final desafioAtualSnap = await _desafioDoc?.get();
      origemIdLocal = _primeiroTextoNaoVazio([
        desafioAtualSnap?.data()?['desafioOrigemId'],
        widget.desafioId,
      ]).trim();
      if (origemIdLocal.isNotEmpty) {
        origemIdsLocais.add(origemIdLocal);
      }
    }

    final desafiosLocais = await _desafiosRef(user.uid)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .limit(5)
        .get();
    if (desafiosLocais.docs.isNotEmpty) {
      for (final localDoc in desafiosLocais.docs) {
        final localData = localDoc.data();
        final origemIdCandidato = _primeiroTextoNaoVazio([
          localData['desafioOrigemId'],
          localDoc.id,
        ]).trim();
        if (origemIdCandidato.isNotEmpty) {
          origemIdsLocais.add(origemIdCandidato);
        }
        origemIdLocal = _primeiroTextoNaoVazio([
          origemIdLocal,
          origemIdCandidato,
        ]).trim();
        if (origemIdCompartilhado.isNotEmpty &&
            origemIdCandidato == origemIdCompartilhado) {
          origemIdLocal = origemIdCandidato;
        }
        final ownerLocal = _primeiroTextoNaoVazio([
          localData['desafioOrigemUid'],
          localData['ownerUid'],
        ]).trim();
        if (ownerLocal == user.uid) {
          evidenciaCriadorLocal = true;
          if (ownerUid.isEmpty) {
            ownerUid = user.uid;
          }
          if (origemIdCandidato.isNotEmpty) {
            origemIdLocal = origemIdCandidato;
          }
        }
      }

      if (ownerUid.isEmpty) {
        final localData = desafiosLocais.docs.first.data();
        ownerUid = _primeiroTextoNaoVazio([
          localData['desafioOrigemUid'],
          localData['ownerUid'],
          origemIdLocal,
          ownerUid,
        ]);
      }
    }

    final usuarioRegistradoComoParticipante =
        await usuarioAtualRegistradoComoParticipante();
    final usuarioAceitoComoParticipante =
        await usuarioAtualAceitoComoParticipante();
    final usuarioBloqueadoComoParticipante =
        usuarioRegistradoComoParticipante && !usuarioAceitoComoParticipante;
    var nomeAtualNormalizado = '';
    try {
      nomeAtualNormalizado = (await _obterNomeUsuarioParaExibicao(
        user.uid,
      )).trim().toLowerCase();
    } catch (_) {}
    final ownerNomeRemotoNormalizado = (compartilhadoData['ownerNome'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final ownerNomeConfirmaUsuario =
        ownerNomeRemotoNormalizado.isNotEmpty &&
        nomeAtualNormalizado.isNotEmpty &&
        nomeAtualNormalizado != 'participante' &&
        ownerNomeRemotoNormalizado == nomeAtualNormalizado;
    final temOrigemCompativelComCompartilhado =
        origemIdCompartilhado.isNotEmpty &&
        (origemIdsLocais.contains(origemIdCompartilhado) ||
            origemIdLocal == origemIdCompartilhado);
    final origemIdConfirmaCriador =
        temOrigemCompativelComCompartilhado ||
        (origemIdCompartilhado.isEmpty &&
            origemIdLocal.isNotEmpty &&
            origemIdLocal == widget.desafioId);
    final donoConfirmadoPorUid = ownerUid.isNotEmpty && ownerUid == user.uid;
    final donoSemUidMasConfirmadoLocalmente = ownerUid.isEmpty && ehCriador;
    final donoConfirmadoPorHeuristica =
        ownerUid.isEmpty &&
        (!usuarioRegistradoComoParticipante || usuarioAceitoComoParticipante) &&
        origemIdConfirmaCriador;
    final donoConfirmadoPorEstadoCriador =
        ehCriador &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario ||
            evidenciaCriadorLocal ||
            origemIdConfirmaCriador ||
            ownerUid.isEmpty);
    final donoConfirmadoPorConflitoLegado =
        ownerUid.isNotEmpty &&
        ownerUid != user.uid &&
        (ehCriador || evidenciaCriadorLocal) &&
        (temOrigemCompativelComCompartilhado ||
            origemIdCompartilhado.isEmpty) &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || !usuarioRegistradoComoParticipante);

    final autorizacaoCriadorIncerta =
        !donoConfirmadoPorUid &&
        !donoSemUidMasConfirmadoLocalmente &&
        !donoConfirmadoPorHeuristica &&
        !donoConfirmadoPorEstadoCriador &&
        !donoConfirmadoPorConflitoLegado;
    if (autorizacaoCriadorIncerta) {
      if (kDebugMode) {
        debugPrint(
          'Bloqueio aprovação/Challenge: ownerUid=$ownerUid '
          'ehCriador=$ehCriador origemCompartilhado=$origemIdCompartilhado '
          'origensLocais=${origemIdsLocais.join(',')} '
          'origemLocal=$origemIdLocal evidenciaCriadorLocal=$evidenciaCriadorLocal '
          'registradoParticipante=$usuarioRegistradoComoParticipante '
          'aceitoParticipante=$usuarioAceitoComoParticipante '
          'ownerNomeConfirmaUsuario=$ownerNomeConfirmaUsuario',
        );
      }
    }

    if ((donoConfirmadoPorUid ||
            donoSemUidMasConfirmadoLocalmente ||
            donoConfirmadoPorHeuristica ||
            donoConfirmadoPorEstadoCriador ||
            donoConfirmadoPorConflitoLegado) &&
        user.uid.isNotEmpty) {
      ownerUid = user.uid;
      final ownerUidBruto = (compartilhadoData['ownerUid'] ?? '')
          .toString()
          .trim();
      final origemUidBruta = (compartilhadoData['desafioOrigemUid'] ?? '')
          .toString()
          .trim();
      final camposCriadorVazios =
          ownerUidBruto.isEmpty && origemUidBruta.isEmpty;
      final podeAtualizarCamposCriador =
          ((ownerUidBruto.isEmpty || ownerUidBruto == user.uid) &&
              (origemUidBruta.isEmpty || origemUidBruta == user.uid)) ||
          (donoConfirmadoPorHeuristica && camposCriadorVazios) ||
          donoConfirmadoPorEstadoCriador ||
          donoConfirmadoPorConflitoLegado;

      if (podeAtualizarCamposCriador &&
          (ownerUidBruto != user.uid ||
              origemUidBruta != user.uid ||
              origemIdCompartilhado.isEmpty)) {
        try {
          await compartilhadoRef.set({
            'ownerUid': user.uid,
            'desafioOrigemUid': user.uid,
            if (origemIdCompartilhado.isEmpty)
              'desafioOrigemId': widget.desafioId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }
    }

    final desafioOrigemIdParaSalvar = origemIdCompartilhado.isNotEmpty
        ? origemIdCompartilhado
        : widget.desafioId;

    final quantidade =
        (compartilhadoData['quantidadeDepositos'] as num?)?.toInt() ?? 200;
    final nomeBase = (compartilhadoData['nome'] ?? 'Desafio compartilhado')
        .toString();
    final nomeCompartilhado = nomeBase.endsWith(' (Compartilhado)')
        ? nomeBase
        : '$nomeBase (Compartilhado)';

    final participanteUidLimpo = participanteUid.trim();
    final participanteNomeLimpo = participanteNome.trim();
    final participanteEmailLimpo = participanteEmail.trim();
    final participanteEmailNormalizado = participanteEmailLimpo.toLowerCase();

    Future<void> tentarAutorreparoPermissaoCriador() async {
      final entradaDiretaCodigo =
          (compartilhadoData['entradaDiretaCodigo'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
      final origemIdParaSalvar = _primeiroTextoNaoVazio([
        origemIdCompartilhado,
        _desafioOrigemId,
        widget.desafioId,
      ]);

      if (entradaDiretaCodigo.isNotEmpty) {
        try {
          await participantesRef.doc(user.uid).set({
            'uid': user.uid,
            'nome': await _obterNomeUsuarioParaExibicao(user.uid),
            'email': (user.email ?? '').trim().toLowerCase(),
            'status': 'accepted',
            'entradaDiretaCodigo': entradaDiretaCodigo,
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }

      try {
        await compartilhadoRef.set({
          'ownerUid': user.uid,
          'desafioOrigemUid': user.uid,
          'desafioOrigemId': origemIdParaSalvar,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      ownerUid = user.uid;
    }

    final consultasParticipante = <Future<QuerySnapshot<Map<String, dynamic>>>>[
      if (participanteUidLimpo.isNotEmpty)
        participantesRef.where('uid', isEqualTo: participanteUidLimpo).get(),
      if (participanteUidLimpo.isNotEmpty)
        participantesRef
            .where('participanteUid', isEqualTo: participanteUidLimpo)
            .get(),
      if (participanteEmailLimpo.isNotEmpty)
        participantesRef
            .where('email', isEqualTo: participanteEmailLimpo)
            .get(),
      if (participanteEmailNormalizado.isNotEmpty &&
          participanteEmailNormalizado != participanteEmailLimpo)
        participantesRef
            .where('email', isEqualTo: participanteEmailNormalizado)
            .get(),
      if (participanteNomeLimpo.isNotEmpty)
        participantesRef.where('nome', isEqualTo: participanteNomeLimpo).get(),
    ];
    final resultadosConsultasParticipante = await Future.wait(
      consultasParticipante,
    );

    bool docCorrespondeUidInformado(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (participanteUidLimpo.isEmpty) return false;
      final data = doc.data();
      final uidDoc = (data['uid'] ?? '').toString().trim();
      final uidLegadoDoc = (data['participanteUid'] ?? '').toString().trim();
      final docId = doc.id.trim();
      return docId == participanteUidLimpo ||
          uidDoc == participanteUidLimpo ||
          uidLegadoDoc == participanteUidLimpo;
    }

    final participanteUidConfirmado =
        participanteUidLimpo.isNotEmpty &&
        resultadosConsultasParticipante.any(
          (resultado) => resultado.docs.any(docCorrespondeUidInformado),
        );

    final referenciasParticipante = <DocumentReference<Map<String, dynamic>>>{
      ...resultadosConsultasParticipante.expand(
        (resultado) => resultado.docs.map((doc) => doc.reference),
      ),
    };

    if (participanteUidLimpo.isNotEmpty &&
        (referenciasParticipante.isEmpty || participanteUidConfirmado)) {
      referenciasParticipante.add(participantesRef.doc(participanteUidLimpo));
    }

    final uidsRelacionados = <String>{
      if (participanteUidConfirmado) participanteUidLimpo,
      ...resultadosConsultasParticipante.expand((resultado) {
        return resultado.docs.expand((doc) {
          final data = doc.data();
          final uidDoc = (data['uid'] ?? '').toString().trim();
          final uidLegadoDoc = (data['participanteUid'] ?? '')
              .toString()
              .trim();
          final docId = doc.id.trim();
          final docIdRepresentaUid =
              docId.isNotEmpty &&
              (docId == participanteUidLimpo ||
                  uidDoc == docId ||
                  uidLegadoDoc == docId);
          return <String>[uidDoc, uidLegadoDoc, if (docIdRepresentaUid) docId];
        });
      }),
    }..removeWhere((uid) => uid.isEmpty);

    if (uidsRelacionados.isEmpty && participanteUidLimpo.isNotEmpty) {
      uidsRelacionados.add(participanteUidLimpo);
    }

    Future<void> atualizarParticipanteAceito() async {
      var atualizouAlgum = false;
      for (final participanteRef in referenciasParticipante) {
        Map<String, dynamic>? participanteExistente;
        try {
          participanteExistente = (await participanteRef.get()).data();
        } catch (_) {}

        final uidExistente = (participanteExistente?['uid'] ?? '')
            .toString()
            .trim();
        final uidLegadoExistente =
            (participanteExistente?['participanteUid'] ?? '').toString().trim();
        final usarUidInformado =
            participanteUidLimpo.isNotEmpty &&
            (participanteUidConfirmado ||
                participanteRef.id.trim() == participanteUidLimpo);
        final uidCanonico = _primeiroTextoNaoVazio([
          uidExistente,
          uidLegadoExistente,
          if (usarUidInformado) participanteUidLimpo,
          participanteRef.id,
        ]).trim();
        try {
          await participanteRef.set({
            if (uidCanonico.isNotEmpty) 'uid': uidCanonico,
            if (uidCanonico.isNotEmpty) 'participanteUid': uidCanonico,
            'nome': participanteNomeLimpo.isNotEmpty
                ? participanteNomeLimpo
                : participanteNome,
            if (participanteEmailLimpo.isNotEmpty)
              'email': participanteEmailNormalizado,
            'status': 'accepted',
            'updatedAt': FieldValue.serverTimestamp(),
            'decidedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          atualizouAlgum = true;
        } on FirebaseException catch (e) {
          final podeIgnorarCriacaoCanonica =
              e.code == 'permission-denied' &&
              participanteRef.id == participanteUidLimpo;
          if (!podeIgnorarCriacaoCanonica) rethrow;
        }
      }

      if (!atualizouAlgum) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Falha ao atualizar o participante aprovado.',
        );
      }
    }

    try {
      await atualizarParticipanteAceito();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      await tentarAutorreparoPermissaoCriador();
      await atualizarParticipanteAceito();
    }

    final destinoRefs = <DocumentReference<Map<String, dynamic>>>[];
    for (final uidRelacionado in uidsRelacionados) {
      final desafiosExistentes = await _desafiosRef(
        uidRelacionado,
      ).where('codigoCompartilhado', isEqualTo: codigoCompartilhado).get();
      destinoRefs.addAll(desafiosExistentes.docs.map((doc) => doc.reference));
    }

    if (destinoRefs.isEmpty && participanteUidLimpo.isNotEmpty) {
      destinoRefs.add(_desafiosRef(participanteUidLimpo).doc());
    }

    final destinoRefsUnicos =
        <String, DocumentReference<Map<String, dynamic>>>{};
    for (final destinoRef in destinoRefs) {
      destinoRefsUnicos[destinoRef.path] = destinoRef;
    }

    for (final destinoRef in destinoRefsUnicos.values) {
      try {
        await destinoRef.set({
          'nome': nomeCompartilhado,
          'quantidadeDepositos': quantidade,
          'listaDepositos': List.generate(quantidade, (_) => false),
          'total': 0,
          'isPadrao': false,
          'desafioCompartilhado': true,
          'codigoCompartilhado': codigoCompartilhado,
          'desafioOrigemId': desafioOrigemIdParaSalvar,
          'desafioOrigemUid': ownerUid,
          'ownerUid': ownerUid,
          'ownerNome': (compartilhadoData['ownerNome'] ?? '').toString(),
          'senhaSaque': (compartilhadoData['senhaSaque'] ?? '').toString(),
          ...bancoFields,
          'statusParticipante': 'accepted',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (erro) {
        if (kDebugMode) {
          debugPrint(
            'Falha ao sincronizar desafio compartilhado em '
            '${destinoRef.path}: $erro',
          );
        }
      }
    }

    for (final uidRelacionado in uidsRelacionados) {
      try {
        await _limparNotificacoesSolicitacaoParticipante(
          criadorUid: ownerUid,
          codigoCompartilhado: codigoCompartilhado,
          participanteUid: uidRelacionado,
        );
      } catch (_) {}
    }

    try {
      await Future.wait(
        uidsRelacionados.map((uidRelacionado) {
          final notificationId = _idNotificacaoSolicitacaoAprovada(
            codigoCompartilhado: codigoCompartilhado,
            participanteUid: uidRelacionado,
          );
          return _notificarUsuarioDesafioCompartilhado(
            uid: uidRelacionado,
            titulo: 'Solicitação aprovada',
            mensagem:
                'Sua entrada no desafio "$nomeBase" foi aprovada pelo criador.',
            tipo: 'solicitacao_aprovada',
            extras: {
              'codigoCompartilhado': codigoCompartilhado,
              'participanteUid': participanteUidLimpo,
              'participanteNome': participanteNomeLimpo,
            },
            notificationId: notificationId,
          );
        }),
      );
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao notificar participante aprovado: $erro');
      }
    }
  }

  Future<void> _recusarSolicitacaoParticipante({
    required String codigoCompartilhado,
    required String participanteUid,
    required String participanteNome,
  }) async {
    final user = widget.auth.currentUser;
    if (user == null) {
      throw StateError('Usuário não autenticado para recusar solicitação.');
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      throw StateError('Desafio compartilhado não encontrado.');
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    var ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
      _desafioOrigemUid,
      _ownerUid,
    ]);
    final origemIdCompartilhado = (compartilhadoData['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    final participantesRef = compartilhadoRef.collection('participantes');

    Future<bool> usuarioAtualRegistradoComoParticipante() async {
      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists) return true;

      final participantePorUid = await participantesRef
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUid.docs.isNotEmpty) return true;

      final participantePorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (participantePorUidLegado.docs.isNotEmpty) return true;

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty) {
        final participantePorEmail = await participantesRef
            .where('email', isEqualTo: emailAtual)
            .limit(1)
            .get();
        if (participantePorEmail.docs.isNotEmpty) return true;
      }

      return false;
    }

    Future<bool> usuarioAtualAceitoComoParticipante() async {
      bool statusAceito(Object? status) {
        return (status ?? '').toString().trim().toLowerCase() == 'accepted';
      }

      final participantePorId = await participantesRef.doc(user.uid).get();
      if (participantePorId.exists &&
          statusAceito(participantePorId.data()?['status'])) {
        return true;
      }

      Future<bool> existeAceito(Query<Map<String, dynamic>> consulta) async {
        final snap = await consulta.get();
        for (final doc in snap.docs) {
          if (statusAceito(doc.data()['status'])) {
            return true;
          }
        }
        return false;
      }

      if (await existeAceito(
        participantesRef.where('uid', isEqualTo: user.uid),
      )) {
        return true;
      }

      if (await existeAceito(
        participantesRef.where('participanteUid', isEqualTo: user.uid),
      )) {
        return true;
      }

      final emailAtual = (user.email ?? '').trim();
      if (emailAtual.isNotEmpty &&
          await existeAceito(
            participantesRef.where('email', isEqualTo: emailAtual),
          )) {
        return true;
      }

      return false;
    }

    var origemIdLocal = _desafioOrigemId.trim();
    final origemIdsLocais = <String>{};
    var evidenciaCriadorLocal = false;
    if (origemIdLocal.isNotEmpty) {
      origemIdsLocais.add(origemIdLocal);
    }
    if (origemIdLocal.isEmpty) {
      final desafioAtualSnap = await _desafioDoc?.get();
      origemIdLocal = _primeiroTextoNaoVazio([
        desafioAtualSnap?.data()?['desafioOrigemId'],
        widget.desafioId,
      ]).trim();
      if (origemIdLocal.isNotEmpty) {
        origemIdsLocais.add(origemIdLocal);
      }
    }

    final desafiosLocais = await _desafiosRef(user.uid)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .limit(5)
        .get();
    if (desafiosLocais.docs.isNotEmpty) {
      for (final localDoc in desafiosLocais.docs) {
        final localData = localDoc.data();
        final origemIdCandidato = _primeiroTextoNaoVazio([
          localData['desafioOrigemId'],
          localDoc.id,
        ]).trim();
        if (origemIdCandidato.isNotEmpty) {
          origemIdsLocais.add(origemIdCandidato);
        }
        origemIdLocal = _primeiroTextoNaoVazio([
          origemIdLocal,
          origemIdCandidato,
        ]).trim();
        if (origemIdCompartilhado.isNotEmpty &&
            origemIdCandidato == origemIdCompartilhado) {
          origemIdLocal = origemIdCandidato;
        }
        final ownerLocal = _primeiroTextoNaoVazio([
          localData['desafioOrigemUid'],
          localData['ownerUid'],
        ]).trim();
        if (ownerLocal == user.uid) {
          evidenciaCriadorLocal = true;
          if (ownerUid.isEmpty) {
            ownerUid = user.uid;
          }
          if (origemIdCandidato.isNotEmpty) {
            origemIdLocal = origemIdCandidato;
          }
        }
      }

      if (ownerUid.isEmpty) {
        final localData = desafiosLocais.docs.first.data();
        ownerUid = _primeiroTextoNaoVazio([
          localData['desafioOrigemUid'],
          localData['ownerUid'],
          origemIdLocal,
          ownerUid,
        ]);
      }
    }

    final usuarioRegistradoComoParticipante =
        await usuarioAtualRegistradoComoParticipante();
    final usuarioAceitoComoParticipante =
        await usuarioAtualAceitoComoParticipante();
    final usuarioBloqueadoComoParticipante =
        usuarioRegistradoComoParticipante && !usuarioAceitoComoParticipante;
    var nomeAtualNormalizado = '';
    try {
      nomeAtualNormalizado = (await _obterNomeUsuarioParaExibicao(
        user.uid,
      )).trim().toLowerCase();
    } catch (_) {}
    final ownerNomeRemotoNormalizado = (compartilhadoData['ownerNome'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final ownerNomeConfirmaUsuario =
        ownerNomeRemotoNormalizado.isNotEmpty &&
        nomeAtualNormalizado.isNotEmpty &&
        nomeAtualNormalizado != 'participante' &&
        ownerNomeRemotoNormalizado == nomeAtualNormalizado;
    final temOrigemCompativelComCompartilhado =
        origemIdCompartilhado.isNotEmpty &&
        (origemIdsLocais.contains(origemIdCompartilhado) ||
            origemIdLocal == origemIdCompartilhado);
    final origemIdConfirmaCriador =
        temOrigemCompativelComCompartilhado ||
        (origemIdCompartilhado.isEmpty &&
            origemIdLocal.isNotEmpty &&
            origemIdLocal == widget.desafioId);
    final donoConfirmadoPorUid = ownerUid.isNotEmpty && ownerUid == user.uid;
    final donoSemUidMasConfirmadoLocalmente = ownerUid.isEmpty && ehCriador;
    final donoConfirmadoPorHeuristica =
        ownerUid.isEmpty &&
        (!usuarioRegistradoComoParticipante || usuarioAceitoComoParticipante) &&
        origemIdConfirmaCriador;
    final donoConfirmadoPorEstadoCriador =
        ehCriador &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario ||
            evidenciaCriadorLocal ||
            origemIdConfirmaCriador ||
            ownerUid.isEmpty);
    final donoConfirmadoPorConflitoLegado =
        ownerUid.isNotEmpty &&
        ownerUid != user.uid &&
        (ehCriador || evidenciaCriadorLocal) &&
        (temOrigemCompativelComCompartilhado ||
            origemIdCompartilhado.isEmpty) &&
        !usuarioBloqueadoComoParticipante &&
        (ownerNomeConfirmaUsuario || !usuarioRegistradoComoParticipante);

    final autorizacaoCriadorIncerta =
        !donoConfirmadoPorUid &&
        !donoSemUidMasConfirmadoLocalmente &&
        !donoConfirmadoPorHeuristica &&
        !donoConfirmadoPorEstadoCriador &&
        !donoConfirmadoPorConflitoLegado;
    if (autorizacaoCriadorIncerta) {
      if (kDebugMode) {
        debugPrint(
          'Bloqueio recusa/Challenge: ownerUid=$ownerUid '
          'ehCriador=$ehCriador origemCompartilhado=$origemIdCompartilhado '
          'origensLocais=${origemIdsLocais.join(',')} '
          'origemLocal=$origemIdLocal evidenciaCriadorLocal=$evidenciaCriadorLocal '
          'registradoParticipante=$usuarioRegistradoComoParticipante '
          'aceitoParticipante=$usuarioAceitoComoParticipante '
          'ownerNomeConfirmaUsuario=$ownerNomeConfirmaUsuario',
        );
      }
    }

    if ((donoConfirmadoPorUid ||
            donoSemUidMasConfirmadoLocalmente ||
            donoConfirmadoPorHeuristica ||
            donoConfirmadoPorEstadoCriador ||
            donoConfirmadoPorConflitoLegado) &&
        user.uid.isNotEmpty) {
      ownerUid = user.uid;
      final ownerUidBruto = (compartilhadoData['ownerUid'] ?? '')
          .toString()
          .trim();
      final origemUidBruta = (compartilhadoData['desafioOrigemUid'] ?? '')
          .toString()
          .trim();
      final camposCriadorVazios =
          ownerUidBruto.isEmpty && origemUidBruta.isEmpty;
      final podeAtualizarCamposCriador =
          ((ownerUidBruto.isEmpty || ownerUidBruto == user.uid) &&
              (origemUidBruta.isEmpty || origemUidBruta == user.uid)) ||
          (donoConfirmadoPorHeuristica && camposCriadorVazios) ||
          donoConfirmadoPorEstadoCriador ||
          donoConfirmadoPorConflitoLegado;

      if (podeAtualizarCamposCriador &&
          (ownerUidBruto != user.uid ||
              origemUidBruta != user.uid ||
              origemIdCompartilhado.isEmpty)) {
        try {
          await compartilhadoRef.set({
            'ownerUid': user.uid,
            'desafioOrigemUid': user.uid,
            if (origemIdCompartilhado.isEmpty)
              'desafioOrigemId': widget.desafioId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }
    }

    Future<void> tentarAutorreparoPermissaoCriador() async {
      final entradaDiretaCodigo =
          (compartilhadoData['entradaDiretaCodigo'] ?? '')
              .toString()
              .trim()
              .toUpperCase();
      final origemIdParaSalvar = _primeiroTextoNaoVazio([
        origemIdCompartilhado,
        _desafioOrigemId,
        widget.desafioId,
      ]);

      if (entradaDiretaCodigo.isNotEmpty) {
        try {
          await participantesRef.doc(user.uid).set({
            'uid': user.uid,
            'nome': await _obterNomeUsuarioParaExibicao(user.uid),
            'email': (user.email ?? '').trim(),
            'status': 'accepted',
            'entradaDiretaCodigo': entradaDiretaCodigo,
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }

      try {
        await compartilhadoRef.set({
          'ownerUid': user.uid,
          'desafioOrigemUid': user.uid,
          'desafioOrigemId': origemIdParaSalvar,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      ownerUid = user.uid;
    }

    final participantesPorUid = await participantesRef
        .where('uid', isEqualTo: participanteUid)
        .get();
    final participantesPorUidLegado = await participantesRef
        .where('participanteUid', isEqualTo: participanteUid)
        .get();
    final referenciasParticipante = <DocumentReference<Map<String, dynamic>>>{
      participantesRef.doc(participanteUid),
      ...participantesPorUid.docs.map((doc) => doc.reference),
      ...participantesPorUidLegado.docs.map((doc) => doc.reference),
    };

    Future<void> atualizarParticipanteRecusado() async {
      var atualizouAlgum = false;
      for (final participanteRef in referenciasParticipante) {
        try {
          await participanteRef.set({
            'uid': participanteUid,
            'participanteUid': participanteUid,
            'nome': participanteNome,
            'status': 'rejected',
            'updatedAt': FieldValue.serverTimestamp(),
            'decidedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          atualizouAlgum = true;
        } on FirebaseException catch (e) {
          final podeIgnorarCriacaoCanonica =
              e.code == 'permission-denied' &&
              participanteRef.id == participanteUid;
          if (!podeIgnorarCriacaoCanonica) rethrow;
        }
      }

      if (!atualizouAlgum) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Falha ao atualizar o participante recusado.',
        );
      }
    }

    try {
      await atualizarParticipanteRecusado();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      await tentarAutorreparoPermissaoCriador();
      await atualizarParticipanteRecusado();
    }

    final desafiosParticipante = await _desafiosRef(participanteUid)
        .where('desafioCompartilhado', isEqualTo: true)
        .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
        .get();
    for (final doc in desafiosParticipante.docs) {
      await doc.reference.delete();
    }

    try {
      await _limparNotificacoesSolicitacaoParticipante(
        criadorUid: ownerUid,
        codigoCompartilhado: codigoCompartilhado,
        participanteUid: participanteUid,
      );
    } catch (_) {}

    final nomeBase = (compartilhadoData['nome'] ?? 'Desafio compartilhado')
        .toString();
    try {
      await _notificarUsuarioDesafioCompartilhado(
        uid: participanteUid,
        titulo: 'Solicitação recusada',
        mensagem:
            'Sua solicitação para entrar no desafio "$nomeBase" foi recusada.',
        tipo: 'solicitacao_recusada',
        extras: {'codigoCompartilhado': codigoCompartilhado},
      );
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao notificar participante recusado: $erro');
      }
    }
  }

  Future<void> _notificarAtualizacaoDesafioCompartilhado({
    required String codigoCompartilhado,
    required String nomeDesafio,
    required List<String> camposAlterados,
  }) async {
    if (codigoCompartilhado.isEmpty || camposAlterados.isEmpty) return;
    final mensagem =
        'O desafio "$nomeDesafio" foi atualizado: ${camposAlterados.join(', ')}.';
    await _notificarMembrosDesafioCompartilhado(
      codigoCompartilhado: codigoCompartilhado,
      titulo: 'Desafio atualizado',
      mensagem: mensagem,
      tipo: 'desafio_atualizado',
      extras: {
        'codigoCompartilhado': codigoCompartilhado,
        'camposAlterados': camposAlterados,
      },
    );
  }

  Future<void> _notificarParticipantesExclusaoDesafioCompartilhadoAtual({
    required String ownerUid,
    required String codigoCompartilhado,
    required String nomeDesafio,
  }) async {
    if (codigoCompartilhado.isEmpty) return;

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    try {
      final participantesSnap = await compartilhadoRef
          .collection('participantes')
          .get();

      for (final participanteDoc in participantesSnap.docs) {
        final participanteData = participanteDoc.data();
        final participanteUid = _primeiroTextoNaoVazio([
          participanteData['uid'],
          participanteData['participanteUid'],
          participanteDoc.id,
        ]);
        final status = (participanteData['status'] ?? '').toString();

        if (participanteUid.isEmpty ||
            participanteUid == ownerUid ||
            status == 'rejected') {
          continue;
        }

        try {
          await _notificarUsuarioDesafioCompartilhado(
            uid: participanteUid,
            titulo: 'Desafio excluído',
            mensagem:
                'O criador excluiu o desafio "$nomeDesafio". Ele não está mais disponível.',
            tipo: 'desafio_excluido',
            extras: {'codigoCompartilhado': codigoCompartilhado},
          );
        } catch (erro) {
          if (kDebugMode) {
            debugPrint('Falha ao notificar participante sobre exclusão: $erro');
          }
        }

        try {
          final desafiosParticipante = await _desafiosRef(participanteUid)
              .where('desafioCompartilhado', isEqualTo: true)
              .where('codigoCompartilhado', isEqualTo: codigoCompartilhado)
              .get();
          for (final doc in desafiosParticipante.docs) {
            await doc.reference.delete();
          }
        } catch (erro) {
          if (kDebugMode) {
            debugPrint(
              'Falha ao limpar desafio compartilhado do participante: $erro',
            );
          }
        }
      }
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao carregar participantes para exclusão: $erro');
      }
    }

    try {
      await compartilhadoRef.delete();
    } catch (erro) {
      if (kDebugMode) {
        debugPrint('Falha ao excluir documento raiz compartilhado: $erro');
      }
    }

    try {
      await _limparSubcolecao(compartilhadoRef.collection('participantes'));
    } catch (erro) {
      if (kDebugMode) {
        debugPrint(
          'Falha ao limpar participantes do desafio compartilhado: $erro',
        );
      }
    }
  }

  String _rotuloStatusParticipante(String status) {
    switch (status) {
      case 'accepted':
        return 'Aceito';
      case 'pending':
        return 'Pendente';
      case 'rejected':
        return 'Recusado';
      default:
        return 'Sem status';
    }
  }

  Color _corStatusParticipante(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  Future<String> _obterNomeUsuarioParaExibicao(String uid) async {
    if (uid.isEmpty) return 'Participante';

    try {
      final doc = await _usuarioDocRef(uid).get();
      final data = doc.data() ?? <String, dynamic>{};
      final nome = (data['nome'] ?? '').toString().trim();
      if (nome.isNotEmpty) return nome;
      final email = (data['email'] ?? '').toString().trim();
      if (email.isNotEmpty) return email;
    } catch (_) {}

    final user = widget.auth.currentUser;
    if (user?.uid == uid) {
      final nomeAuth = (user?.displayName ?? '').trim();
      if (nomeAuth.isNotEmpty) return nomeAuth;
      final emailAuth = (user?.email ?? '').trim();
      if (emailAuth.isNotEmpty) return emailAuth;
    }

    return 'Participante';
  }

  Future<bool> _removerParticipanteDoDesafioCompartilhado({
    required String codigoCompartilhado,
    required String nomeDesafio,
    required String ownerUid,
    required String participanteUid,
    required String participanteNome,
    required bool isSelf,
  }) async {
    final user = widget.auth.currentUser;
    final codigo = codigoCompartilhado.trim();
    final participanteUidLimpo = participanteUid.trim();
    if (user == null || codigo.isEmpty || participanteUidLimpo.isEmpty) {
      return false;
    }

    var ownerUidEfetivo = ownerUid.trim();
    final ehCriadorNoDesafio = await _usuarioEhCriadorNoDesafioAtual();

    if (isSelf) {
      if (user.uid != participanteUidLimpo) return false;
    } else {
      final donoPorUid =
          ownerUidEfetivo.isNotEmpty && user.uid == ownerUidEfetivo;
      final donoConfirmado = donoPorUid || ehCriadorNoDesafio;
      if (!donoConfirmado) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Somente o criador pode excluir participantes.'),
            ),
          );
        }
        return false;
      }
      ownerUidEfetivo = user.uid;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isSelf ? 'Sair do desafio' : 'Excluir participante'),
        content: Text(
          isSelf
              ? 'Deseja sair do desafio "$nomeDesafio"?'
              : 'Deseja excluir "$participanteNome" do desafio "$nomeDesafio"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isSelf ? 'Sair' : 'Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return false;

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigo);
    final participantesRef = compartilhadoRef.collection('participantes');

    Future<void> aplicarRemocao() async {
      final desafiosParticipante = await _desafiosRef(participanteUidLimpo)
          .where('desafioCompartilhado', isEqualTo: true)
          .where('codigoCompartilhado', isEqualTo: codigo)
          .get();

      for (final doc in desafiosParticipante.docs) {
        await doc.reference.delete();
      }

      final participantesPorUid = await participantesRef
          .where('uid', isEqualTo: participanteUidLimpo)
          .get();
      final participantesPorUidLegado = await participantesRef
          .where('participanteUid', isEqualTo: participanteUidLimpo)
          .get();
      final referenciasParticipante = <DocumentReference<Map<String, dynamic>>>{
        participantesRef.doc(participanteUidLimpo),
        ...participantesPorUid.docs.map((doc) => doc.reference),
        ...participantesPorUidLegado.docs.map((doc) => doc.reference),
      };
      for (final participanteRef in referenciasParticipante) {
        await participanteRef.delete();
      }
    }

    try {
      await aplicarRemocao();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied' || isSelf) rethrow;

      await _tentarAutorreparoPermissaoCompartilhado(
        codigoCompartilhado: codigo,
        candidatoCriador: true,
      );

      await aplicarRemocao();
    }

    try {
      await _notificarMembrosDesafioCompartilhado(
        codigoCompartilhado: codigo,
        titulo: isSelf ? 'Participante saiu' : 'Participante removido',
        mensagem: isSelf
            ? '$participanteNome saiu do desafio "$nomeDesafio".'
            : '$participanteNome foi removido do desafio "$nomeDesafio" pelo criador.',
        tipo: 'participante_removido',
        excluirUids: {participanteUidLimpo},
        extras: {
          'codigoCompartilhado': codigo,
          'participanteUid': participanteUidLimpo,
          'participanteNome': participanteNome,
          'isSelf': isSelf,
        },
      );
    } catch (_) {}

    if (!isSelf) {
      try {
        await _notificarUsuarioDesafioCompartilhado(
          uid: participanteUidLimpo,
          titulo: 'Participante removido',
          mensagem: 'Você foi removido do desafio "$nomeDesafio" pelo criador.',
          tipo: 'participante_removido',
          extras: {
            'codigoCompartilhado': codigo,
            'participanteUid': participanteUidLimpo,
          },
        );
      } catch (_) {}
    }

    try {
      final uidCriadorParaLimpeza = _primeiroTextoNaoVazio([
        ownerUidEfetivo,
        _ownerUid,
        _desafioOrigemUid,
      ]).trim();
      if (uidCriadorParaLimpeza.isNotEmpty) {
        await _limparNotificacoesSolicitacaoParticipante(
          criadorUid: uidCriadorParaLimpeza,
          codigoCompartilhado: codigo,
          participanteUid: participanteUidLimpo,
        );
      }
    } catch (_) {}

    if (!isSelf) {
      if (!mounted) return true;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Participante removido.')));
      return true;
    }

    if (!mounted) return true;
    // Fecha apenas o modal atual, sem tentar fechar múltiplas vezes
    Navigator.of(context).maybePop();
    return true;
  }

  Future<void> _abrirPainelParticipantesCompartilhados() async {
    final doc = _desafioDoc;
    if (doc == null) return;

    final snapshot = await doc.get();
    if (!snapshot.exists) return;

    final dados = snapshot.data() ?? <String, dynamic>{};
    final codigoCompartilhado = (dados['codigoCompartilhado'] ?? '').toString();
    if (codigoCompartilhado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este desafio ainda não está compartilhado.'),
        ),
      );
      return;
    }

    final compartilhadoRef = widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigoCompartilhado);
    final compartilhadoSnap = await compartilhadoRef.get();
    if (!compartilhadoSnap.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados do desafio compartilhado não encontrados.'),
        ),
      );
      return;
    }

    final compartilhadoData = compartilhadoSnap.data() ?? <String, dynamic>{};
    final userUid = widget.auth.currentUser?.uid ?? '';
    final ehCriadorNoDesafio = await _usuarioEhCriadorNoDesafioAtual();
    final ownerUidLocal = (dados['ownerUid'] ?? '').toString().trim();
    final origemUidLocal = (dados['desafioOrigemUid'] ?? '').toString().trim();
    var ownerUid = _primeiroTextoNaoVazio([
      compartilhadoData['desafioOrigemUid'],
      compartilhadoData['ownerUid'],
      origemUidLocal,
      ownerUidLocal,
      _desafioOrigemUid,
      _ownerUid,
    ]);
    final origemIdCompartilhado = (compartilhadoData['desafioOrigemId'] ?? '')
        .toString()
        .trim();
    final ownerUidBruto = (compartilhadoData['ownerUid'] ?? '')
        .toString()
        .trim();
    final origemUidBruta = (compartilhadoData['desafioOrigemUid'] ?? '')
        .toString()
        .trim();
    final meuNomeExibicao = userUid.isNotEmpty
        ? (await _obterNomeUsuarioParaExibicao(userUid)).trim()
        : '';
    final meuNomeNormalizado = meuNomeExibicao.toLowerCase();
    final ownerNomeNormalizado = _primeiroTextoNaoVazio([
      compartilhadoData['ownerNome'],
      dados['ownerNome'],
    ]).trim().toLowerCase();

    Future<String> obterStatusParticipacaoAtual() async {
      if (userUid.isEmpty) return '';

      String statusNormalizado(Map<String, dynamic>? data) {
        return (data?['status'] ?? '').toString().trim().toLowerCase();
      }

      try {
        final porId = await compartilhadoRef
            .collection('participantes')
            .doc(userUid)
            .get();
        if (porId.exists) {
          final status = statusNormalizado(porId.data());
          if (status.isNotEmpty) return status;
        }
      } catch (_) {}

      try {
        final porUid = await compartilhadoRef
            .collection('participantes')
            .where('uid', isEqualTo: userUid)
            .limit(1)
            .get();
        if (porUid.docs.isNotEmpty) {
          final status = statusNormalizado(porUid.docs.first.data());
          if (status.isNotEmpty) return status;
        }
      } catch (_) {}

      try {
        final porUidLegado = await compartilhadoRef
            .collection('participantes')
            .where('participanteUid', isEqualTo: userUid)
            .limit(1)
            .get();
        if (porUidLegado.docs.isNotEmpty) {
          final status = statusNormalizado(porUidLegado.docs.first.data());
          if (status.isNotEmpty) return status;
        }
      } catch (_) {}

      return '';
    }

    final statusParticipacaoAtual = await obterStatusParticipacaoAtual();
    final usuarioBloqueadoPorStatusParticipante =
        statusParticipacaoAtual == 'pending' ||
        statusParticipacaoAtual == 'rejected';
    final ownerRemotoDefinido =
        ownerUidBruto.isNotEmpty || origemUidBruta.isNotEmpty;
    final origemLocalReferencia = _primeiroTextoNaoVazio([
      _desafioOrigemId,
      widget.desafioId,
    ]).trim();
    final origemCompativelParaFallback =
        origemIdCompartilhado.isEmpty ||
        (origemLocalReferencia.isNotEmpty &&
            origemIdCompartilhado == origemLocalReferencia);

    final isCriadorPorUidRemoto =
        userUid.isNotEmpty &&
        (userUid == ownerUidBruto || userUid == origemUidBruta);
    final isCriadorPorUidLocal =
        userUid.isNotEmpty &&
        !ownerRemotoDefinido &&
        (userUid == ownerUidLocal ||
            userUid == origemUidLocal ||
            userUid == _ownerUid.trim() ||
            userUid == _desafioOrigemUid.trim());
    final isCriadorPorHeuristicaSegura =
        userUid.isNotEmpty &&
        !ownerRemotoDefinido &&
        ehCriadorNoDesafio &&
        origemCompativelParaFallback &&
        !usuarioBloqueadoPorStatusParticipante;

    var isCriador =
        isCriadorPorUidRemoto ||
        isCriadorPorUidLocal ||
        isCriadorPorHeuristicaSegura;

    if (!isCriador &&
        ehCriadorNoDesafio &&
        userUid.isNotEmpty &&
        !ownerRemotoDefinido &&
        origemCompativelParaFallback &&
        !usuarioBloqueadoPorStatusParticipante) {
      isCriador = true;
      ownerUid = userUid;
    }

    final isCriadorPorNome =
        userUid.isNotEmpty &&
        ownerNomeNormalizado.isNotEmpty &&
        meuNomeNormalizado.isNotEmpty &&
        meuNomeNormalizado != 'participante' &&
        meuNomeNormalizado == ownerNomeNormalizado;

    if (!isCriador &&
        isCriadorPorNome &&
        !ownerRemotoDefinido &&
        origemCompativelParaFallback &&
        !usuarioBloqueadoPorStatusParticipante) {
      isCriador = true;
      ownerUid = userUid;
    }

    if (isCriador && userUid.isNotEmpty) {
      ownerUid = userUid;
      final podeAtualizarCamposCriador =
          (ownerUidBruto.isEmpty || ownerUidBruto == userUid) &&
          (origemUidBruta.isEmpty || origemUidBruta == userUid) &&
          origemCompativelParaFallback;

      if (podeAtualizarCamposCriador &&
          (ownerUidBruto != userUid ||
              origemUidBruta != userUid ||
              origemIdCompartilhado.isEmpty)) {
        try {
          await compartilhadoRef.set({
            'ownerUid': userUid,
            'desafioOrigemUid': userUid,
            if (origemIdCompartilhado.isEmpty)
              'desafioOrigemId': widget.desafioId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }
    }
    final nomeDesafioPainel =
        (compartilhadoData['nome'] ?? dados['nome'] ?? 'Desafio compartilhado')
            .toString()
            .trim();
    var nomeCriador = _primeiroTextoNaoVazio([
      compartilhadoData['ownerNome'],
      dados['ownerNome'],
    ]).trim();
    if (nomeCriador.isEmpty && isCriador && meuNomeExibicao.isNotEmpty) {
      nomeCriador = meuNomeExibicao;
    }
    if (nomeCriador.isEmpty) {
      nomeCriador = await _obterNomeUsuarioParaExibicao(ownerUid);
      if (nomeCriador.isNotEmpty && nomeCriador != 'Participante') {
        await compartilhadoRef.set({
          'ownerNome': nomeCriador,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
    QuerySnapshot<Map<String, dynamic>> participantesSnap;
    try {
      participantesSnap = await compartilhadoRef
          .collection('participantes')
          .get(const GetOptions(source: Source.server));
    } catch (_) {
      participantesSnap = await compartilhadoRef
          .collection('participantes')
          .get();
    }
    final participantesBrutos = participantesSnap.docs.map((doc) {
      final data = doc.data();
      final statusBruto = (data['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final statusNormalizado = statusBruto.isEmpty ? 'accepted' : statusBruto;
      final uidRaw = _primeiroTextoNaoVazio([
        data['uid'],
        data['participanteUid'],
        doc.id,
      ]).trim();
      return <String, dynamic>{
        'uid': uidRaw,
        'docId': doc.id,
        'nome': (data['nome'] ?? '').toString().trim(),
        'email': (data['email'] ?? '').toString().trim(),
        'status': statusNormalizado,
        'updatedAt': data['updatedAt'],
      };
    }).toList();

    int prioridadeStatusConsolidado(String status) {
      switch (status) {
        case 'accepted':
          return 0;
        case 'pending':
          return 1;
        case 'rejected':
          return 2;
        default:
          return 3;
      }
    }

    int ordemStatusLista(String status) {
      switch (status) {
        case 'pending':
          return 0;
        case 'accepted':
          return 1;
        case 'rejected':
          return 2;
        default:
          return 3;
      }
    }

    int timestampParaMillis(dynamic valor) {
      if (valor is Timestamp) return valor.millisecondsSinceEpoch;
      if (valor is DateTime) return valor.millisecondsSinceEpoch;
      return 0;
    }

    bool mesmoParticipante(Map<String, dynamic> a, Map<String, dynamic> b) {
      final uidA = (a['uid'] ?? '').toString().trim();
      final uidB = (b['uid'] ?? '').toString().trim();
      if (uidA.isNotEmpty && uidB.isNotEmpty && uidA == uidB) {
        return true;
      }

      final docIdA = (a['docId'] ?? '').toString().trim();
      final docIdB = (b['docId'] ?? '').toString().trim();
      if (uidA.isNotEmpty && docIdB.isNotEmpty && uidA == docIdB) {
        return true;
      }
      if (uidB.isNotEmpty && docIdA.isNotEmpty && uidB == docIdA) {
        return true;
      }

      final emailA = (a['email'] ?? '').toString().trim().toLowerCase();
      final emailB = (b['email'] ?? '').toString().trim().toLowerCase();
      if (emailA.isNotEmpty && emailB.isNotEmpty && emailA == emailB) {
        return true;
      }

      final nomeA = (a['nome'] ?? '').toString().trim().toLowerCase();
      final nomeB = (b['nome'] ?? '').toString().trim().toLowerCase();
      final identidadeFracaA = uidA.isEmpty && emailA.isEmpty;
      final identidadeFracaB = uidB.isEmpty && emailB.isEmpty;
      return nomeA.isNotEmpty &&
          nomeB.isNotEmpty &&
          nomeA == nomeB &&
          (identidadeFracaA || identidadeFracaB);
    }

    final participantesConsolidados = <Map<String, dynamic>>[];
    for (final participante in participantesBrutos) {
      final indiceExistente = participantesConsolidados.indexWhere(
        (item) => mesmoParticipante(item, participante),
      );

      if (indiceExistente < 0) {
        participantesConsolidados.add(Map<String, dynamic>.from(participante));
        continue;
      }

      final existente = participantesConsolidados[indiceExistente];
      final statusExistente = (existente['status'] ?? '').toString().trim();
      final statusNovo = (participante['status'] ?? '').toString().trim();
      final timestampExistente = timestampParaMillis(existente['updatedAt']);
      final timestampNovo = timestampParaMillis(participante['updatedAt']);

      final deveAtualizarStatus =
          timestampNovo > timestampExistente ||
          (timestampNovo == timestampExistente &&
              prioridadeStatusConsolidado(statusNovo) <
                  prioridadeStatusConsolidado(statusExistente));

      if (deveAtualizarStatus) {
        existente['status'] = statusNovo;
        existente['updatedAt'] = participante['updatedAt'];
      }

      if ((existente['uid'] ?? '').toString().trim().isEmpty &&
          (participante['uid'] ?? '').toString().trim().isNotEmpty) {
        existente['uid'] = participante['uid'];
      }
      if ((existente['nome'] ?? '').toString().trim().isEmpty &&
          (participante['nome'] ?? '').toString().trim().isNotEmpty) {
        existente['nome'] = participante['nome'];
      }
      if ((existente['email'] ?? '').toString().trim().isEmpty &&
          (participante['email'] ?? '').toString().trim().isNotEmpty) {
        existente['email'] = participante['email'];
      }
    }

    if (isCriador) {
      final ownerUidNormalizado = _primeiroTextoNaoVazio([
        ownerUid,
        userUid,
      ]).trim();
      final nomeCriadorNormalizado = nomeCriador.trim().toLowerCase();

      final possuiLinhaCriadorComUid =
          ownerUidNormalizado.isNotEmpty &&
          participantesConsolidados.any((participante) {
            final uid = (participante['uid'] ?? '').toString().trim();
            final docId = (participante['docId'] ?? '').toString().trim();
            return uid == ownerUidNormalizado || docId == ownerUidNormalizado;
          });

      if (possuiLinhaCriadorComUid && nomeCriadorNormalizado.isNotEmpty) {
        participantesConsolidados.removeWhere((participante) {
          final uid = (participante['uid'] ?? '').toString().trim();
          final docId = (participante['docId'] ?? '').toString().trim();
          final nome = (participante['nome'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          final email = (participante['email'] ?? '').toString().trim();

          final pareceCloneCriadorPorNome =
              nome == nomeCriadorNormalizado &&
              uid != ownerUidNormalizado &&
              docId != ownerUidNormalizado &&
              email.isEmpty;

          return pareceCloneCriadorPorNome;
        });
      }
    }

    final participantes = participantesConsolidados.where((participante) {
      if (isCriador) return true;
      final status = (participante['status'] ?? '').toString().trim();
      if (status == 'accepted') return true;
      final uid = (participante['uid'] ?? '').toString().trim();
      final docId = (participante['docId'] ?? '').toString().trim();
      return userUid.isNotEmpty && (uid == userUid || docId == userUid);
    }).toList();

    participantes.sort((a, b) {
      final statusA = (a['status'] ?? '').toString().trim();
      final statusB = (b['status'] ?? '').toString().trim();
      final ordemStatus = ordemStatusLista(
        statusA,
      ).compareTo(ordemStatusLista(statusB));
      if (ordemStatus != 0) return ordemStatus;

      final nomeA = (a['nome'] as String).trim().toLowerCase();
      final nomeB = (b['nome'] as String).trim().toLowerCase();
      return nomeA.compareTo(nomeB);
    });

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.72,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text(
                    'Criador e participantes',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Desafio: $nomeDesafioPainel\nCriador: $nomeCriador',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ),
                if (isCriador)
                  CodigoCompartilhamentoTile(codigo: codigoCompartilhado),
                if (!isCriador)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(
                            sheetContext,
                          ).colorScheme.error,
                        ),
                        onPressed: () async {
                          await _removerParticipanteDoDesafioCompartilhado(
                            codigoCompartilhado: codigoCompartilhado,
                            nomeDesafio: nomeDesafioPainel,
                            ownerUid: ownerUid,
                            participanteUid: userUid,
                            participanteNome:
                                await _obterNomeUsuarioParaExibicao(userUid),
                            isSelf: true,
                          );
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Sair do desafio'),
                      ),
                    ),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: participantes.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Nenhum participante encontrado.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                          itemCount: participantes.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (itemContext, index) {
                            final participante = participantes[index];
                            final participanteUid = (participante['uid'] ?? '')
                                .toString();
                            final participanteDocId =
                                (participante['docId'] ?? '').toString().trim();
                            final participanteUidEfetivo =
                                _primeiroTextoNaoVazio([
                                  participanteUid,
                                  participanteDocId,
                                ]).trim();
                            final nome = (participante['nome'] ?? '')
                                .toString()
                                .trim();
                            final email = (participante['email'] ?? '')
                                .toString()
                                .trim();
                            final status = (participante['status'] ?? '')
                                .toString()
                                .trim();
                            final statusColor = _corStatusParticipante(status);
                            final ownerUidNormalizado = _primeiroTextoNaoVazio([
                              ownerUid,
                              userUid,
                            ]).trim();
                            final participanteEhCriador =
                                (ownerUidNormalizado.isNotEmpty &&
                                    (participanteUid == ownerUidNormalizado ||
                                        participanteDocId ==
                                            ownerUidNormalizado)) ||
                                (nome.isNotEmpty &&
                                    nomeCriador.trim().isNotEmpty &&
                                    nome.toLowerCase() ==
                                        nomeCriador.trim().toLowerCase());
                            final podeAprovar =
                                isCriador &&
                                status == 'pending' &&
                                participanteUidEfetivo.isNotEmpty &&
                                !participanteEhCriador;
                            final podeExcluir =
                                isCriador &&
                                participanteUidEfetivo.isNotEmpty &&
                                participanteUidEfetivo != ownerUidNormalizado &&
                                !participanteEhCriador;
                            final larguraAcoes =
                                (MediaQuery.of(itemContext).size.width * 0.44)
                                    .clamp(140.0, 220.0)
                                    .toDouble();

                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: statusColor.withOpacity(
                                    0.15,
                                  ),
                                  child: Text(
                                    nome.isNotEmpty
                                        ? nome.substring(0, 1).toUpperCase()
                                        : 'P',
                                    style: TextStyle(color: statusColor),
                                  ),
                                ),
                                title: Text(
                                  nome.isNotEmpty ? nome : 'Participante',
                                ),
                                subtitle: Text(
                                  [
                                    if (email.isNotEmpty) email,
                                    if (participanteEhCriador)
                                      'Função: Criador'
                                    else
                                      'Status: ${_rotuloStatusParticipante(status)}',
                                  ].join('\n'),
                                ),
                                isThreeLine:
                                    email.isNotEmpty || participanteEhCriador,
                                trailing: SizedBox(
                                  width: larguraAcoes,
                                  child: Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      if (participanteEhCriador)
                                        Chip(
                                          label: const Text('Criador'),
                                          backgroundColor: Colors.blue
                                              .withOpacity(0.12),
                                          labelStyle: const TextStyle(
                                            color: Colors.blue,
                                          ),
                                        ),
                                      if (!participanteEhCriador)
                                        Chip(
                                          label: Text(
                                            _rotuloStatusParticipante(status),
                                          ),
                                          backgroundColor: statusColor
                                              .withOpacity(0.14),
                                          labelStyle: TextStyle(
                                            color: statusColor,
                                          ),
                                        ),
                                      if (podeAprovar)
                                        IconButton(
                                          tooltip: 'Recusar solicitação',
                                          icon: const Icon(
                                            Icons.cancel_outlined,
                                          ),
                                          color: Theme.of(
                                            sheetContext,
                                          ).colorScheme.error,
                                          onPressed: () async {
                                            try {
                                              await _recusarSolicitacaoParticipante(
                                                codigoCompartilhado:
                                                    codigoCompartilhado,
                                                participanteUid:
                                                    participanteUidEfetivo,
                                                participanteNome:
                                                    nome.isNotEmpty
                                                    ? nome
                                                    : 'Participante',
                                              );
                                              if (!mounted) return;
                                              setSheetState(() {
                                                participantes.removeWhere((
                                                  item,
                                                ) {
                                                  final uidItem =
                                                      (item['uid'] ?? '')
                                                          .toString()
                                                          .trim();
                                                  final docIdItem =
                                                      (item['docId'] ?? '')
                                                          .toString()
                                                          .trim();
                                                  return uidItem ==
                                                          participanteUidEfetivo ||
                                                      docIdItem ==
                                                          participanteUidEfetivo;
                                                });
                                              });
                                            } catch (erro, stack) {
                                              if (kDebugMode) {
                                                debugPrint(
                                                  'Falha ao recusar participante '
                                                  '$participanteUidEfetivo '
                                                  '(docId=$participanteDocId): '
                                                  '$erro',
                                                );
                                                debugPrintStack(
                                                  stackTrace: stack,
                                                );
                                              }
                                              if (!mounted) return;
                                              final detalheErro =
                                                  erro is FirebaseException
                                                  ? (erro.message
                                                                ?.trim()
                                                                .isNotEmpty ==
                                                            true
                                                        ? '${erro.code}: ${erro.message}'
                                                        : erro.code)
                                                  : erro.toString();
                                              await showDialog<void>(
                                                context: sheetContext,
                                                builder: (dialogContext) =>
                                                    AlertDialog(
                                                      title: const Text(
                                                        'Falha ao recusar',
                                                      ),
                                                      content: Text(
                                                        detalheErro,
                                                      ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                dialogContext,
                                                              ),
                                                          child: const Text(
                                                            'OK',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                              );
                                            }
                                          },
                                        ),
                                      if (podeAprovar)
                                        IconButton(
                                          tooltip: 'Aceitar solicitação',
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                          ),
                                          color: Colors.green,
                                          onPressed: () async {
                                            try {
                                              await _aprovarSolicitacaoParticipante(
                                                codigoCompartilhado:
                                                    codigoCompartilhado,
                                                participanteUid:
                                                    participanteUidEfetivo,
                                                participanteNome:
                                                    nome.isNotEmpty
                                                    ? nome
                                                    : 'Participante',
                                                participanteEmail: email,
                                              );
                                              if (!mounted) return;
                                              setSheetState(() {
                                                final item =
                                                    participantes[index];
                                                item['status'] = 'accepted';
                                              });
                                            } catch (erro, stack) {
                                              if (kDebugMode) {
                                                debugPrint(
                                                  'Falha ao aprovar participante '
                                                  '$participanteUidEfetivo '
                                                  '(docId=$participanteDocId): '
                                                  '$erro',
                                                );
                                                debugPrintStack(
                                                  stackTrace: stack,
                                                );
                                              }
                                              if (!mounted) return;
                                              final detalheErro =
                                                  erro is FirebaseException
                                                  ? (erro.message
                                                                ?.trim()
                                                                .isNotEmpty ==
                                                            true
                                                        ? '${erro.code}: ${erro.message}'
                                                        : erro.code)
                                                  : erro.toString();
                                              await showDialog<void>(
                                                context: sheetContext,
                                                builder: (dialogContext) =>
                                                    AlertDialog(
                                                      title: const Text(
                                                        'Falha ao aprovar',
                                                      ),
                                                      content: Text(
                                                        detalheErro,
                                                      ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                dialogContext,
                                                              ),
                                                          child: const Text(
                                                            'OK',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                              );
                                            }
                                          },
                                        ),
                                      if (podeExcluir)
                                        IconButton(
                                          tooltip: 'Excluir do desafio',
                                          icon: const Icon(
                                            Icons.person_remove_alt_1,
                                          ),
                                          color: Theme.of(
                                            sheetContext,
                                          ).colorScheme.error,
                                          onPressed: () async {
                                            final removido =
                                                await _removerParticipanteDoDesafioCompartilhado(
                                                  codigoCompartilhado:
                                                      codigoCompartilhado,
                                                  nomeDesafio:
                                                      nomeDesafioPainel,
                                                  ownerUid: ownerUid,
                                                  participanteUid:
                                                      participanteUidEfetivo,
                                                  participanteNome:
                                                      nome.isNotEmpty
                                                      ? nome
                                                      : 'Participante',
                                                  isSelf: false,
                                                );

                                            if (!removido || !mounted) return;

                                            setSheetState(() {
                                              participantes.removeWhere((item) {
                                                final uidItem =
                                                    (item['uid'] ?? '')
                                                        .toString()
                                                        .trim();
                                                final docIdItem =
                                                    (item['docId'] ?? '')
                                                        .toString()
                                                        .trim();
                                                return uidItem ==
                                                        participanteUidEfetivo ||
                                                    docIdItem ==
                                                        participanteUidEfetivo;
                                              });
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Stream<int> _contadorNotificacoesNaoLidas(String uid) {
    if (uid.isEmpty) {
      return Stream<int>.value(0);
    }
    return _usuarioDocRef(uid)
        .collection('notificacoes')
        .where('lida', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  String _formatarDataNotificacao(dynamic createdAt) {
    if (createdAt is Timestamp) {
      final d = createdAt.toDate();
      String dois(int n) => n.toString().padLeft(2, '0');
      return '${dois(d.day)}/${dois(d.month)}/${d.year} ${dois(d.hour)}:${dois(d.minute)}';
    }
    return '';
  }

  Future<void> _marcarNotificacaoComoLida(
    String uid,
    String notificacaoId,
  ) async {
    await _usuarioDocRef(uid).collection('notificacoes').doc(notificacaoId).set(
      {'lida': true, 'lidaAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> _marcarTodasNotificacoesComoLidas(String uid) async {
    final snapshot = await _usuarioDocRef(
      uid,
    ).collection('notificacoes').where('lida', isEqualTo: false).get();

    if (snapshot.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    for (final doc in snapshot.docs) {
      batch.set(doc.reference, {
        'lida': true,
        'lidaAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> _limparNotificacoesLidas(String uid) async {
    final snapshot = await _usuarioDocRef(
      uid,
    ).collection('notificacoes').where('lida', isEqualTo: true).get();

    if (snapshot.docs.isEmpty) return;

    final batch = widget.firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> _abrirPainelNotificacoes() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    final notificacaoSelecionada =
        await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          isScrollControlled: true,
          builder: (sheetContext) => SafeArea(
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.68,
              child: Column(
                children: [
                  ListTile(
                    title: const Text(
                      'Notificações',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await _limparNotificacoesLidas(user.uid);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Notificações lidas removidas.'),
                          ),
                        );
                      },
                      child: const Text('Limpar'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          await _marcarTodasNotificacoesComoLidas(user.uid);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Notificações marcadas como lidas.',
                              ),
                            ),
                          );
                        },
                        child: const Text('Marcar todas'),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _usuarioDocRef(user.uid)
                          .collection('notificacoes')
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data?.docs ?? const [];
                        if (docs.isEmpty) {
                          return const Center(
                            child: Text('Você não possui notificações.'),
                          );
                        }

                        return ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final doc = docs[index];
                            final data = doc.data();
                            final titulo = (data['titulo'] ?? 'Notificação')
                                .toString();
                            final mensagem = (data['mensagem'] ?? '')
                                .toString();
                            final lida = data['lida'] == true;
                            final dataFmt = _formatarDataNotificacao(
                              data['createdAt'],
                            );

                            return ListTile(
                              onTap: () async {
                                if (!lida) {
                                  await _marcarNotificacaoComoLida(
                                    user.uid,
                                    doc.id,
                                  );
                                }
                                if (!mounted) return;
                                Navigator.of(sheetContext).pop(data);
                              },
                              leading: Icon(
                                lida
                                    ? Icons.mark_email_read_outlined
                                    : Icons.mark_email_unread_outlined,
                              ),
                              title: Text(
                                titulo,
                                style: TextStyle(
                                  fontWeight: lida
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (mensagem.isNotEmpty) Text(mensagem),
                                  if (dataFmt.isNotEmpty)
                                    Text(
                                      dataFmt,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                              trailing: lida
                                  ? null
                                  : Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    if (notificacaoSelecionada != null && mounted) {
      await _abrirDestinoDaNotificacao(notificacaoSelecionada);
    }
  }

  Future<void> _abrirDestinoDaNotificacao(Map<String, dynamic> data) async {
    final titulo = (data['titulo'] ?? '').toString().toLowerCase();
    final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();

    final eNovoParticipante =
        tipo == 'novo_participante' || titulo.contains('novo participante');
    if (eNovoParticipante) {
      final codigoCompartilhado = (data['codigoCompartilhado'] ?? '')
          .toString()
          .trim();
      final participanteUid = (data['participanteUid'] ?? '').toString().trim();
      final participanteNome = (data['participanteNome'] ?? 'Participante')
          .toString();
      final participanteEmail = (data['participanteEmail'] ?? '').toString();

      if (codigoCompartilhado.isEmpty || participanteUid.isEmpty) return;

      final acao = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _SolicitacaoParticipantePage(
            firestore: widget.firestore,
            codigoCompartilhado: codigoCompartilhado,
            participanteUid: participanteUid,
            participanteNomeInicial: participanteNome,
            participanteEmailInicial: participanteEmail,
            mensagemNotificacao: (data['mensagem'] ?? '').toString(),
            onAprovar: (nome) => _aprovarSolicitacaoParticipante(
              codigoCompartilhado: codigoCompartilhado,
              participanteUid: participanteUid,
              participanteNome: nome,
              participanteEmail: participanteEmail,
            ),
            onRecusar: (nome) => _recusarSolicitacaoParticipante(
              codigoCompartilhado: codigoCompartilhado,
              participanteUid: participanteUid,
              participanteNome: nome,
            ),
          ),
        ),
      );

      if (!mounted || acao == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            acao
                ? 'Participante aprovado com sucesso.'
                : 'Solicitação recusada.',
          ),
        ),
      );
      return;
    }

    const tiposQueAtualizam = <String>{
      'solicitacao_aprovada',
      'solicitacao_recusada',
      'entrada_direta_confirmada',
      'participante_removido',
      'desafio_excluido',
      'desafio_atualizado',
      'deposito_concluido',
      'saque_realizado',
      'desafio_compartilhado',
    };

    if (tiposQueAtualizam.contains(tipo)) {
      await carregarDados(mostrarCarregando: false);
    }
  }

  String _formatarDataHora(DateTime d) {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(d.day)}/${dois(d.month)}/${d.year} ${dois(d.hour)}:${dois(d.minute)}:${dois(d.second)}';
  }

  Future<void> _processarConquistasENotificar() async {
    final novas = obterAchievementsConcluidos()
        .where((a) => !_achievementsDesbloqueados.contains(a.id))
        .toList();

    if (novas.isEmpty) return;
    for (final conquista in novas) {
      _achievementsDesbloqueados.add(conquista.id);
      await enviarNotificacao(
        'Conquista desbloqueada ${conquista.icon}',
        conquista.title,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Você desbloqueou ${novas.length} conquista(s)!')),
    );
  }

  String _gerarCodigoCompartilhamento() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(
      6,
      (_) => caracteres[random.nextInt(caracteres.length)],
    ).join();
  }

  String _gerarChaveEntradaDireta() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(
      4,
      (_) => caracteres[random.nextInt(caracteres.length)],
    ).join();
  }

  Future<void> _editarDesafioAtual() async {
    final podeEditar = await _confirmarSenhaParaEdicaoDesafioCompartilhado();
    if (!podeEditar) {
      return;
    }

    final nomeController = TextEditingController(text: nomeDesafio);
    final quantidadeController = TextEditingController(
      text: quantidadeDepositos.toString(),
    );
    final senhaController = TextEditingController(text: _senhaSaque);
    final bloquearCamposBasicos = _isPadrao;
    var usarBanco = _temBancoSelecionado;
    var bancoAtual = _bancoSelecionado ?? kBankOptions.first;

    // Removido: bool resetar = false;

    final dados = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Editar desafio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (bloquearCamposBasicos) ...[
                  const Text(
                    'No desafio principal, nome e quantidade de depósitos não podem ser alterados.',
                  ),
                  const SizedBox(height: 12),
                ],
                if (_codigoIdentificacaoExibido.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.blueGrey.withOpacity(0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.badge_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ID do desafio',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                _codigoIdentificacaoExibido,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copiar ID',
                          icon: const Icon(Icons.copy),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _codigoIdentificacaoExibido),
                            );
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ID do desafio copiado.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: nomeController,
                  readOnly: bloquearCamposBasicos,
                  decoration: const InputDecoration(
                    labelText: 'Nome do desafio',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantidadeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  readOnly: bloquearCamposBasicos,
                  decoration: const InputDecoration(
                    labelText: 'Quantidade de depósitos',
                  ),
                ),
                const SizedBox(height: 12),
                _PasswordField(
                  controller: senhaController,
                  labelText: 'Senha de saque',
                ),
                const SizedBox(height: 16),
                _secaoBancoEdicao(
                  context: context,
                  usarBanco: usarBanco,
                  bancoAtual: bancoAtual,
                  onUsarBancoChanged: (value) {
                    setState(() {
                      usarBanco = value;
                    });
                  },
                  onBancoChanged: (value) {
                    setState(() {
                      bancoAtual = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.restart_alt),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final confirmar = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Confirmar reset'),
                        content: const Text('Deseja redefinir desafio?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Resetar'),
                          ),
                        ],
                      ),
                    );
                    if (confirmar == true) {
                      Navigator.pop(context, {
                        'nome': nomeController.text,
                        'quantidade': quantidadeController.text,
                        'senha': senhaController.text,
                        'resetar': true,
                        'usarBanco': usarBanco,
                      });
                    }
                  },
                  label: const Text('Resetar desafio'),
                ),
                if (!bloquearCamposBasicos) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.delete),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      Navigator.pop(context);
                      await _excluirOuSairDoDesafioAtual();
                    },
                    label: const Text('Excluir desafio'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, {
                'nome': nomeController.text,
                'quantidade': quantidadeController.text,
                'senha': senhaController.text,
                'resetar': false,
                'usarBanco': usarBanco,
              }),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (dados == null) return;

    final nome = bloquearCamposBasicos
        ? nomeDesafio
        : (dados['nome'] ?? '').trim();
    final quantidade = bloquearCamposBasicos
        ? quantidadeDepositos
        : int.tryParse((dados['quantidade'] ?? '').trim()) ?? 0;
    final novaSenha = (dados['senha'] ?? '').trim();
    final resetar = dados['resetar'] == true;
    final bancoFinal = (dados['usarBanco'] ?? usarBanco) == true
        ? bancoAtual
        : null;
    final bancoFields = _camposBancoParaSalvar(bancoFinal);
    final marcados = depositos.where((d) => d).length;

    // Converte os dados do banco para strings para garantir a persistência
    final bancoIdStr = bancoFields['bancoId']?.toString() ?? '';
    final bancoNomeStr =
        bancoFields['bancoNome']?.toString() ?? kSemInstituicaoBancaria;
    final bancoLogoUrlStr = bancoFields['bancoLogoUrl']?.toString() ?? '';
    final bancoAppUriStr = bancoFields['bancoAppUri']?.toString() ?? '';
    final bancoFallbackUrlStr =
        bancoFields['bancoFallbackUrl']?.toString() ?? '';

    final bancoFieldsFinal = {
      'bancoId': bancoIdStr,
      'bancoNome': bancoNomeStr,
      'bancoLogoUrl': bancoLogoUrlStr,
      'bancoAppUri': bancoAppUriStr,
      'bancoFallbackUrl': bancoFallbackUrlStr,
    };

    final camposAlterados = <String>[];

    if (bancoIdStr != _bancoId ||
        bancoNomeStr != _bancoNome ||
        bancoLogoUrlStr != _bancoLogoUrl ||
        bancoAppUriStr != _bancoAppUri ||
        bancoFallbackUrlStr != _bancoFallbackUrl) {
      camposAlterados.add('instituição bancária');
    }
    if (resetar) camposAlterados.add('depósitos reiniciados');

    if (!bloquearCamposBasicos) {
      if (nome.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe um nome para o desafio.')),
        );
        return;
      }

      if (quantidade <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informe uma quantidade válida de depósitos.'),
          ),
        );
        return;
      }
    }

    if (!resetar && quantidade < marcados) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'A nova quantidade deve ser >= ao total já marcado ($marcados).',
          ),
        ),
      );
      return;
    }

    if (novaSenha.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe uma senha de saque.')),
      );
      return;
    }

    // Se resetar, zera todos os depósitos
    final novaLista = List<bool>.filled(quantidade, false);
    if (!resetar) {
      for (var i = 0; i < min(depositos.length, quantidade); i++) {
        novaLista[i] = depositos[i];
      }
    }

    final doc = _desafioDoc;
    if (doc == null) return;
    final dadosAtuais = (await doc.get()).data() ?? <String, dynamic>{};
    var codigoCompartilhado = _primeiroTextoNaoVazio([
      dadosAtuais['codigoCompartilhado'],
      _codigoCompartilhado,
    ]).trim();

    // Se reseta desafio padrão, limpa compartilhamento
    if (resetar && _isPadrao) {
      codigoCompartilhado = '';
    }
    final codigoIdentificacaoParaSalvar = _primeiroTextoNaoVazio([
      dadosAtuais['codigoIdentificacao'],
      _codigoIdentificacao,
      dadosAtuais['desafioOrigemId'],
      _desafioOrigemId,
      codigoCompartilhado,
      widget.desafioId,
    ]).trim();

    if (codigoIdentificacaoParaSalvar.isNotEmpty) {
      _codigoIdentificacao = codigoIdentificacaoParaSalvar;
    }

    try {
      await doc.set({
        'nome': nome,
        'quantidadeDepositos': quantidade,
        'listaDepositos': novaLista,
        'total': novaLista.where((d) => d).length,
        'excedenteCentavos': resetar ? 0 : excedenteCentavos,
        'senhaSaque': novaSenha,
        if (codigoIdentificacaoParaSalvar.isNotEmpty)
          'codigoIdentificacao': codigoIdentificacaoParaSalvar,
        'desafioCompartilhado':
            _temDesafioCompartilhado || codigoCompartilhado.isNotEmpty,
        if (codigoCompartilhado.isNotEmpty)
          'codigoCompartilhado': codigoCompartilhado
        else if (resetar && _isPadrao)
          'codigoCompartilhado': FieldValue.delete(),
        if (resetar) 'resetAt': FieldValue.serverTimestamp(),
        ...bancoFieldsFinal,
      }, SetOptions(merge: true));

      if (codigoCompartilhado.isNotEmpty) {
        final compartilhadoRef = widget.firestore
            .collection('desafios_compartilhados')
            .doc(codigoCompartilhado);

        final ownerUidParaSalvar = _primeiroTextoNaoVazio([
          _ownerUid,
          dadosAtuais['ownerUid'],
          dadosAtuais['desafioOrigemUid'],
          widget.auth.currentUser?.uid,
        ]).trim();
        final origemUidParaSalvar = _primeiroTextoNaoVazio([
          dadosAtuais['desafioOrigemUid'],
          _desafioOrigemUid,
          ownerUidParaSalvar,
        ]).trim();
        final origemIdParaSalvar = _primeiroTextoNaoVazio([
          dadosAtuais['desafioOrigemId'],
          _desafioOrigemId,
          widget.desafioId,
        ]).trim();

        Future<void> salvarNoCompartilhado({
          required bool incluirCamposCriador,
        }) {
          return compartilhadoRef.set({
            'nome': nome,
            'quantidadeDepositos': quantidade,
            'listaDepositos': novaLista,
            'total': novaLista.where((d) => d).length,
            'excedenteCentavos': resetar ? 0 : excedenteCentavos,
            'senhaSaque': novaSenha,
            if (codigoIdentificacaoParaSalvar.isNotEmpty)
              'codigoIdentificacao': codigoIdentificacaoParaSalvar,
            if (incluirCamposCriador && ownerUidParaSalvar.isNotEmpty)
              'ownerUid': ownerUidParaSalvar,
            if (incluirCamposCriador && origemUidParaSalvar.isNotEmpty)
              'desafioOrigemUid': origemUidParaSalvar,
            if (incluirCamposCriador && origemIdParaSalvar.isNotEmpty)
              'desafioOrigemId': origemIdParaSalvar,
            if (resetar) 'resetAt': FieldValue.serverTimestamp(),
            ...bancoFieldsFinal,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        final ehCriadorNoDesafio = await _usuarioEhCriadorNoDesafioAtual();
        try {
          await salvarNoCompartilhado(incluirCamposCriador: ehCriadorNoDesafio);
        } on FirebaseException catch (e) {
          if (e.code != 'permission-denied') rethrow;

          final candidatoCriador =
              ehCriadorNoDesafio ||
              (_desafioOrigemId.isNotEmpty &&
                  _desafioOrigemId == widget.desafioId);
          await _tentarAutorreparoPermissaoCompartilhado(
            codigoCompartilhado: codigoCompartilhado,
            candidatoCriador: candidatoCriador,
          );

          final ehCriadorAtualizado = await _usuarioEhCriadorNoDesafioAtual();
          await salvarNoCompartilhado(
            incluirCamposCriador: ehCriadorAtualizado,
          );
        }
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final mensagem = e.code == 'permission-denied'
          ? 'Não foi possível resetar/salvar no desafio compartilhado por falta de permissão.'
          : 'Não foi possível salvar as alterações do desafio.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagem)));
      return;
    }

    if (resetar) {
      try {
        await _limparSubcolecao(doc.collection('historico_depositos'));
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      nomeDesafio = nome;
      quantidadeDepositos = quantidade;
      totalValorPossivel =
          (quantidadeDepositos * (quantidadeDepositos + 1)) ~/ 2;
      depositos = novaLista;
      total = novaLista.where((d) => d).length;
      excedenteCentavos = resetar ? 0 : excedenteCentavos;
      _senhaSaque = novaSenha;
      _bancoId = bancoIdStr;
      _bancoNome = bancoNomeStr;
      _bancoLogoUrl = bancoLogoUrlStr;
      _bancoAppUri = bancoAppUriStr;
      _bancoFallbackUrl = bancoFallbackUrlStr;
      if (resetar) {
        historicoSaques.clear();
        _achievementsDesbloqueados.clear();
      }
      atualizarTotal();
    });

    if (camposAlterados.isNotEmpty && codigoCompartilhado.isNotEmpty) {
      await _notificarMembrosDesafioCompartilhado(
        codigoCompartilhado: codigoCompartilhado,
        titulo: resetar ? 'Desafio resetado' : 'Desafio atualizado',
        mensagem: resetar
            ? 'O desafio "$nome" foi resetado. Depósitos, progresso, histórico e conquistas foram reiniciados.'
            : 'O desafio "$nome" foi atualizado: ${camposAlterados.join(', ')}.',
        tipo: 'desafio_atualizado',
        extras: {
          'codigoCompartilhado': codigoCompartilhado,
          'camposAlterados': camposAlterados,
          'resetado': resetar,
        },
      );
    }
  }

  Future<void> _alterarSenhaSaqueNoDesafioAtual() async {
    final ehCriador = await _usuarioEhCriadorNoDesafioAtual();
    if (_temDesafioCompartilhado && !ehCriador) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quem ingressa no desafio não pode alterar a senha de saque.',
          ),
        ),
      );
      return;
    }

    final novaSenha = await _pedirSenhaSaque(
      titulo: 'Alterar senha de saque',
      acao: 'Salvar',
    );
    if (novaSenha == null) return;

    await _salvarSenhaSaque(novaSenha);

    final doc = _desafioDoc;
    final snapshot = await doc?.get();
    final data = snapshot?.data() ?? <String, dynamic>{};
    final codigo = (data['codigoCompartilhado'] ?? '').toString();

    if (codigo.isNotEmpty) {
      await widget.firestore
          .collection('desafios_compartilhados')
          .doc(codigo)
          .set({
            'senhaSaque': novaSenha,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    }

    if (codigo.isNotEmpty) {
      await _notificarAtualizacaoDesafioCompartilhado(
        codigoCompartilhado: codigo,
        nomeDesafio: nomeDesafio,
        camposAlterados: ['senha de saque'],
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Senha de saque atualizada com sucesso.')),
    );
  }

  Future<void> _compartilharDesafioAtual() async {
    final user = widget.auth.currentUser;
    if (user == null) return;

    if (_isPadrao) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O desafio principal não possui compartilhamento.'),
        ),
      );
      return;
    }

    if (_temDesafioCompartilhado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quem ingressa no desafio não pode compartilhá-lo novamente.',
          ),
        ),
      );
      return;
    }

    if (!_desafioPodeSerCompartilhado(
      isPadrao: _isPadrao,
      desafioCompartilhado: _temDesafioCompartilhado,
      ownerUid: _ownerUid,
      desafioOrigemUid: _desafioOrigemUid,
      userUid: user.uid,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Somente desafios criados por você podem ser compartilhados.',
          ),
        ),
      );
      return;
    }

    if (_senhaSaque.isEmpty) {
      final senhaInformada = await _pedirSenhaSaque(
        titulo: 'Defina a senha de saque antes de compartilhar',
        acao: 'Salvar',
      );
      if (senhaInformada == null) return;
      await _salvarSenhaSaque(senhaInformada);
    }

    final doc = _desafioDoc;
    if (doc == null) return;
    final snap = await doc.get();
    final data = snap.data() ?? <String, dynamic>{};

    var codigo = (data['codigoCompartilhado'] ?? '').toString();
    if (codigo.isEmpty) {
      codigo = _gerarCodigoCompartilhamento();
    }
    var chaveEntradaDireta = (data['entradaDiretaCodigo'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    if (chaveEntradaDireta.isEmpty) {
      chaveEntradaDireta = _gerarChaveEntradaDireta();
    }

    final ownerNome = await _obterNomeUsuarioParaExibicao(user.uid);

    final uidAtual = user.uid;

    await doc.set({
      'codigoCompartilhado': codigo,
      'entradaDiretaCodigo': chaveEntradaDireta,
      'compartilhadoAt': FieldValue.serverTimestamp(),
      'desafioCompartilhado': true,
      'ownerUid': uidAtual,
      'desafioOrigemId': widget.desafioId,
      'desafioOrigemUid': uidAtual,
      'statusParticipante': 'accepted',
      'senhaSaque': _senhaSaque,
      'bancoId': _bancoId,
      'bancoNome': _bancoNome,
      'bancoLogoUrl': _bancoLogoUrl,
      'bancoAppUri': _bancoAppUri,
      'bancoFallbackUrl': _bancoFallbackUrl,
    }, SetOptions(merge: true));

    await widget.firestore
        .collection('desafios_compartilhados')
        .doc(codigo)
        .set({
          'codigo': codigo,
          'ownerUid': widget.auth.currentUser?.uid ?? '',
          'ownerNome': ownerNome,
          'desafioOrigemId': widget.desafioId,
          'desafioOrigemUid': widget.auth.currentUser?.uid ?? '',
          'nome': nomeDesafio,
          'quantidadeDepositos': quantidadeDepositos,
          'entradaDiretaCodigo': chaveEntradaDireta,
          'senhaSaque': _senhaSaque,
          'bancoId': _bancoId,
          'bancoNome': _bancoNome,
          'bancoLogoUrl': _bancoLogoUrl,
          'bancoAppUri': _bancoAppUri,
          'bancoFallbackUrl': _bancoFallbackUrl,
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    if (mounted) {
      setState(() {
        _codigoCompartilhado = codigo;
        _desafioCompartilhado = true;
        _ownerUid = uidAtual;
        _desafioOrigemUid = uidAtual;
        _desafioOrigemId = widget.desafioId;
        _statusParticipante = 'accepted';
      });
    }

    final currentUser = widget.auth.currentUser;
    if (currentUser != null) {
      await _notificarUsuarioDesafioCompartilhado(
        uid: currentUser.uid,
        titulo: 'Desafio compartilhado',
        mensagem: 'Você compartilhou "$nomeDesafio" com o código $codigo.',
        tipo: 'desafio_compartilhado',
        extras: {'codigoCompartilhado': codigo},
      );
    }

    if (!mounted) return;
    final acao = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Código gerado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Compartilhe este código com quem vai ingressar:'),
            const SizedBox(height: 12),
            SelectableText(
              codigo,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text('Entrada direta (opcional, sem aprovação):'),
            const SizedBox(height: 6),
            SelectableText(
              chaveEntradaDireta,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'A senha de saque deve ser compartilhada pelo criador do desafio.',
            ),
          ],
        ),
        actions: [
          // Botão de alterar senha de saque removido
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );

    if (acao == 'senha') {
      await _alterarSenhaSaqueNoDesafioAtual();
    }
  }

  Future<void> _excluirOuSairDoDesafioAtual() async {
    final doc = _desafioDoc;
    if (doc == null) return;
    final user = widget.auth.currentUser;
    final userUid = user?.uid ?? '';

    if (_temDesafioCompartilhado) {
      final dadosAtuais = (await doc.get()).data() ?? <String, dynamic>{};
      final codigoCompartilhado =
          await _resolverCodigoCompartilhadoDesafioAtual(
            dadosLocais: dadosAtuais,
          );
      final ownerUid = _primeiroTextoNaoVazio([
        dadosAtuais['desafioOrigemUid'],
        dadosAtuais['ownerUid'],
        _desafioOrigemUid,
        _ownerUid,
        userUid,
      ]).trim();
      final isCreator = ownerUid.isNotEmpty && ownerUid == userUid;

      final confirmar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(isCreator ? 'Excluir desafio' : 'Sair do desafio'),
          content: Text(
            isCreator
                ? 'Deseja excluir o desafio "$nomeDesafio" para todos os participantes?'
                : 'Deseja sair do desafio "$nomeDesafio"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(isCreator ? 'Excluir' : 'Sair'),
            ),
          ],
        ),
      );

      if (confirmar != true) return;

      if (isCreator && codigoCompartilhado.isNotEmpty) {
        try {
          await _notificarParticipantesExclusaoDesafioCompartilhadoAtual(
            ownerUid: ownerUid,
            codigoCompartilhado: codigoCompartilhado,
            nomeDesafio: nomeDesafio,
          );
        } catch (erro) {
          if (kDebugMode) {
            debugPrint(
              'Falha ao excluir desafio compartilhado para participantes: $erro',
            );
          }
        }
      } else if (codigoCompartilhado.isNotEmpty && userUid.isNotEmpty) {
        final participantesRef = widget.firestore
            .collection('desafios_compartilhados')
            .doc(codigoCompartilhado)
            .collection('participantes');
        try {
          final participantesPorUid = await participantesRef
              .where('uid', isEqualTo: userUid)
              .get();
          final participantesPorUidLegado = await participantesRef
              .where('participanteUid', isEqualTo: userUid)
              .get();

          final referenciasParticipante =
              <DocumentReference<Map<String, dynamic>>>{
                participantesRef.doc(userUid),
                ...participantesPorUid.docs.map((doc) => doc.reference),
                ...participantesPorUidLegado.docs.map((doc) => doc.reference),
              };

          for (final participanteRef in referenciasParticipante) {
            await participanteRef.delete();
          }
        } catch (erro) {
          if (kDebugMode) {
            debugPrint(
              'Falha ao remover participante do desafio compartilhado: $erro',
            );
          }
        }
      }

      try {
        await doc.delete();
      } on FirebaseException catch (e) {
        if (!mounted) return;
        final mensagem = e.code == 'permission-denied'
            ? 'Não foi possível sair/excluir o desafio por falta de permissão.'
            : 'Não foi possível sair/excluir o desafio agora. Tente novamente.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagem)));
        return;
      }
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }

    if (_isPadrao) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O desafio principal não pode ser excluído.'),
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir desafio'),
        content: Text('Deseja excluir o desafio "$nomeDesafio"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final dadosAtuais = (await doc.get()).data() ?? <String, dynamic>{};
    final codigoCompartilhado = (dadosAtuais['codigoCompartilhado'] ?? '')
        .toString();
    final ownerUid = _primeiroTextoNaoVazio([
      dadosAtuais['desafioOrigemUid'],
      dadosAtuais['ownerUid'],
      userUid,
    ]);

    if (codigoCompartilhado.isNotEmpty && ownerUid == userUid) {
      try {
        await _notificarParticipantesExclusaoDesafioCompartilhadoAtual(
          ownerUid: ownerUid,
          codigoCompartilhado: codigoCompartilhado,
          nomeDesafio: nomeDesafio,
        );
      } catch (erro) {
        if (kDebugMode) {
          debugPrint(
            'Falha ao notificar participantes sobre exclusão do desafio: $erro',
          );
        }
      }
    }

    try {
      await doc.delete();
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final mensagem = e.code == 'permission-denied'
          ? 'Não foi possível excluir o desafio por falta de permissão.'
          : 'Não foi possível excluir o desafio agora. Tente novamente.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagem)));
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> saqueEmergencia() async {
    final senhaValida = await _confirmarSenhaParaSaque();
    if (!senhaValida) return;

    await carregarDados();
    var saldoDisponivelCentavos = calcularValorEstimadoCentavos();
    if (saldoDisponivelCentavos <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sem saldo disponível para saque.')),
      );
      return;
    }

    final valorController = TextEditingController();
    final valorInformado = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Saque de emergência'),
        content: TextField(
          controller: valorController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [CurrencyPtBrInputFormatter()],
          decoration: InputDecoration(
            labelText: 'Valor para saque',
            hintText: 'Ex.: 0,50',
            helperText:
                'Saldo disponível: ${formatarMoedaCentavos(saldoDisponivelCentavos)} | Cofre: ${formatarMoedaCentavos(saldoDisponivelCentavos)}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, valorController.text),
            child: const Text('Sacar'),
          ),
        ],
      ),
    );

    final entrada = valorInformado?.trim() ?? '';
    if (entrada.isEmpty) return;

    final valorSaqueCentavos = parseValorParaCentavos(entrada);
    if (valorSaqueCentavos == null || valorSaqueCentavos <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor válido para saque.')),
      );
      return;
    }

    await carregarDados();
    saldoDisponivelCentavos = calcularValorEstimadoCentavos();

    if (valorSaqueCentavos > saldoDisponivelCentavos) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saque indisponível: valor solicitado (${formatarMoedaCentavos(valorSaqueCentavos)}) é maior que o saldo disponível (${formatarMoedaCentavos(saldoDisponivelCentavos)}).',
          ),
        ),
      );
      return;
    }

    // Saques com centavos devem priorizar desmarcar índices equivalentes.
    if (valorSaqueCentavos % 100 != 0) {
      final totalAntesSaqueCentavos = calcularValorEstimadoCentavos();
      final selecaoIndices = _selecionarIndicesParaSaqueCentavos(
        valorSaqueCentavos,
      );
      late final List<int> indicesDesmarcar;

      // Fallback: se não houver índices compatíveis, permite saque apenas do excedente.
      if (selecaoIndices == null || selecaoIndices.isEmpty) {
        if (valorSaqueCentavos <= excedenteCentavos) {
          indicesDesmarcar = <int>[];
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Não foi possível selecionar índices para completar o saque de ${formatarMoedaCentavos(valorSaqueCentavos)}.',
              ),
            ),
          );
          return;
        }
      } else {
        indicesDesmarcar = selecaoIndices;
      }

      if (!mounted) return;
      final confirmarSaqueCentavos = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('⚠️ Confirmar Saque'),
          content: Text(
            'Tem certeza que deseja sacar ${formatarMoedaCentavos(valorSaqueCentavos)} do cofre?\n\n'
            '${indicesDesmarcar.isEmpty ? "Índices a desmarcar: nenhum" : "Índices a desmarcar: ${indicesDesmarcar.map((i) => i + 1).join(', ')}"}\n\n'
            'Esta ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Confirmar Saque'),
            ),
          ],
        ),
      );

      if (confirmarSaqueCentavos != true) return;

      await carregarDados();
      final depositosAntesSaque = List<bool>.from(depositos);

      final resultadoCentavos = ResultadoSaque(
        valorSacadoReais: valorSaqueCentavos ~/ 100,
        indicesDesmarcados: indicesDesmarcar,
        totalDesmarcado: indicesDesmarcar.fold<int>(
          0,
          (soma, idx) => soma + (idx + 1),
        ),
        mostrarExcedente: false,
        descricaoExcedente: '',
      );

      setState(() {
        for (final idx in indicesDesmarcar) {
          depositos[idx] = false;
        }

        final alvoTotalCentavos = max(
          0,
          totalAntesSaqueCentavos - valorSaqueCentavos,
        );
        var somaIndicesCentavos = 0;
        for (var i = 0; i < depositos.length; i++) {
          if (depositos[i]) somaIndicesCentavos += (i + 1) * 100;
        }
        excedenteCentavos = max(0, alvoTotalCentavos - somaIndicesCentavos);
        atualizarTotal();
      });
      await salvarDados(
        forcarSobrescritaCompartilhada: true,
        listaDepositosAntesDaMutacao: depositosAntesSaque,
      );
      await carregarDados(mostrarCarregando: false);

      final totalDepoisSaqueCentavos = calcularValorEstimadoCentavos();
      if (totalDepoisSaqueCentavos >= totalAntesSaqueCentavos) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível persistir o saque no desafio compartilhado. Tente novamente.',
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (indicesDesmarcar.isEmpty)
                ? 'Saque de ${formatarMoedaCentavos(valorSaqueCentavos)} realizado com sucesso.'
                : 'Saque de ${formatarMoedaCentavos(valorSaqueCentavos)} realizado. Índices desmarcados: ${indicesDesmarcar.map((i) => i + 1).join(', ')}.',
          ),
        ),
      );

      await enviarNotificacao(
        'Saque de emergência realizado',
        'Você sacou ${formatarMoedaCentavos(valorSaqueCentavos)}',
      );

      try {
        await _registrarNotificacaoSaque(
          valorSaqueCentavos: valorSaqueCentavos,
          resultado: resultadoCentavos,
        );
      } catch (_) {
        // Não interrompe o fluxo se falhar ao registrar notificação.
      }
      return;
    }

    final valorSaque = valorSaqueCentavos ~/ 100;

    final podeSacarSemDesmarcar =
        _cofreSuperiorASomaTodosIndices() &&
        valorSaqueCentavos <= excedenteCentavos;

    // Executar a neRoulógica de saque (ou manter índices quando regra especial for atendida).
    final resultado = podeSacarSemDesmarcar
        ? ResultadoSaque(
            valorSacadoReais: valorSaque,
            indicesDesmarcados: const <int>[],
            totalDesmarcado: 0,
            mostrarExcedente: true,
            descricaoExcedente: formatarMoedaCentavos(
              excedenteCentavos - valorSaqueCentavos,
            ),
          )
        : executarSaqueComNovaLogica(valorSaque);

    // Confirmação robusta antes de realizar o saque
    if (!mounted) return;
    final confirmarSaque = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('⚠️ Confirmar Saque'),
        content: Text(
          'Tem certeza que deseja sacar ${formatarMoedaCentavos(valorSaqueCentavos)}?\n\n'
          '${resultado.indicesDesmarcados.isEmpty ? "Índices a desmarcar: nenhum" : "Índices a desmarcar: ${resultado.indicesDesmarcados.map((i) => i + 1).join(', ')}"}\n\n'
          'Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Confirmar Saque'),
          ),
        ],
      ),
    );

    if (confirmarSaque != true) return;

    await carregarDados();
    final depositosAntesSaque = List<bool>.from(depositos);

    final totalAntesSaqueCentavos = calcularValorEstimadoCentavos();

    setState(() {
      // Desmarcar os índices indicados
      for (final idx in resultado.indicesDesmarcados) {
        depositos[idx] = false;
      }

      // Recalcula o cofre para garantir redução exata do valor sacado.
      final alvoTotalCentavos = max(
        0,
        totalAntesSaqueCentavos - valorSaqueCentavos,
      );
      var somaIndicesCentavos = 0;
      for (var i = 0; i < depositos.length; i++) {
        if (depositos[i]) somaIndicesCentavos += (i + 1) * 100;
      }
      excedenteCentavos = max(0, alvoTotalCentavos - somaIndicesCentavos);

      atualizarTotal();
    });
    await salvarDados(
      forcarSobrescritaCompartilhada: true,
      listaDepositosAntesDaMutacao: depositosAntesSaque,
    );
    await carregarDados(mostrarCarregando: false);

    final totalDepoisSaqueCentavos = calcularValorEstimadoCentavos();
    if (totalDepoisSaqueCentavos >= totalAntesSaqueCentavos) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível persistir o saque no desafio compartilhado. Tente novamente.',
          ),
        ),
      );
      return;
    }

    // Adicionar ao histórico de saques
    final novoSaque = SaqueHistorico(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      valor: valorSaque,
      indicesDesmarcados: resultado.indicesDesmarcados,
      dataHora: DateTime.now(),
      desafioId: widget.desafioId,
    );
    historicoSaques.add(novoSaque);

    // Mostra o popup melhorado com data/hora
    await mostrarPopupSaqueComData(resultado);

    // Enviar notificação
    await enviarNotificacao(
      'Saque de emergência realizado',
      'Você sacou ${formatarMoedaCentavos(valorSaqueCentavos)}',
    );

    try {
      await _registrarNotificacaoSaque(
        valorSaqueCentavos: valorSaqueCentavos,
        resultado: resultado,
      );
    } catch (_) {
      // Não interrompe o fluxo se falhar ao registrar notificação.
    }
  }

  Future<void> sair() async {
    final user = widget.auth.currentUser;
    final prefs = await SharedPreferences.getInstance();

    if (user != null && user.isAnonymous) {
      try {
        await prefs.setBool(kAnonSoftLogoutKey, true);
      } catch (_) {}
      try {
        await prefs.remove(kTempLoginTimestamp);
        await prefs.remove(kTempLoginExpiresAt);
        await prefs.remove(kTempLoginTrustedNow);
        await prefs.remove(kTempLoginTrustedDeviceNow);
        await prefs.remove(kTempLoginEmProgressoKey);
      } catch (_) {}

      try {
        await _salvarBackupDadosAnonimosDoDispositivo(
          auth: widget.auth,
          firestore: widget.firestore,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {}
      try {
        await _aguardarPersistenciaBackup(
          widget.firestore,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {}
    } else {
      try {
        await prefs.remove(kAnonSoftLogoutKey);
      } catch (_) {}
    }

    try {
      await _definirPerfilTesteAtivo(false);
    } catch (_) {}

    try {
      await widget.auth.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final valorEstimadoCentavos = calcularValorEstimadoCentavos();
    final progressoDepositos = depositos.where((d) => d).length;
    final percent = quantidadeDepositos > 0
        ? progressoDepositos / quantidadeDepositos
        : 0.0;
    final percentualMonetario = obterPercentualConclusao();
    final valorRestante = obterValorRestante();
    final conquistasConcluidas = obterAchievementsConcluidos();
    final projecaoAtual = simularRendimento(
      _tipoRendimentoSelecionado,
      _mesesRendimento.round(),
    );
    final bancoSelecionado = _bancoSelecionado;
    final corBotaoDeposito =
        bancoSelecionado?.accentColor ?? Theme.of(context).colorScheme.primary;
    final corTextoBanco =
        ThemeData.estimateBrightnessForColor(corBotaoDeposito) ==
            Brightness.dark
        ? Colors.white
        : Colors.black;
    final rotuloDeposito = bancoSelecionado == null
        ? 'Depósito manual'
        : 'Depósito';

    final user = widget.auth.currentUser;
    final podeGerenciarDesafio = _usuarioEhCriador(user);
    final podeCompartilharDesafioAtual =
        user != null &&
        _desafioPodeSerCompartilhado(
          isPadrao: _isPadrao,
          desafioCompartilhado: _temDesafioCompartilhado,
          ownerUid: _ownerUid,
          desafioOrigemUid: _desafioOrigemUid,
          userUid: user.uid,
        );
    final podeUsarAcoesCompartilhadas =
        _temDesafioCompartilhado && !podeGerenciarDesafio;
    return Scaffold(
      appBar: AppBar(
        title: Text(nomeDesafio),
        actions: [
          if (user != null)
            StreamBuilder<int>(
              stream: _contadorNotificacoesNaoLidas(user.uid),
              builder: (context, snapshot) {
                final naoLidas = snapshot.data ?? 0;
                return IconButton(
                  tooltip: 'Notificações',
                  onPressed: _abrirPainelNotificacoes,
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_outlined),
                      if (naoLidas > 0)
                        Positioned(
                          right: -6,
                          top: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 16,
                            ),
                            child: Text(
                              naoLidas > 99 ? '99+' : naoLidas.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            )
          else
            IconButton(
              tooltip: 'Notificações',
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined),
            ),
          if (_codigoCompartilhado.isNotEmpty)
            IconButton(
              tooltip: 'Criador e participantes',
              icon: const Icon(Icons.groups_outlined),
              onPressed: _abrirPainelParticipantesCompartilhados,
            ),
          IconButton(
            tooltip: 'Preferências',
            icon: const Icon(Icons.tune),
            onPressed: () async {
              if (carregando || !mounted) return;

              final opcao = await showModalBottomSheet<String>(
                context: context,
                builder: (_) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (podeGerenciarDesafio || podeUsarAcoesCompartilhadas)
                        ListTile(
                          leading: const Icon(Icons.edit),
                          title: const Text('Editar desafio'),
                          onTap: () => Navigator.pop(context, 'editar'),
                        ),
                      if (podeGerenciarDesafio || podeUsarAcoesCompartilhadas)
                        ListTile(
                          leading: const Icon(Icons.warning_amber_outlined),
                          title: const Text('Saque de emergência'),
                          onTap: () =>
                              Navigator.pop(context, 'saque_emergencia'),
                        ),
                      if (podeCompartilharDesafioAtual)
                        ListTile(
                          leading: const Icon(Icons.share),
                          title: const Text('Compartilhar desafio'),
                          onTap: () => Navigator.pop(context, 'compartilhar'),
                        ),
                      ListTile(
                        leading: const Icon(Icons.notifications_outlined),
                        title: const Text('Notificações'),
                        onTap: () => Navigator.pop(context, 'notificacoes'),
                      ),
                      if (!podeGerenciarDesafio && _temDesafioCompartilhado)
                        ListTile(
                          leading: const Icon(Icons.logout),
                          title: const Text('Sair do desafio'),
                          onTap: () =>
                              Navigator.pop(context, 'excluir_ou_sair'),
                        ),
                    ],
                  ),
                ),
              );

              if (opcao == 'editar') {
                await _editarDesafioAtual();
              } else if (opcao == 'saque_emergencia') {
                await saqueEmergencia();
              } else if (opcao == 'compartilhar') {
                await _compartilharDesafioAtual();
              } else if (opcao == 'notificacoes') {
                if (!mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationSettingsPage(),
                  ),
                );
              } else if (opcao == 'excluir_ou_sair') {
                await _excluirOuSairDoDesafioAtual();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: sair,
          ),
        ],
      ),
      body: carregando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await carregarDados(mostrarCarregando: false);
                await _atualizarResumoMedalhaPerfil();
              },
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _ocultarFraseMotivacional(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(12),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (bancoSelecionado != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: bancoSelecionado.accentColor.withOpacity(
                                  0.08,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: bancoSelecionado.accentColor
                                      .withOpacity(0.24),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _logoBanco(
                                    bancoSelecionado.logoUrl,
                                    size: 40,
                                    radius: 10,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Instituição bancária ativa',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          bancoSelecionado.name,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: bancoSelecionado.accentColor,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'A tela do desafio usa a marca do banco escolhido.',
                                          style: TextStyle(height: 1.2),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          // --- BOTÃO ÚNICO DE DEPÓSITO ---
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: bancoSelecionado == null
                                  ? const Icon(Icons.account_balance_outlined)
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.network(
                                        bancoSelecionado.logoUrl,
                                        width: 22,
                                        height: 22,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                                  Icons.account_balance_wallet,
                                                  size: 22,
                                                ),
                                      ),
                                    ),
                              label: Text(rotuloDeposito),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                                backgroundColor: corBotaoDeposito,
                                foregroundColor: corTextoBanco,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () async {
                                await showModalBottomSheet(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(18),
                                    ),
                                  ),
                                  builder: (context) {
                                    return SafeArea(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ListTile(
                                            leading: const Icon(Icons.casino),
                                            title: const Text(
                                              'Depósito aleatório',
                                            ),
                                            onTap: () async {
                                              Navigator.pop(context);
                                              await randomDeposito();
                                            },
                                          ),
                                          ListTile(
                                            leading: const Icon(
                                              Icons.attach_money,
                                            ),
                                            title: const Text(
                                              'Depositar valor',
                                            ),
                                            onTap: () async {
                                              Navigator.pop(context);
                                              await depositarValor();
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          // --- CONQUISTAS PRIMEIRO ---
                          if (conquistasConcluidas.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Nenhuma conquista desbloqueada ainda.',
                                style: TextStyle(fontSize: 14),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: AnimatedAchievementsRow(
                                achievements: conquistasConcluidas,
                              ),
                            ),
                          const SizedBox(height: 8),
                          // --- PROGRESSO DEPOIS ---
                          Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ExpansionTile(
                              key: const PageStorageKey('secao_progresso'),
                              initiallyExpanded: false,
                              title: const Text(
                                'Progresso',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                14,
                                0,
                                14,
                                14,
                              ),
                              children: [
                                TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: 0, end: percent),
                                  duration: const Duration(milliseconds: 700),
                                  builder: (context, value, child) =>
                                      LinearProgressIndicator(value: value),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$progressoDepositos / $quantidadeDepositos depósitos',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Cofre: ${formatarMoedaCentavos(valorEstimadoCentavos)}',
                                ),
                                Text(
                                  'Falta para o objetivo: ${formatarMoedaCentavos(valorRestante * 100)}',
                                ),
                                Text(
                                  'Conclusão financeira: ${(percentualMonetario * 100).toStringAsFixed(1)}%',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          // ...existing code...
                          Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ExpansionTile(
                              key: const PageStorageKey('secao_rendimento'),
                              initiallyExpanded: false,
                              title: const Text(
                                'Simulação de rendimento',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                12,
                                0,
                                12,
                                12,
                              ),
                              children: [
                                DropdownButton<String>(
                                  value: _tipoRendimentoSelecionado,
                                  isExpanded: true,
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'poupanca',
                                      child: Text('Poupança (~0,5% a.m.)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'cdi',
                                      child: Text('CDI (~0,85% a.m.)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'tesouro',
                                      child: Text('Tesouro (~1,2% a.m.)'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(
                                      () => _tipoRendimentoSelecionado = value,
                                    );
                                  },
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Período: ${_mesesRendimento.round()} meses',
                                ),
                                Slider(
                                  value: _mesesRendimento,
                                  min: 1,
                                  max: 60,
                                  divisions: 59,
                                  label: '${_mesesRendimento.round()} meses',
                                  onChanged: (v) =>
                                      setState(() => _mesesRendimento = v),
                                ),
                                // Valor em Cofre acima do Valor projetado
                                Text(
                                  'Cofre: ${formatarMoedaCentavos(calcularValorEstimadoCentavos())}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Valor projetado: ${formatarMoedaDouble(projecaoAtual.valorProjetado)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Lucro: ${formatarMoedaDouble(projecaoAtual.lucro)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0B5D1E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 360),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 260,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      child: _fraseMotivacionalVisivel == null
                                          ? const SizedBox.shrink()
                                          : Container(
                                              key: ValueKey(
                                                _fraseMotivacionalVisivel,
                                              ),
                                              margin: const EdgeInsets.only(
                                                right: 10,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 10,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.amber.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: Colors.amber.shade200,
                                                ),
                                              ),
                                              child: Text(
                                                _fraseMotivacionalVisivel!,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  height: 1.2,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  ScaleTransition(
                                    scale: _sugestaoPulseAnimation,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(28),
                                        onTap: _mostrarProximaFraseMotivacional,
                                        child: Ink(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.orange.shade100,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.orange.shade300,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.tips_and_updates_outlined,
                                            color: Colors.orange.shade900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Depósitos',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ]),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              mainAxisSpacing: 5,
                              crossAxisSpacing: 5,
                              childAspectRatio: 1,
                            ),
                        delegate: SliverChildBuilderDelegate((_, index) {
                          final marcado = depositos[index];
                          return GestureDetector(
                            onTap: () => toggleDeposito(index),
                            child: Container(
                              decoration: BoxDecoration(
                                color: marcado
                                    ? Colors.green
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: marcado
                                      ? Colors.green.shade900
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Center(
                                child: marcado
                                    ? const Icon(
                                        Icons.savings,
                                        color: Colors.white,
                                        size: 30,
                                      )
                                    : Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                              ),
                            ),
                          );
                        }, childCount: depositos.length),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
