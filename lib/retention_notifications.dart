import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';
import 'retention_notification_copy.dart';

typedef NotificationLaunchHandler = Future<void> Function(
  NotificationLaunchRequest request,
);

class NotificationLaunchRequest {
  const NotificationLaunchRequest({
    required this.origin,
    required this.actionId,
    required this.payload,
    this.challengeId,
    this.challengeName,
    this.challengeCount,
    this.suggestedAmountCentavos,
    this.shouldOpenChallengeChooser = false,
    this.campaignId,
  });

  final String origin;
  final String actionId;
  final Map<String, dynamic> payload;
  final String? challengeId;
  final String? challengeName;
  final int? challengeCount;
  final int? suggestedAmountCentavos;
  final bool shouldOpenChallengeChooser;
  final String? campaignId;

  bool get isCancelAction => actionId == 'cancel' || actionId == 'cancel_action';

  factory NotificationLaunchRequest.fromMap(
    Map<String, dynamic> payload, {
    required String origin,
    String actionId = '',
  }) {
    String? parseString(List<String> keys) {
      for (final key in keys) {
        final value = payload[key];
        if (value == null) continue;
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
      return null;
    }

    int? parseInt(List<String> keys) {
      for (final key in keys) {
        final value = payload[key];
        if (value == null) continue;
        if (value is num) return value.toInt();
        final parsed = int.tryParse(value.toString().trim());
        if (parsed != null) return parsed;
      }
      return null;
    }

    bool parseBool(List<String> keys) {
      for (final key in keys) {
        final value = payload[key];
        if (value == null) continue;
        final text = value.toString().trim().toLowerCase();
        if (text.isEmpty) continue;
        if (text == 'true' || text == '1' || text == 'yes') return true;
        if (text == 'false' || text == '0' || text == 'no') return false;
      }
      return false;
    }

    return NotificationLaunchRequest(
      origin: origin,
      actionId: actionId.isNotEmpty
          ? actionId
          : (parseString(['actionId']) ?? 'open'),
      payload: Map<String, dynamic>.from(payload),
      challengeId: parseString([
        'challengeId',
        'desafioId',
        'targetChallengeId',
      ]),
      challengeName: parseString([
        'challengeName',
        'desafioNome',
        'tituloDesafio',
      ]),
      challengeCount: parseInt(['challengeCount', 'quantidadeDepositos']),
      suggestedAmountCentavos: parseInt([
        'suggestedAmountCentavos',
        'valorSugeridoCentavos',
      ]),
      shouldOpenChallengeChooser: parseBool([
        'shouldOpenChallengeChooser',
        'openChallengeChooser',
      ]),
      campaignId: parseString(['campaignId', 'campanhaId']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'origin': origin,
      'actionId': actionId,
      'payload': payload,
      'challengeId': challengeId ?? '',
      'challengeName': challengeName ?? '',
      'challengeCount': challengeCount ?? 0,
      'suggestedAmountCentavos': suggestedAmountCentavos ?? 0,
      'shouldOpenChallengeChooser': shouldOpenChallengeChooser,
      'campaignId': campaignId ?? '',
    };
  }
}

@pragma('vm:entry-point')
void retentionNotificationBackgroundResponse(NotificationResponse response) {
  unawaited(_persistBackgroundNotificationResponse(response));
}

Future<void> _persistBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  final payload = response.payload;
  if (payload == null || payload.trim().isEmpty) return;

  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      RetentionNotifications._kPendingLaunchRequestKey,
      payload,
    );
    await prefs.setString(
      RetentionNotifications._kPendingLaunchOriginKey,
      'local_background',
    );
  } catch (_) {}
}

class RetentionNotifications {
  RetentionNotifications._();

  static final RetentionNotifications instance = RetentionNotifications._();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String _kPendingLaunchRequestKey =
      'retention_notification_pending_launch';
  static const String _kPendingLaunchOriginKey =
      'retention_notification_pending_origin';
  static const String _kPermissionPromptKey =
      'retention_notification_permission_prompted';
  static const String _kPermissionPromptAskedAtKey =
      'retention_notification_permission_prompted_at';
  static const String _channelId = 'deposit-reminders';
  static const String _channelName = 'Depósitos diários';
  static const String _channelDescription =
      'Lembretes inteligentes para retomar seus depósitos diários.';
  static const String _categoryId = 'deposit_reminder_category';
  static const String _depositActionId = 'deposit_action';
  static const String _cancelActionId = 'cancel_action';
  static const int _localNotificationId = 200200;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  FirebaseFirestore? _firestore;
  FirebaseAnalytics? _analytics;
  bool _initialized = false;
  String? _currentUid;
  NotificationLaunchHandler? _launchHandler;
  StreamSubscription<String>? _tokenRefreshSubscription;

