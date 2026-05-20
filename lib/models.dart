import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo para um Achievement (Conquista)
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.requirement,
    required this.type, // 'deposits', 'completion', 'milestone'
  });

  final String id;
  final String title;
  final String description;
  final String icon; // emoji ou ícone
  final int requirement; // ex: 10 depósitos
  final String type;

  bool isAchieved(int depositsCount, double completionPercent) {
    if (type == 'deposits') {
      return depositsCount >= requirement;
    } else if (type == 'completion') {
      return completionPercent >= requirement;
    }
    return false;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon': icon,
      'requirement': requirement,
      'type': type,
    };
  }

  factory Achievement.fromMap(Map<String, dynamic> map) {
    return Achievement(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      icon: map['icon'] ?? '🏆',
      requirement: map['requirement'] ?? 0,
      type: map['type'] ?? 'deposits',
    );
  }
}

/// Modelo para histórico de saque
class SaqueHistorico {
  const SaqueHistorico({
    required this.id,
    required this.valor,
    required this.indicesDesmarcados,
    required this.dataHora,
    required this.desafioId,
  });

  final String id;
  final int valor; // em reais
  final List<int> indicesDesmarcados;
  final DateTime dataHora;
  final String desafioId;

  String get dataFormatada {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(dataHora.day)}/${dois(dataHora.month)}/${dataHora.year} ${dois(dataHora.hour)}:${dois(dataHora.minute)}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'valor': valor,
      'indicesDesmarcados': indicesDesmarcados,
      'dataHora': dataHora.toIso8601String(),
      'desafioId': desafioId,
    };
  }

  factory SaqueHistorico.fromMap(Map<String, dynamic> map) {
    return SaqueHistorico(
      id: map['id'] ?? '',
      valor: map['valor'] ?? 0,
      indicesDesmarcados: List<int>.from(map['indicesDesmarcados'] ?? []),
      dataHora: DateTime.parse(
        map['dataHora'] ?? DateTime.now().toIso8601String(),
      ),
      desafioId: map['desafioId'] ?? '',
    );
  }
}

/// Modelo para simulação de rendimento
class ProjecaoRendimento {
  const ProjecaoRendimento({
    required this.meses,
    required this.valorInicial,
    required this.valorProjetado,
    required this.tipoRendimento, // 'poupanca', 'cdi', 'tesouro'
    required this.taxaMensal,
  });

  final int meses;
  final double valorInicial;
  final double valorProjetado;
  final String tipoRendimento;
  final double taxaMensal;

  double get lucro => valorProjetado - valorInicial;

  static ProjecaoRendimento calcular({
    required double valorInicial,
    required int meses,
    required String tipo,
  }) {
    // Taxas aproximadas (em %)
    const taxas = {'poupanca': 0.5, 'cdi': 0.85, 'tesouro': 1.2};

    final taxa = (taxas[tipo] ?? 0.5) / 100;
    var valorFinal = valorInicial;

    for (var i = 0; i < meses; i++) {
      valorFinal += valorFinal * taxa;
    }

    return ProjecaoRendimento(
      meses: meses,
      valorInicial: valorInicial,
      valorProjetado: valorFinal,
      tipoRendimento: tipo,
      taxaMensal: taxa * 100,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'meses': meses,
      'valorInicial': valorInicial,
      'valorProjetado': valorProjetado,
      'lucro': lucro,
      'tipoRendimento': tipoRendimento,
      'taxaMensal': taxaMensal,
    };
  }
}

/// Configurações de tema e preferências do usuário
class AppPreferences {
  const AppPreferences({
    required this.darkMode,
    required this.notificacaoEnabled,
    required this.frequenciaNotificacao, // 'diario', 'semanal', 'mensal'
    required this.ultimoDeposito,
  });

  final bool darkMode;
  final bool notificacaoEnabled;
  final String frequenciaNotificacao;
  final DateTime? ultimoDeposito;

  Map<String, dynamic> toMap() {
    return {
      'darkMode': darkMode,
      'notificacaoEnabled': notificacaoEnabled,
      'frequenciaNotificacao': frequenciaNotificacao,
      'ultimoDeposito': ultimoDeposito?.toIso8601String(),
    };
  }

