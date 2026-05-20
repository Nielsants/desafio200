import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models.dart';
import 'retention_notification_copy.dart';
import 'retention_notifications.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  static const Map<String, String> _frequencyLabels = <String, String>{
    'diario': 'Diário',
    'moderado': 'Moderado',
    'semanal': 'Semanal',
  };

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _loading = true;
  bool _saving = false;
  bool _permissionRequestInFlight = false;
  String? _uid;
  NotificationEngagementProfile _profile =
      NotificationEngagementProfile.defaultProfile();
  bool _notificationsEnabled = true;
  String _frequency = 'diario';
  int _preferredMinuteOfDay = 9 * 60;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  bool get _canRequestSystemPermission =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  String get _frequencyLabel =>
      _frequencyLabels[_frequency] ?? _frequencyLabels['diario']!;

  TimeOfDay get _preferredTime => TimeOfDay(
        hour: _preferredMinuteOfDay ~/ 60,
        minute: _preferredMinuteOfDay % 60,
      );

  DateTime? get _nextReminderPreview {
    if (!_notificationsEnabled) return null;
    final base = computeNextReminderDate(
      now: DateTime.now(),
      preferredMinuteOfDay: _preferredMinuteOfDay,
      ignoredCount: _profile.ignoredCount,
      depositedToday: false,
    );
    final frequencyBackoff = reminderFrequencyBackoffDays(_frequency);
    return base.add(Duration(days: frequencyBackoff));
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _uid = null;
        _profile = NotificationEngagementProfile.defaultProfile();
        _notificationsEnabled = true;
        _frequency = 'diario';
        _preferredMinuteOfDay = 9 * 60;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
    });

    final snapshot = await _firestore.collection('usuarios').doc(user.uid).get();
    final profile = NotificationEngagementProfile.fromMap(snapshot.data() ?? {});

    if (!mounted) return;
    setState(() {
      _uid = user.uid;
      _profile = profile;
      _notificationsEnabled = profile.enabled;
      _frequency = _normalizeFrequency(profile.frequency);
      _preferredMinuteOfDay = profile.preferredMinuteOfDay;
      _loading = false;
    });
  }

  String _normalizeFrequency(String value) {
    final normalized = value.trim().toLowerCase();
    if (_frequencyLabels.containsKey(normalized)) {
      return normalized;
    }
    return 'diario';
  }

  Future<void> _pickPreferredTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _preferredTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _preferredMinuteOfDay = picked.hour * 60 + picked.minute;
    });
  }

  Future<void> _savePreferences({bool showSnack = true}) async {
    if (_uid == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Faça login para gerenciar as notificações.'),
        ),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final updatedProfile = _profile.copyWith(
        enabled: _notificationsEnabled,
        frequency: _frequency,
        preferredMinuteOfDay: _preferredMinuteOfDay,
        timezoneOffsetMinutes: DateTime.now().timeZoneOffset.inMinutes,
      );

      await _firestore.collection('usuarios').doc(_uid!).set(
        updatedProfile.toMap(),
        SetOptions(merge: true),
      );

      if (!_notificationsEnabled) {
        await RetentionNotifications.instance.cancelScheduledReminder();
      }

      if (!mounted) return;
      setState(() {
        _profile = updatedProfile;
      });

      if (showSnack) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _notificationsEnabled
                  ? 'Preferências de notificação salvas.'
                  : 'Notificações pausadas.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar as preferências agora.'),
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _saving = false;
      });
    }
  }

  Future<void> _restoreDefaults() async {
    setState(() {
      _notificationsEnabled = true;
      _frequency = 'diario';
      _preferredMinuteOfDay = 9 * 60;
    });
    await _savePreferences();
  }

  Future<void> _requestGuidedPermission() async {
    if (_permissionRequestInFlight) return;

    setState(() {
      _permissionRequestInFlight = true;
    });

    try {
      await RetentionNotifications.instance.requestFriendlyPermissionPrompt(
        context,
        force: true,
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _permissionRequestInFlight = false;
      });
    }
  }

  Future<void> _requestSystemPermission() async {
    if (_permissionRequestInFlight) return;

    setState(() {
      _permissionRequestInFlight = true;
    });

    try {
      await RetentionNotifications.instance.requestSystemPermission();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pedido de permissão enviado.')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _permissionRequestInFlight = false;
      });
    }
  }

  String _formatClock(TimeOfDay timeOfDay) {
    final hour = timeOfDay.hour.toString().padLeft(2, '0');
    final minute = timeOfDay.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return 'Sem registro';
    return DateFormat('dd/MM/yyyy HH:mm').format(value);
  }

  String _formatUtcOffset(int minutes) {
    final sign = minutes >= 0 ? '+' : '-';
    final absoluteMinutes = minutes.abs();
    final hours = absoluteMinutes ~/ 60;
    final remainder = absoluteMinutes % 60;
    return 'UTC$sign${hours.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
  }

  Widget _buildMetricCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    final nextReminderPreview = _nextReminderPreview;
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Central de notificações',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ajuste a cadência, o horário e a permissão dos lembretes para manter o ritmo dos depósitos.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(
                    _notificationsEnabled ? Icons.notifications_active : Icons.pause,
                    size: 18,
                  ),
                  label: Text(_notificationsEnabled ? 'Ativado' : 'Pausado'),
                ),
                Chip(
                  avatar: const Icon(Icons.schedule, size: 18),
                  label: Text(_frequencyLabel),
                ),
                Chip(
                  avatar: const Icon(Icons.access_time, size: 18),
                  label: Text(_formatClock(_preferredTime)),
                ),
                if (_uid != null)
                  Chip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: const Text('Perfil conectado'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (nextReminderPreview != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available_outlined),
                title: const Text('Próximo envio previsto'),
                subtitle: Text(_formatDateTime(nextReminderPreview)),
              )
            else
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_busy_outlined),
                title: const Text('Próximo envio previsto'),
                subtitle: const Text('As notificações estão pausadas.'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsCard() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Controles principais',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _notificationsEnabled,
              onChanged: (value) {
                setState(() {
                  _notificationsEnabled = value;
                });
              },
              title: const Text('Ativar lembretes inteligentes'),
              subtitle: const Text(
                'Desative aqui para pausar o agendamento e as ações automáticas.',
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _frequency,
              decoration: const InputDecoration(
                labelText: 'Frequência',
                border: OutlineInputBorder(),
              ),
              items: _frequencyLabels.entries
                  .map(
                    (entry) => DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _frequency = value;
                });
              },
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.access_time_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Horário preferido'),
                            const SizedBox(height: 4),
                            Text(
                              'As notificações são priorizadas para ${_formatClock(_preferredTime)}.',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _pickPreferredTime,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Alterar'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lock_outline),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Permissão do sistema'),
                            const SizedBox(height: 4),
                            Text(
                              _canRequestSystemPermission
                                  ? 'Solicite a permissão quando quiser liberar notificações nativas.'
                                  : 'Neste dispositivo, a permissão do sistema é tratada pelo fluxo local.',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: _permissionRequestInFlight
                          ? null
                          : _requestGuidedPermission,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Solicitar'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _saving ? null : _restoreDefaults,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Restaurar padrão'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Perfil e engajamento',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
              childAspectRatio: 1.55,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildMetricCard('Sequência', '${_profile.streakDays} dias', Icons.local_fire_department_outlined),
                _buildMetricCard('Ignorados', _profile.ignoredCount.toString(), Icons.do_not_disturb_on_outlined),
                _buildMetricCard('Aberturas', _profile.openCount.toString(), Icons.touch_app_outlined),
                _buildMetricCard('Depósitos', _profile.totalDeposits.toString(), Icons.savings_outlined),
                _buildMetricCard('Grupo A/B', _profile.abBucket == 0 ? 'A' : 'B', Icons.science_outlined),
                _buildMetricCard('Fuso', _formatUtcOffset(_profile.timezoneOffsetMinutes), Icons.public_outlined),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Último depósito'),
              subtitle: Text(_formatDateTime(_profile.lastDepositAt)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Último lembrete'),
              subtitle: Text(_formatDateTime(_profile.lastReminderAt)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.open_in_new_outlined),
              title: const Text('Última abertura'),
              subtitle: Text(_formatDateTime(_profile.lastOpenedAt)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_note_outlined),
              title: const Text('Próximo envio salvo'),
              subtitle: Text(_formatDateTime(_profile.nextSendAt)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterCard() {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ferramentas rápidas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _permissionRequestInFlight
                  ? null
                  : _requestGuidedPermission,
              icon: const Icon(Icons.notification_add_outlined),
              label: const Text('Ativar com explicação'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _canRequestSystemPermission && !_permissionRequestInFlight
                  ? _requestSystemPermission
                  : null,
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Solicitar permissão do sistema'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          IconButton(
            tooltip: 'Recarregar',
            onPressed: _loading ? null : _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _uid == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_circle_outlined, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Faça login para gerenciar as notificações.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Voltar'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderCard(),
                      const SizedBox(height: 12),
                      _buildControlsCard(),
                      const SizedBox(height: 12),
                      _buildStatsCard(),
                      const SizedBox(height: 12),
                      _buildFooterCard(),
                      const SizedBox(height: 96),
                    ],
                  ),
                ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _savePreferences,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Salvando...' : 'Salvar alterações'),
          ),
        ),
      ),
    );
  }
}