  bool get _supportsFirebaseMessaging =>
      switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.macOS =>
          true,
        _ => false,
      };

  void setLaunchHandler(NotificationLaunchHandler handler) {
    _launchHandler = handler;
    unawaited(_flushPendingLaunchRequests());
  }

  Future<void> initialize({
    required FirebaseFirestore firestore,
    FirebaseAnalytics? analytics,
  }) async {
    if (_initialized) {
      _firestore = firestore;
      _analytics = analytics;
      return;
    }

    _firestore = firestore;
    _analytics = analytics;

    tz.initializeTimeZones();
    try {
      final locationInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(locationInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    final initializationSettingsIos = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _categoryId,
          actions: [
            DarwinNotificationAction.plain(
              _depositActionId,
              'Fazer depósito',
              options: {DarwinNotificationActionOption.foreground},
            ),
            DarwinNotificationAction.plain(
              _cancelActionId,
              'Cancelar',
              options: {DarwinNotificationActionOption.destructive},
            ),
          ],
        ),
      ],
    );

    const initializationSettingsWindows = WindowsInitializationSettings(
      appName: 'desafio200',
      appUserModelId: 'com.example.desafio200',
      guid: 'b8d3f06e-8e0f-4d88-9d6a-9a2eb9d6c2b5',
    );

    final initializationSettings = InitializationSettings(
      windows: initializationSettingsWindows,
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIos,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _handleLocalNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          retentionNotificationBackgroundResponse,
    );

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin
    >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    final iosPlugin = _localNotifications.resolvePlatformSpecificImplementation<
      IOSFlutterLocalNotificationsPlugin
    >();
    if (iosPlugin != null) {
      await iosPlugin.requestPermissions(
        alert: false,
        badge: false,
        sound: false,
      );
    }

    if (_supportsFirebaseMessaging) {
      await _messaging.setAutoInitEnabled(true);
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        await _queueLaunchRequest(
          NotificationLaunchRequest.fromMap(
            initialMessage.data,
            origin: 'fcm_initial',
            actionId: 'open',
          ),
        );
      }
    }

    final launchDetails = await _localNotifications.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final response = launchDetails!.notificationResponse;
      if (response != null && response.payload != null) {
        await _queueLaunchRequest(
          NotificationLaunchRequest.fromMap(
            _decodePayload(response.payload!),
            origin: 'local_initial',
            actionId: response.actionId ?? 'open',
          ),
        );
      }
    }

    _initialized = true;
  }

  Future<void> configureUserSession(User? user) async {
    final previousUid = _currentUid;
    if (user == null && previousUid != null && previousUid.isNotEmpty) {
      await unregisterCurrentUserToken();
    }

    _currentUid = user?.uid;
    if (user == null) {
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = null;
      return;
    }

    if (!_supportsFirebaseMessaging) {
      await _flushPendingLaunchRequests();
      return;
    }

    await _registerTokenForUser(user.uid);
    await _flushPendingLaunchRequests();
  }

  Future<void> onDepositCompleted({
    required String uid,
    required int amountCentavos,
    required String challengeId,
    required String challengeName,
    required int activeChallengeCount,
    required int progressPercent,
    required int streakDays,
    required int daysInactive,
    required int ignoredCount,
    required bool depositedToday,
  }) async {
    final firestore = _firestore ?? FirebaseFirestore.instance;
    final userRef = firestore.collection('usuarios').doc(uid);
    final userSnap = await userRef.get();
    final existingData = userSnap.data() ?? <String, dynamic>{};
    final now = DateTime.now();
    final previousPreferred =
        (existingData['notificationPreferredMinuteOfDay'] as num?)?.toInt();
    final previousStreak =
        (existingData['notificationStreakDays'] as num?)?.toInt() ?? 0;
    final newPreferredMinute = smoothPreferredMinuteOfDay(
      previousPreferredMinuteOfDay: previousPreferred,
      now: now,
    );
    final currentStreak = _calculateUpdatedStreak(
      previousStreakDays: previousStreak,
      previousDepositAt: _parseDate(existingData['notificationLastDepositAt']) ??
          _parseDate(existingData['ultimoDeposito']) ??
          _parseDate(existingData['lastDepositAt']),
      now: now,
    );
    final normalizedBucket = _bucketForUid(uid);
    final nextReminder = computeNextReminderDate(
      now: now,
      preferredMinuteOfDay: newPreferredMinute,
      ignoredCount: ignoredCount,
      depositedToday: depositedToday,
    );

    final profile = NotificationEngagementProfile(
      enabled: existingData['notificationEnabled'] ?? true,
      frequency: (existingData['notificationFrequency'] ?? 'diario').toString(),
      preferredMinuteOfDay: newPreferredMinute,
      timezoneOffsetMinutes: now.timeZoneOffset.inMinutes,
      streakDays: currentStreak,
      ignoredCount: 0,
      openCount: (existingData['notificationOpenCount'] as num?)?.toInt() ?? 0,
      abBucket: normalizedBucket,
      totalDeposits:
          ((existingData['notificationTotalDeposits'] as num?)?.toInt() ?? 0) + 1,
      lastDepositAt: now,
      lastReminderAt:
          _parseDate(existingData['notificationLastReminderAt']) ??
          _parseDate(existingData['lastReminderAt']),
      lastOpenedAt:
          _parseDate(existingData['notificationLastOpenedAt']) ??
          _parseDate(existingData['lastOpenedAt']),
      nextSendAt: nextReminder,
      lastChallengeId: challengeId,
      lastChallengeName: challengeName,
      lastVariant: normalizedBucket == 0 ? 'A' : 'B',
    );

    await userRef.set({
      ...profile.toMap(),
      'ultimoDeposito': now.toIso8601String(),
    }, SetOptions(merge: true));
    await _analytics?.logEvent(
      name: 'deposit_completed',
      parameters: {
        'challenge_id': challengeId,
        'challenge_name': challengeName,
        'amount_centavos': amountCentavos,
        'streak_days': currentStreak,
        'active_challenge_count': activeChallengeCount,
      },
    );

    await scheduleSmartReminder(
      uid: uid,
      challengeId: challengeId,
      challengeName: challengeName,
      amountCentavos: amountCentavos,
      activeChallengeCount: activeChallengeCount,
      progressPercent: progressPercent,
      streakDays: currentStreak,
      daysInactive: daysInactive,
      ignoredCount: 0,
      openCount: profile.openCount,
      depositedToday: depositedToday,
    );
  }

  Future<void> onNotificationOpened({
    required NotificationLaunchRequest request,
    required String uid,
  }) async {
    await cancelScheduledReminder();

    final firestore = _firestore ?? FirebaseFirestore.instance;
    final userRef = firestore.collection('usuarios').doc(uid);
    final userSnap = await userRef.get();
    final data = userSnap.data() ?? <String, dynamic>{};
    final currentOpenCount = (data['notificationOpenCount'] as num?)?.toInt() ?? 0;
    final currentIgnoredCount =
        (data['notificationIgnoredCount'] as num?)?.toInt() ?? 0;

    await userRef.set({
      'notificationOpenCount': currentOpenCount + 1,
      'notificationIgnoredCount': currentIgnoredCount > 0
          ? currentIgnoredCount - 1
          : 0,
      'notificationLastOpenedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _analytics?.logEvent(
      name: 'notification_opened',
      parameters: {
        'origin': request.origin,
        'action_id': request.actionId,
        'challenge_id': request.challengeId ?? '',
        'campaign_id': request.campaignId ?? '',
      },
    );
  }

  Future<void> requestFriendlyPermissionPrompt(
    BuildContext context, {
    bool force = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyAsked = prefs.getBool(_kPermissionPromptKey) ?? false;
    if (alreadyAsked && !force) return;

    final shouldAsk = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quer receber lembretes inteligentes?'),
        content: const Text(
          'Posso te lembrar no melhor horário para manter seu ritmo de depósitos, sem exagerar na frequência.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Agora não'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ativar lembretes'),
          ),
        ],
      ),
    );

    await prefs.setBool(_kPermissionPromptKey, true);
    await prefs.setString(
      _kPermissionPromptAskedAtKey,
      DateTime.now().toIso8601String(),
    );

    if (shouldAsk != true) return;
    await requestSystemPermission();
  }

  Future<void> requestSystemPermission() async {
    if (!_supportsFirebaseMessaging) {
      return;
    }

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        announcement: false,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
      );
      await _analytics?.logEvent(
        name: 'notification_permission_requested',
        parameters: {
          'authorized': settings.authorizationStatus ==
              AuthorizationStatus.authorized,
        },
      );
    } catch (_) {}
  }

  Future<void> scheduleSmartReminder({
    required String uid,
    required String challengeId,
    required String challengeName,
    required int amountCentavos,
    required int activeChallengeCount,
    required int progressPercent,
    required int streakDays,
    required int daysInactive,
    required int ignoredCount,
    required int openCount,
    required bool depositedToday,
  }) async {
    final firestore = _firestore ?? FirebaseFirestore.instance;
    final userRef = firestore.collection('usuarios').doc(uid);
    final snapshot = await userRef.get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final enabled = data['notificationEnabled'] ?? true;
    if (enabled != true) {
      await cancelScheduledReminder();
      return;
    }

    final bucket = _bucketForUid(uid);
    final copy = buildDepositReminderCopy(
      NotificationCopyInput(
        streakDays: streakDays,
        daysInactive: daysInactive,
        progressPercent: progressPercent.toDouble(),
        hourOfDay: DateTime.now().hour,
        ignoredCount: ignoredCount,
        openCount: openCount,
        activeChallengeCount: activeChallengeCount,
        totalDeposits:
            (data['notificationTotalDeposits'] as num?)?.toInt() ?? 0,
      ),
      bucket: bucket == 0 ? 'A' : 'B',
    );

    final preferredMinute =
        (data['notificationPreferredMinuteOfDay'] as num?)?.toInt() ??
        (DateTime.now().hour * 60 + DateTime.now().minute);
    final baseNextDate = computeNextReminderDate(
      now: DateTime.now(),
      preferredMinuteOfDay: preferredMinute,
      ignoredCount: ignoredCount,
      depositedToday: depositedToday,
    );
    final frequencyBackoffDays = reminderFrequencyBackoffDays(
      (data['notificationFrequency'] ?? 'diario').toString(),
    );
    final nextDate = baseNextDate.add(Duration(days: frequencyBackoffDays));
    final fallbackDate = nextDate.add(const Duration(minutes: 45));

    if (fallbackDate.isBefore(DateTime.now().add(const Duration(minutes: 2)))) {
      return;
    }

    final payload = <String, dynamic>{
      'kind': 'deposit_reminder',
      'origin': 'local',
      'actionId': _depositActionId,
      'challengeId': challengeId,
      'challengeName': challengeName,
      'challengeCount': activeChallengeCount,
      'suggestedAmountCentavos': copy.suggestedAmountCentavos,
      'shouldOpenChallengeChooser': activeChallengeCount > 1,
      'campaignId': 'daily_reminder',
    };

    await _localNotifications.cancel(id: _localNotificationId);
    await _localNotifications.zonedSchedule(
      id: _localNotificationId,
      title: copy.title,
      body: copy.body,
      scheduledDate: tz.TZDateTime.from(fallbackDate, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            const AndroidNotificationAction(
              _depositActionId,
              'Fazer depósito',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            const AndroidNotificationAction(
              _cancelActionId,
              'Cancelar',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: _categoryId,
          presentAlert: true,
          presentBadge: false,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(payload),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );

    await userRef.set({
      'notificationLastReminderAt': FieldValue.serverTimestamp(),
      'notificationNextSendAt': nextDate.toIso8601String(),
      'notificationLastVariant': copy.variant,
      'notificationLastChallengeId': challengeId,
      'notificationLastChallengeName': challengeName,
      'notificationIgnoredCount': ignoredCount,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _analytics?.logEvent(
      name: 'notification_scheduled',
      parameters: {
        'challenge_id': challengeId,
        'challenge_name': challengeName,
        'variant': copy.variant,
        'suggested_amount_centavos': copy.suggestedAmountCentavos,
      },
    );
  }

  Future<void> cancelScheduledReminder() async {
    await _localNotifications.cancel(id: _localNotificationId);
  }

  Future<void> showInstantReminder({
    required String uid,
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    await _localNotifications.show(
      id: _localNotificationId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            const AndroidNotificationAction(
              _depositActionId,
              'Fazer depósito',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            const AndroidNotificationAction(
              _cancelActionId,
              'Cancelar',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: _categoryId,
          presentAlert: true,
          presentBadge: false,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(payload),
    );
  }

  Future<void> deliverPayload(Map<String, dynamic> payload, {String origin = 'tap'}) async {
    final request = NotificationLaunchRequest.fromMap(payload, origin: origin);
    await _queueLaunchRequest(request);
  }

  Future<void> consumePendingLaunchRequestsIfReady() async {
    await _flushPendingLaunchRequests();
  }

  Future<void> clearPendingLaunches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPendingLaunchRequestKey);
    await prefs.remove(_kPendingLaunchOriginKey);
  }

  Future<void> unregisterCurrentUserToken() async {
    if (!_supportsFirebaseMessaging) {
      return;
    }

    final uid = _currentUid;
    if (uid == null || uid.isEmpty) return;
    final token = await _messaging.getToken();
    if (token == null || token.isEmpty) return;
    final firestore = _firestore ?? FirebaseFirestore.instance;
    await firestore.collection('usuarios').doc(uid).set({
      'notificationTokens': FieldValue.arrayRemove([token]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final data = message.data;
    if (data.isEmpty) return;
    if ((data['kind'] ?? '').toString() != 'deposit_reminder') return;

    final notification = message.notification;
    await showInstantReminder(
      uid: _currentUid ?? '',
      title: notification?.title ?? 'Seu depósito de hoje',
      body: notification?.body ?? 'Abra o app para continuar.',
      payload: {
        ...data,
        'origin': 'fcm_foreground',
      },
    );
  }

  Future<void> _handleMessageOpenedApp(RemoteMessage message) async {
    if (message.data.isEmpty) return;
    await deliverPayload(message.data, origin: 'fcm_opened');
  }

  void _handleLocalNotificationResponse(NotificationResponse response) {
    if (response.actionId == _cancelActionId) {
      return;
    }

    final payload = response.payload;
    if (payload == null || payload.trim().isEmpty) return;
    final data = _decodePayload(payload);
    unawaited(deliverPayload(data, origin: 'local_tap'));
  }

  Future<void> _queueLaunchRequest(NotificationLaunchRequest request) async {
    final payload = jsonEncode(request.toMap());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPendingLaunchRequestKey, payload);
    await prefs.setString(_kPendingLaunchOriginKey, request.origin);
    await _flushPendingLaunchRequests();
  }

  Future<void> _flushPendingLaunchRequests() async {
    final handler = _launchHandler;
    final uid = _currentUid;
    if (handler == null || uid == null || uid.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final payload = prefs.getString(_kPendingLaunchRequestKey);
    if (payload == null || payload.trim().isEmpty) return;

    final request = NotificationLaunchRequest.fromMap(
      _decodePayload(payload),
      origin: prefs.getString(_kPendingLaunchOriginKey) ?? 'pending',
    );

    await prefs.remove(_kPendingLaunchRequestKey);
    await prefs.remove(_kPendingLaunchOriginKey);

    if (request.isCancelAction) return;

    await handler(request);
  }

  Future<void> _registerTokenForUser(String uid) async {
    if (!_supportsFirebaseMessaging) {
      return;
    }

    final token = await _messaging.getToken();
    if (token == null || token.isEmpty) return;

    final firestore = _firestore ?? FirebaseFirestore.instance;
    final userRef = firestore.collection('usuarios').doc(uid);
    final packageInfo = await PackageInfo.fromPlatform();

    await userRef.set({
      'notificationTokens': FieldValue.arrayUnion([token]),
      'notificationEnabled': true,
      'notificationPlatform': defaultTargetPlatform.name,
      'notificationAppVersion': packageInfo.version,
      'notificationAppBuild': packageInfo.buildNumber,
      'notificationTimezoneOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((refreshedToken) async {
      if (refreshedToken.isEmpty) return;
      await userRef.set({
        'notificationTokens': FieldValue.arrayUnion([refreshedToken]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  int _bucketForUid(String uid) {
    final normalized = uid.trim();
    if (normalized.isEmpty) return 0;
    var hash = 0;
    for (final codeUnit in normalized.codeUnits) {
      hash = ((hash * 31) + codeUnit) & 0x7fffffff;
    }
    return hash % 2;
  }

  int _calculateUpdatedStreak({
    required int previousStreakDays,
    required DateTime? previousDepositAt,
    required DateTime now,
  }) {
    if (previousDepositAt == null) return 1;
    final previousDay = DateTime(
      previousDepositAt.year,
      previousDepositAt.month,
      previousDepositAt.day,
    );
    final currentDay = DateTime(now.year, now.month, now.day);
    final daysDiff = currentDay.difference(previousDay).inDays;
    if (daysDiff <= 0) {
      return previousStreakDays > 0 ? previousStreakDays : 1;
    }
    if (daysDiff == 1) {
      return max(previousStreakDays, 0) + 1;
    }
    return 1;
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }

  Map<String, dynamic> _decodePayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return <String, dynamic>{'rawPayload': payload};
  }
}