  factory AppPreferences.fromMap(Map<String, dynamic> map) {
    return AppPreferences(
      darkMode: map['darkMode'] ?? false,
      notificacaoEnabled: map['notificacaoEnabled'] ?? true,
      frequenciaNotificacao: map['frequenciaNotificacao'] ?? 'diario',
      ultimoDeposito: map['ultimoDeposito'] != null
          ? DateTime.parse(map['ultimoDeposito'] as String)
          : null,
    );
  }

  AppPreferences copyWith({
    bool? darkMode,
    bool? notificacaoEnabled,
    String? frequenciaNotificacao,
    DateTime? ultimoDeposito,
  }) {
    return AppPreferences(
      darkMode: darkMode ?? this.darkMode,
      notificacaoEnabled: notificacaoEnabled ?? this.notificacaoEnabled,
      frequenciaNotificacao:
          frequenciaNotificacao ?? this.frequenciaNotificacao,
      ultimoDeposito: ultimoDeposito ?? this.ultimoDeposito,
    );
  }

  factory AppPreferences.defaultPreferences() {
    return const AppPreferences(
      darkMode: false,
      notificacaoEnabled: true,
      frequenciaNotificacao: 'diario',
      ultimoDeposito: null,
    );
  }
}

/// Estado de engajamento usado pelo motor de notificações inteligentes.
class NotificationEngagementProfile {
  const NotificationEngagementProfile({
    required this.enabled,
    required this.frequency,
    required this.preferredMinuteOfDay,
    required this.timezoneOffsetMinutes,
    required this.streakDays,
    required this.ignoredCount,
    required this.openCount,
    required this.abBucket,
    required this.totalDeposits,
    this.lastDepositAt,
    this.lastReminderAt,
    this.lastOpenedAt,
    this.nextSendAt,
    this.lastChallengeId,
    this.lastChallengeName,
    this.lastVariant,
  });

  final bool enabled;
  final String frequency;
  final int preferredMinuteOfDay;
  final int timezoneOffsetMinutes;
  final int streakDays;
  final int ignoredCount;
  final int openCount;
  final int abBucket;
  final int totalDeposits;
  final DateTime? lastDepositAt;
  final DateTime? lastReminderAt;
  final DateTime? lastOpenedAt;
  final DateTime? nextSendAt;
  final String? lastChallengeId;
  final String? lastChallengeName;
  final String? lastVariant;

  Map<String, dynamic> toMap() {
    return {
      'notificationEnabled': enabled,
      'notificationFrequency': frequency,
      'notificationPreferredMinuteOfDay': preferredMinuteOfDay,
      'notificationTimezoneOffsetMinutes': timezoneOffsetMinutes,
      'notificationStreakDays': streakDays,
      'notificationIgnoredCount': ignoredCount,
      'notificationOpenCount': openCount,
      'notificationAbBucket': abBucket,
      'notificationTotalDeposits': totalDeposits,
      'notificationLastDepositAt': lastDepositAt == null
          ? null
          : Timestamp.fromDate(lastDepositAt!),
      'notificationLastReminderAt': lastReminderAt == null
          ? null
          : Timestamp.fromDate(lastReminderAt!),
      'notificationLastOpenedAt': lastOpenedAt == null
          ? null
          : Timestamp.fromDate(lastOpenedAt!),
      'notificationNextSendAt': nextSendAt == null
          ? null
          : Timestamp.fromDate(nextSendAt!),
      'notificationLastChallengeId': lastChallengeId ?? '',
      'notificationLastChallengeName': lastChallengeName ?? '',
      'notificationLastVariant': lastVariant ?? '',
    };
  }

