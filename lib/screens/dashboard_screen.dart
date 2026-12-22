import 'dart:async';

import 'package:flutter/material.dart';

import '../routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class DashboardScreen extends StatefulWidget {
  DashboardScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _metricSpecs = [
    (
      label: 'Missions terminées',
      keys: [
        'completedMissions',
        'missionsCompleted',
        'completedToday',
        'completedCount',
      ],
      icon: Icons.task_alt_rounded,
      suffix: '',
    ),
    (
      label: 'Gains du jour',
      keys: [
        'todayEarnings',
        'earningsToday',
        'dailyEarnings',
        'earningsTodayCad',
      ],
      icon: Icons.payments_outlined,
      suffix: ' \$',
    ),
    (
      label: 'Pourboires',
      keys: ['todayTips', 'tipsToday', 'dailyTips'],
      icon: Icons.volunteer_activism_outlined,
      suffix: ' \$',
    ),
    (
      label: 'Note moyenne',
      keys: ['averageRating', 'rating', 'technicianRating'],
      icon: Icons.star_rounded,
      suffix: ' ★',
    ),
  ];

  Object? _dashboard;
  Object? _finances;
  Object? _missions;
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDashboard());
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
    });
    final results = await Future.wait([
      _loadEndpoint('/api/v1/technician/dashboard/'),
      _loadEndpoint('/api/v1/auth/me/'),
      _loadEndpoint('/api/v1/technician/missions/'),
      _loadEndpoint('/api/v1/technician/finances/'),
    ]);
    final dashboard = results[0];
    final profileResult = results[1];
    final missions = results[2];
    final finances = results[3];
    if (!mounted) return;

    final profile =
        profileResult.data == null ? null : _asMap(profileResult.data);
    setState(() {
      _dashboard = dashboard.data;
      _profile = profile;
      _missions = missions.data;
      _finances = finances.data;
      _isLoading = false;
    });
  }

  Future<({Object? data, String? error})> _loadEndpoint(String path) async {
    try {
      final data = await widget.apiClient.getJson(path);
      if (data == null) {
        return (data: null, error: 'Le serveur n’a renvoyé aucune donnée.');
      }
      return (data: data, error: null);
    } on ApiException catch (error) {
      return (data: null, error: error.message);
    } on FormatException catch (error) {
      return (data: null, error: error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 960 ? 4 : 2;
    final name = _profile == null ? 'Jean' : _profileName(_profile!) ?? 'Jean';

    return AppShell(
      activeSection: NavSection.dashboard,
      child: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: width >= 960 ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bonjour, $name 👋',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Prêt pour vos interventions ?',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.pushNamed(
                            context,
                            AppRoutes.notifications,
                          ),
                          icon: const Icon(Icons.notifications_outlined),
                        ),
                        IconButton(
                          tooltip: 'Actualiser',
                          onPressed: _isLoading ? null : _loadDashboard,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildDashboardData(context, crossAxisCount),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardData(BuildContext context, int crossAxisCount) {
    const fallbackValues = ['4', '189,00 \$', '24,00 \$', '4,9 ★'];
    final cards = <Widget>[];
    var metricIndex = 0;
    for (final metric in _metricSpecs) {
      var value = _findValue(_dashboard, metric.keys) ??
          _findValue(_finances, metric.keys);
      if (metric.label == 'Missions terminées' && value == null) {
        value = _missionList()
            .where((mission) => _isCompleted(_missionStatus(mission)))
            .length;
      }
      if (value == null) {
        cards.add(
          _DashboardMetric(
            label: metric.label,
            value: fallbackValues[metricIndex],
            icon: metric.icon,
          ),
        );
        metricIndex++;
        continue;
      }
      cards.add(
        _DashboardMetric(
          label: metric.label,
          value: '${_formatValue(value)}${metric.suffix}',
          icon: metric.icon,
        ),
      );
      metricIndex++;
    }

    final activeMission = _findMap(_dashboard, ['activeMission']) ??
        _missionList().cast<Map<String, dynamic>?>().firstWhere(
              (mission) =>
                  mission != null && _isActive(_missionStatus(mission)),
              orElse: () => null,
            );
    final width = MediaQuery.sizeOf(context).width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AdaptiveStatGrid(columns: crossAxisCount, cards: cards),
        const SizedBox(height: 20),
        if (width >= 960)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _buildAvailabilityCard(context),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 7,
                child: activeMission == null
                    ? _buildStaticActiveMission(context)
                    : _buildActiveMission(context, activeMission),
              ),
            ],
          )
        else
          Column(
            children: [
              _buildAvailabilityCard(context),
              const SizedBox(height: 16),
              activeMission == null
                  ? _buildStaticActiveMission(context)
                  : _buildActiveMission(context, activeMission),
            ],
          ),
        const SizedBox(height: 20),
        if (width >= 960)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: _buildStaticWeeklySummary(context)),
              const SizedBox(width: 24),
              Expanded(flex: 5, child: _buildStaticRecentActivity(context)),
            ],
          )
        else
          Column(
            children: [
              _buildStaticWeeklySummary(context),
              const SizedBox(height: 16),
              _buildStaticRecentActivity(context),
            ],
          ),
      ],
    );
  }

  Widget _buildAvailabilityCard(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 172),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Statut de disponibilité',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: Colors.white70),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryNavy,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 8, color: AppColors.success),
                    const SizedBox(width: 6),
                    Text(
                      'En service',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'En service / Hors ligne',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Visible pour les nouvelles demandes',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: true,
                onChanged: (_) {},
                activeThumbColor: AppColors.aquaAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStaticActiveMission(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Mission en cours',
                    style: Theme.of(context).textTheme.titleMedium),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    'RL-2026-0842',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: const [
                  Text('Client : Sophie Martin'),
                  Text('Véhicule : BMW Série 3'),
                  Text('Adresse : Montréal, Québec'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Progression',
                    style: Theme.of(context).textTheme.labelSmall),
                Text('65 %', style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: 0.65,
              minHeight: 8,
              backgroundColor: AppColors.aquaLight,
              color: AppColors.aquaAccent,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.missionDetail),
              icon: const Icon(Icons.arrow_forward_rounded,
                  color: AppColors.aquaAccent),
              iconAlignment: IconAlignment.end,
              label: const Text('Voir la mission'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaticWeeklySummary(BuildContext context) {
    final bars = [48.0, 68.0, 55.0, 82.0, 64.0, 92.0, 76.0];
    final labels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Résumé de la semaine',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('Gains des 7 derniers jours',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                Text('1 142,00 \$',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: bars[index] / 100,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: index == 6
                                        ? AppColors.primaryNavy
                                        : AppColors.aquaLight,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(labels[index],
                              style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaticRecentActivity(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Activité récente',
                style: Theme.of(context).textTheme.titleMedium),
            const Divider(height: 24),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_circle, color: AppColors.aquaInk),
              title: Text('Mission RL-2026-0841 terminée'),
              subtitle: Text('Lavage complet · Laval · Il y a 42 min'),
            ),
            const Divider(height: 1),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.paid, color: AppColors.success),
              title: Text('Pourboire reçu de 12,00 \$'),
              subtitle: Text('Client : Marc Tremblay · Il y a 1 h 15'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveMission(
    BuildContext context,
    Map<String, dynamic> mission,
  ) {
    final reference = _readText(
          mission,
          ['reference', 'ref', 'bookingReference', 'bookingId', 'id'],
        ) ??
        'RL-2026-0842';
    final client = _missionValue(
        mission, ['clientName', 'client_name', 'customerName', 'client']);
    final vehicle = _missionValue(
        mission, ['vehicleName', 'vehicle_name', 'vehicle', 'car']);
    final address = _missionValue(
        mission, ['address', 'serviceAddress', 'location', 'formattedAddress']);
    final progressValue = _findValue(
      mission,
      ['progress', 'progressPercent', 'completion', 'completionPercent'],
    );
    final progress = progressValue is num
        ? progressValue.toDouble().clamp(0, 100) / 100
        : 0.65;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Mission en cours',
                    style: Theme.of(context).textTheme.titleMedium),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(reference,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text('Client : ${client ?? 'Sophie Martin'}'),
                  Text('Véhicule : ${vehicle ?? 'BMW Série 3'}'),
                  Text('Adresse : ${address ?? 'Montréal, Québec'}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Progression',
                    style: Theme.of(context).textTheme.labelSmall),
                Text('${(progress * 100).round()} %',
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.aquaLight,
              color: AppColors.aquaAccent,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.missionDetail,
                arguments: reference,
              ),
              icon: const Icon(Icons.arrow_forward_rounded,
                  color: AppColors.aquaAccent),
              iconAlignment: IconAlignment.end,
              label: const Text('Voir la mission'),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _missionList() {
    Object? payload = _missions;
    final envelope = payload;
    if (envelope is Map<String, dynamic>) {
      for (final key in ['results', 'missions', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    if (payload is List) {
      return payload.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  String? _missionStatus(Map<String, dynamic> mission) =>
      _readText(mission, ['status', 'state', 'missionStatus']);

  bool _isCompleted(String? status) {
    final normalized = status?.toLowerCase().replaceAll('_', '-') ?? '';
    return ['completed', 'complete', 'done', 'terminée', 'terminee']
        .contains(normalized);
  }

  bool _isActive(String? status) {
    final normalized = status?.toLowerCase().replaceAll('_', '-') ?? '';
    return [
      'assigned',
      'accepted',
      'en-route',
      'in-progress',
      'started',
      'sur-place',
      'assignée',
      'assignee',
      'en cours',
    ].contains(normalized);
  }

  String? _missionValue(Map<String, dynamic> mission, List<String> keys) {
    Object? value;
    for (final key in keys) {
      if (mission[key] != null) {
        value = mission[key];
        break;
      }
    }
    value ??= _findValue(mission, keys);
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    if (value is Map<String, dynamic>) {
      return _readText(value, [
        'fullName',
        'fullname',
        'name',
        'title',
        'label',
        'street',
        'formattedAddress',
      ]);
    }
    return null;
  }

  String? _profileName(Map<String, dynamic> profile) {
    final fullName = _readText(profile, ['fullName', 'fullname', 'name']);
    if (fullName != null) return fullName;
    final firstName = _readText(profile, ['firstName', 'first_name']);
    final lastName = _readText(profile, ['lastName', 'last_name']);
    final parts = [firstName, lastName].whereType<String>().toList();
    return parts.isEmpty ? null : parts.join(' ');
  }

  Object? _findValue(Object? source, List<String> keys, [int depth = 0]) {
    if (depth > 4) return null;
    final normalizedKeys = keys.map(_normalizeKey).toSet();
    if (source is Map<String, dynamic>) {
      for (final entry in source.entries) {
        if (normalizedKeys.contains(_normalizeKey(entry.key)) &&
            entry.value is! Map &&
            entry.value is! List) {
          return entry.value;
        }
      }
      for (final value in source.values) {
        final result = _findValue(value, keys, depth + 1);
        if (result != null) return result;
      }
    } else if (source is List) {
      for (final value in source) {
        final result = _findValue(value, keys, depth + 1);
        if (result != null) return result;
      }
    }
    return null;
  }

  Map<String, dynamic>? _findMap(Object? source, List<String> keys,
      [int depth = 0]) {
    if (depth > 4 || source is! Map<String, dynamic>) return null;
    final normalizedKeys = keys.map(_normalizeKey).toSet();
    for (final entry in source.entries) {
      if (normalizedKeys.contains(_normalizeKey(entry.key)) &&
          entry.value is Map<String, dynamic>) {
        return entry.value as Map<String, dynamic>;
      }
    }
    for (final value in source.values) {
      final result = _findMap(value, keys, depth + 1);
      if (result != null) return result;
    }
    return null;
  }

  Map<String, dynamic>? _asMap(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    for (final key in ['user', 'profile', 'data']) {
      if (value[key] is Map<String, dynamic>) {
        return value[key] as Map<String, dynamic>;
      }
    }
    return value;
  }

  String? _readText(Map<String, dynamic> source, List<String> keys) {
    final value = _findValue(source, keys);
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return null;
  }

  String _formatValue(Object value) {
    if (value is bool) return value ? 'Oui' : 'Non';
    if (value is double) return value.toStringAsFixed(2);
    return value.toString();
  }

  String _normalizeKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: AppColors.aquaInk),
              Text(value, style: Theme.of(context).textTheme.headlineMedium),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}

class _AdaptiveStatGrid extends StatelessWidget {
  const _AdaptiveStatGrid({required this.columns, required this.cards});

  final int columns;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += columns) {
      final rowChildren = <Widget>[];
      for (var j = 0; j < columns; j++) {
        final idx = i + j;
        rowChildren.add(
          Expanded(
            child: idx < cards.length ? cards[idx] : const SizedBox.shrink(),
          ),
        );
        if (j < columns - 1) rowChildren.add(const SizedBox(width: 12));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowChildren,
          ),
        ),
      );
      if (i + columns < cards.length) rows.add(const SizedBox(height: 12));
    }
    return Column(children: rows);
  }
}
