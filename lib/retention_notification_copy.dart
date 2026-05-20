import 'dart:math';

class NotificationCopy {
  const NotificationCopy({
    required this.title,
    required this.body,
    required this.variant,
    required this.suggestedAmountCentavos,
  });

  final String title;
  final String body;
  final String variant;
  final int suggestedAmountCentavos;
}

class NotificationCopyInput {
  const NotificationCopyInput({
    required this.streakDays,
    required this.daysInactive,
    required this.progressPercent,
    required this.hourOfDay,
    required this.ignoredCount,
    required this.openCount,
    required this.activeChallengeCount,
    required this.totalDeposits,
  });

  final int streakDays;
  final int daysInactive;
  final double progressPercent;
  final int hourOfDay;
  final int ignoredCount;
  final int openCount;
  final int activeChallengeCount;
  final int totalDeposits;
}

bool shouldSuppressReminder({
  required DateTime now,
  required DateTime? lastDepositAt,
  required DateTime? cooldownUntil,
}) {
  if (cooldownUntil != null && !cooldownUntil.isAfter(now)) {
    return false;
  }

  if (cooldownUntil != null && cooldownUntil.isAfter(now)) {
    return true;
  }

  if (lastDepositAt == null) return false;

  final sameDay = lastDepositAt.year == now.year &&
      lastDepositAt.month == now.month &&
      lastDepositAt.day == now.day;
  return sameDay;
}

int countInactiveDays(DateTime? lastDepositAt, DateTime now) {
  if (lastDepositAt == null) return 0;
  final lastDate = DateTime(lastDepositAt.year, lastDepositAt.month, lastDepositAt.day);
  final today = DateTime(now.year, now.month, now.day);
  final difference = today.difference(lastDate).inDays;
  return difference < 0 ? 0 : difference;
}

int smoothPreferredMinuteOfDay({
  required int? previousPreferredMinuteOfDay,
  required DateTime now,
}) {
  final currentMinuteOfDay = now.hour * 60 + now.minute;
  if (previousPreferredMinuteOfDay == null || previousPreferredMinuteOfDay <= 0) {
    return currentMinuteOfDay;
  }

  final smoothed = (previousPreferredMinuteOfDay * 0.7 + currentMinuteOfDay * 0.3)
      .round();
  return smoothed.clamp(6 * 60, 22 * 60 + 30);
}

int reminderFrequencyBackoffDays(String frequency) {
  switch (frequency.trim().toLowerCase()) {
    case 'moderado':
      return 1;
    case 'semanal':
      return 6;
    default:
      return 0;
  }
}

DateTime computeNextReminderDate({
  required DateTime now,
  required int preferredMinuteOfDay,
  required int ignoredCount,
  required bool depositedToday,
}) {
  final hour = preferredMinuteOfDay ~/ 60;
  final minute = preferredMinuteOfDay % 60;
  var candidate = DateTime(now.year, now.month, now.day, hour, minute);

  if (candidate.isBefore(now.add(const Duration(minutes: 10))) ||
      depositedToday) {
    candidate = candidate.add(const Duration(days: 1));
  }

  final backoffDays = ignoredCount <= 0 ? 0 : min(7, ignoredCount);
  if (backoffDays > 0) {
    candidate = candidate.add(Duration(days: backoffDays));
  }

  return candidate;
}

int suggestedDepositCentavos(NotificationCopyInput input) {
  if (input.daysInactive >= 5) {
    return 1000;
  }

  if (input.streakDays >= 7) {
    return 5000;
  }

  if (input.progressPercent >= 85) {
    return 2000;
  }

  if (input.ignoredCount >= 3) {
    return 500;
  }

  if (input.activeChallengeCount > 1) {
    return 1000;
  }

  if (input.totalDeposits <= 0) {
    return 1000;
  }

  if (input.hourOfDay >= 18) {
    return 1500;
  }

  return 1000;
}

NotificationCopy buildDepositReminderCopy(
  NotificationCopyInput input, {
  String bucket = 'A',
}) {
  final normalizedBucket = bucket.trim().toUpperCase();
  final isVariantB = normalizedBucket == 'B';
  final hasHighStreak = input.streakDays >= 7;
  final isInactive = input.daysInactive >= 3;
  final nearGoal = input.progressPercent >= 80;
  final isMorning = input.hourOfDay >= 6 && input.hourOfDay < 12;
  final isAfternoon = input.hourOfDay >= 12 && input.hourOfDay < 18;

  final title = isInactive
      ? 'Hora de retomar seu ritmo'
      : hasHighStreak
          ? 'Sua sequência está forte'
          : nearGoal
              ? 'Falta pouco para a meta'
              : 'Seu depósito de hoje';

  String body;
  if (isInactive) {
    body = isVariantB
        ? 'Você já ficou ${input.daysInactive} dias sem depositar. Um passo hoje reativa a sequência.'
      : 'Você já ficou ${input.daysInactive} dias sem depositar. Seu eu do futuro agradece um novo depósito hoje.';
  } else if (hasHighStreak) {
    body = isVariantB
        ? 'Você manteve ${input.streakDays} dias de consistência. Não interrompa agora.'
        : 'Você já manteve sua sequência por ${input.streakDays} dias. Não pare agora.';
  } else if (nearGoal) {
    body = isVariantB
        ? 'Você está a ${(100 - input.progressPercent).clamp(0, 100).toStringAsFixed(0)}% da meta. Falta pouco.'
        : 'Falta pouco para sua meta. Continue firme.';
  } else if (isMorning) {
    body = isVariantB
        ? 'Começar cedo ajuda a manter a disciplina. Um depósito pequeno já conta.'
        : 'Pequenos depósitos criam grandes resultados. Que tal começar o dia avançando?';
  } else if (isAfternoon) {
    body = isVariantB
        ? 'Ainda dá tempo de fechar o dia com progresso. Faça um depósito rápido agora.'
        : 'Seu progresso de hoje pode ficar ainda melhor com um depósito rápido.';
  } else {
    body = isVariantB
        ? 'Fechar o dia com disciplina faz diferença. Um clique resolve.'
        : 'Seu eu do futuro agradece esse depósito de hoje 💰';
  }

  if (input.ignoredCount >= 3) {
    body = isVariantB
        ? 'Sabemos que o timing importa. Queremos te lembrar sem exagerar.'
        : 'Vamos reduzir o ritmo e te lembrar só no melhor momento.';
  }

  if (input.activeChallengeCount > 1 && !isInactive) {
    body = '$body Selecione rapidamente o desafio certo e siga em frente.';
  }

  final suggestedAmount = suggestedDepositCentavos(input);
  return NotificationCopy(
    title: title,
    body: body,
    variant: normalizedBucket.isEmpty ? 'A' : normalizedBucket,
    suggestedAmountCentavos: suggestedAmount,
  );
}