  factory NotificationEngagementProfile.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      final texto = value.toString().trim();
      if (texto.isEmpty) return null;
      return DateTime.tryParse(texto);
    }

    return NotificationEngagementProfile(
      enabled: map['notificationEnabled'] ?? true,
      frequency: (map['notificationFrequency'] ?? 'diario').toString(),
      preferredMinuteOfDay:
          (map['notificationPreferredMinuteOfDay'] as num?)?.toInt() ??
          (9 * 60),
      timezoneOffsetMinutes:
          (map['notificationTimezoneOffsetMinutes'] as num?)?.toInt() ?? 0,
      streakDays: (map['notificationStreakDays'] as num?)?.toInt() ?? 0,
      ignoredCount: (map['notificationIgnoredCount'] as num?)?.toInt() ?? 0,
      openCount: (map['notificationOpenCount'] as num?)?.toInt() ?? 0,
      abBucket: (map['notificationAbBucket'] as num?)?.toInt() ?? 0,
      totalDeposits: (map['notificationTotalDeposits'] as num?)?.toInt() ?? 0,
      lastDepositAt: parseDate(map['notificationLastDepositAt']),
      lastReminderAt: parseDate(map['notificationLastReminderAt']),
      lastOpenedAt: parseDate(map['notificationLastOpenedAt']),
      nextSendAt: parseDate(map['notificationNextSendAt']),
      lastChallengeId: (map['notificationLastChallengeId'] ?? '')
          .toString()
          .trim(),
      lastChallengeName: (map['notificationLastChallengeName'] ?? '')
          .toString()
          .trim(),
      lastVariant: (map['notificationLastVariant'] ?? '')
          .toString()
          .trim(),
    );
  }

  NotificationEngagementProfile copyWith({
    bool? enabled,
    String? frequency,
    int? preferredMinuteOfDay,
    int? timezoneOffsetMinutes,
    int? streakDays,
    int? ignoredCount,
    int? openCount,
    int? abBucket,
    int? totalDeposits,
    DateTime? lastDepositAt,
    DateTime? lastReminderAt,
    DateTime? lastOpenedAt,
    DateTime? nextSendAt,
    String? lastChallengeId,
    String? lastChallengeName,
    String? lastVariant,
  }) {
    return NotificationEngagementProfile(
      enabled: enabled ?? this.enabled,
      frequency: frequency ?? this.frequency,
      preferredMinuteOfDay:
          preferredMinuteOfDay ?? this.preferredMinuteOfDay,
      timezoneOffsetMinutes:
          timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
      streakDays: streakDays ?? this.streakDays,
      ignoredCount: ignoredCount ?? this.ignoredCount,
      openCount: openCount ?? this.openCount,
      abBucket: abBucket ?? this.abBucket,
      totalDeposits: totalDeposits ?? this.totalDeposits,
      lastDepositAt: lastDepositAt ?? this.lastDepositAt,
      lastReminderAt: lastReminderAt ?? this.lastReminderAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      nextSendAt: nextSendAt ?? this.nextSendAt,
      lastChallengeId: lastChallengeId ?? this.lastChallengeId,
      lastChallengeName: lastChallengeName ?? this.lastChallengeName,
      lastVariant: lastVariant ?? this.lastVariant,
    );
  }

  factory NotificationEngagementProfile.defaultProfile() {
    return const NotificationEngagementProfile(
      enabled: true,
      frequency: 'diario',
      preferredMinuteOfDay: 9 * 60,
      timezoneOffsetMinutes: 0,
      streakDays: 0,
      ignoredCount: 0,
      openCount: 0,
      abBucket: 0,
      totalDeposits: 0,
      lastDepositAt: null,
      lastReminderAt: null,
      lastOpenedAt: null,
      nextSendAt: null,
      lastChallengeId: '',
      lastChallengeName: '',
      lastVariant: '',
    );
  }
}

