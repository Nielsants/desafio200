import 'package:flutter_test/flutter_test.dart';

import 'package:desafio200/retention_notification_copy.dart';

void main() {
  test('buildDepositReminderCopy escalates inactive users', () {
    final copy = buildDepositReminderCopy(
      const NotificationCopyInput(
        streakDays: 2,
        daysInactive: 5,
        progressPercent: 12,
        hourOfDay: 19,
        ignoredCount: 0,
        openCount: 0,
        activeChallengeCount: 1,
        totalDeposits: 3,
      ),
    );

    expect(copy.title, contains('retomar'));
    expect(copy.body, contains('dias sem depositar'));
    expect(copy.suggestedAmountCentavos, 1000);
  });

  test('buildDepositReminderCopy values streak and near goal', () {
    final copy = buildDepositReminderCopy(
      const NotificationCopyInput(
        streakDays: 8,
        daysInactive: 0,
        progressPercent: 91,
        hourOfDay: 9,
        ignoredCount: 0,
        openCount: 1,
        activeChallengeCount: 2,
        totalDeposits: 25,
      ),
      bucket: 'B',
    );

    expect(copy.title, contains('sequência'));
    expect(copy.body, contains('Selecione rapidamente'));
    expect(copy.suggestedAmountCentavos, 5000);
  });

  test('computeNextReminderDate backs off ignored reminders', () {
    final now = DateTime(2026, 5, 12, 10, 0);
    final nextDate = computeNextReminderDate(
      now: now,
      preferredMinuteOfDay: 9 * 60,
      ignoredCount: 2,
      depositedToday: false,
    );

    expect(nextDate.isAfter(now), isTrue);
    expect(nextDate.day, 15);
  });

  test('reminderFrequencyBackoffDays maps each cadence', () {
    expect(reminderFrequencyBackoffDays('diario'), 0);
    expect(reminderFrequencyBackoffDays('moderado'), 1);
    expect(reminderFrequencyBackoffDays('semanal'), 6);
  });
}