/// Definição de Achievements padrão do sistema
final List<Achievement> defaultAchievements = [
  Achievement(
    id: 'first_deposit',
    title: '🎯 Primeiro Passo',
    description: 'Realizar o primeiro depósito',
    icon: '🎯',
    requirement: 1,
    type: 'deposits',
  ),
  Achievement(
    id: 'ten_deposits',
    title: '💪 Dez Depósitos',
    description: 'Realizar 10 depósitos',
    icon: '💪',
    requirement: 10,
    type: 'deposits',
  ),
  Achievement(
    id: 'fifty_deposits',
    title: '🔥 Cinquenta Depósitos',
    description: 'Realizar 50 depósitos',
    icon: '🔥',
    requirement: 50,
    type: 'deposits',
  ),
  Achievement(
    id: 'hundred_deposits',
    title: '⭐ Cem Depósitos',
    description: 'Realizar 100 depósitos',
    icon: '⭐',
    requirement: 100,
    type: 'deposits',
  ),
  Achievement(
    id: 'half_complete',
    title: '📈 Meio Caminho',
    description: 'Atingir 50% do desafio',
    icon: '📈',
    requirement: 50,
    type: 'completion',
  ),
  Achievement(
    id: 'almost_done',
    title: '🏁 Quase Lá',
    description: 'Atingir 90% do desafio',
    icon: '🏁',
    requirement: 90,
    type: 'completion',
  ),
  Achievement(
    id: 'champion',
    title: '👑 Campeão',
    description: 'Completar o desafio 100%',
    icon: '👑',
    requirement: 100,
    type: 'completion',
  ),
];

/// Resultado da mesclagem entre estado local e estado remoto do desafio
/// compartilhado.
class SharedChallengeDepositsMergeResult {
  const SharedChallengeDepositsMergeResult({
    required this.quantidadeDepositos,
    required this.listaDepositos,
    required this.total,
  });

  final int quantidadeDepositos;
  final List<bool> listaDepositos;
  final int total;
}

/// Mescla os depósitos do cliente local com o estado remoto.
///
/// Em operações normais, usa OR lógico por índice para preservar marcações de
/// múltiplos participantes. Quando uma lista base anterior é informada, as
/// remoções explícitas dessa base têm prioridade para permitir saque.
SharedChallengeDepositsMergeResult mergeSharedChallengeDeposits({
  required int quantidadeLocal,
  required List<bool> listaLocal,
  int? quantidadeRemota,
  List<dynamic>? listaRemotaRaw,
  List<bool>? listaBaseAntesDaMutacao,
  bool priorizarRemoto = false,
}) {
  var quantidadeFinal = quantidadeLocal;

  final quantidadeRemotaNormalizada = quantidadeRemota ?? 0;
  if (quantidadeRemotaNormalizada > quantidadeFinal) {
    quantidadeFinal = quantidadeRemotaNormalizada;
  }

  final listaRemota = List<dynamic>.from(listaRemotaRaw ?? const <dynamic>[]);
  if (listaRemota.length > quantidadeFinal) {
    quantidadeFinal = listaRemota.length;
  }

  if (listaLocal.length > quantidadeFinal) {
    quantidadeFinal = listaLocal.length;
  }

  if (listaBaseAntesDaMutacao != null &&
      listaBaseAntesDaMutacao.length > quantidadeFinal) {
    quantidadeFinal = listaBaseAntesDaMutacao.length;
  }

  final localNormalizada = List<bool>.filled(quantidadeFinal, false);
  for (var i = 0; i < listaLocal.length && i < quantidadeFinal; i++) {
    localNormalizada[i] = listaLocal[i] == true;
  }

  final remotaNormalizada = List<bool>.filled(quantidadeFinal, false);
  for (var i = 0; i < listaRemota.length && i < quantidadeFinal; i++) {
    remotaNormalizada[i] = listaRemota[i] == true;
  }

  final baseNormalizada = List<bool>.filled(quantidadeFinal, false);
  if (listaBaseAntesDaMutacao != null) {
    for (
      var i = 0;
      i < listaBaseAntesDaMutacao.length && i < quantidadeFinal;
      i++
    ) {
      baseNormalizada[i] = listaBaseAntesDaMutacao[i] == true;
    }
  }

  final listaMesclada = List<bool>.generate(quantidadeFinal, (i) {
    if (priorizarRemoto) {
      return remotaNormalizada[i];
    }
    if (localNormalizada[i]) return true;
    if (listaBaseAntesDaMutacao != null && baseNormalizada[i]) {
      return false;
    }
    return remotaNormalizada[i];
  });
  final totalMesclado = listaMesclada.where((valor) => valor).length;

  return SharedChallengeDepositsMergeResult(
    quantidadeDepositos: quantidadeFinal,
    listaDepositos: listaMesclada,
    total: totalMesclado,
  );
}
