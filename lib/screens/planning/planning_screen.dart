import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

part 'models/planning_mission.dart';
part 'widgets/planning_timeline.dart';

class PlanningScreen extends StatelessWidget {
  PlanningScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) => _PlanningContent(apiClient: apiClient);
}

class _PlanningContent extends StatefulWidget {
  const _PlanningContent({required this.apiClient});

  final ApiClient apiClient;

  @override
  State<_PlanningContent> createState() => _PlanningContentState();
}

class _PlanningContentState extends State<_PlanningContent> {
  int _selectedDay = 1;
  int _weekOffset = 0;
  Object? _missions;
  bool _isLoading = true;

  static const _dayShortNames = [
    'Lun',
    'Mar',
    'Mer',
    'Jeu',
    'Ven',
    'Sam',
    'Dim',
  ];

  static const _dayFullNames = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  static const _monthShort = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juill.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  static const _monthFull = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  DateTime get _weekMonday {
    final now = DateTime.now();
    final currentMonday =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    return currentMonday.add(Duration(days: _weekOffset * 7));
  }

  List<(String, String)> get _days {
    final mon = _weekMonday;
    return List.generate(7, (i) {
      final d = mon.add(Duration(days: i));
      return (_dayShortNames[i], '${d.day}');
    });
  }

  String _weekRangeLabel() {
    final start = _weekMonday;
    final end = start.add(const Duration(days: 6));
    if (start.month == end.month) {
      return '${start.day} – ${end.day} ${_monthShort[end.month - 1]} ${end.year}';
    }
    return '${start.day} ${_monthShort[start.month - 1]} – ${end.day} ${_monthShort[end.month - 1]} ${end.year}';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final response =
          await widget.apiClient.getJson('/api/v1/technician/missions/');
      if (!mounted) return;
      setState(() {
        _missions = response;
        _isLoading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final backendMissions = _missionRows();
    return AppShell(
      activeSection: NavSection.planning,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(isDesktop ? 32 : AppSpacing.pageMargin),
          children: [
            Row(
              children: [
                if (Navigator.canPop(context)) ...[
                  const AppBackButton(),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mon planning',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        'Organisez votre semaine',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 390,
                            child: Column(
                              children: [
                                _calendarCard(context),
                                const SizedBox(height: 16),
                                _availabilityCard(context),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: _dayScheduleCard(
                              context,
                              backendMissions,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _calendarCard(context),
                          const SizedBox(height: 16),
                          _dayScheduleCard(context, backendMissions),
                          const SizedBox(height: 16),
                          _availabilityCard(context),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendarCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Semaine précédente',
                  onPressed: () => setState(() => _weekOffset--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  _weekRangeLabel(),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                IconButton(
                  tooltip: 'Semaine suivante',
                  onPressed: () => setState(() => _weekOffset++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(_days.length, (index) {
                final selected = index == _selectedDay;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedDay = index),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryNavy
                            : index == 6
                                ? AppColors.surfaceBg
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _days[index].$1,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: selected
                                      ? Colors.white70
                                      : AppColors.textSecondary,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _days[index].$2,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textMain,
                                ),
                          ),
                          if (selected) ...[
                            const SizedBox(height: 4),
                            const Icon(
                              Icons.circle,
                              size: 6,
                              color: AppColors.aquaAccent,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedDayLabel(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                Text(
                  '${_missionRowsForDay().length + 3} rendez-vous',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: AppColors.aquaInk),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _selectedDayLabel() {
    final d = _weekMonday.add(Duration(days: _selectedDay));
    return '${_dayFullNames[_selectedDay]} ${d.day} ${_monthFull[d.month - 1]} ${d.year}';
  }

  Widget _availabilityCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Mes disponibilités',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Lun – Sam',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: AppColors.aquaInk),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Plages disponibles',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '08:00 – 18:00',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Jours indisponibles',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'Dimanche',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Mes disponibilités'),
                  content: const Text(
                    'Disponibilités actuelles : lundi au samedi, '
                    'de 08:00 à 18:00.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Fermer'),
                    ),
                  ],
                ),
              ),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text('Modifier mes disponibilités'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayScheduleCard(
    BuildContext context,
    List<_PlanningMission> backendMissions,
  ) {
    final dayMissions = _missionRowsForDay();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Horaire du jour',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              _PlanningTimeline(
                missions: dayMissions.isEmpty && _selectedDay == 1
                    ? backendMissions
                    : dayMissions,
              ),
          ],
        ),
      ),
    );
  }

  List<_PlanningMission> _missionRowsForDay() {
    final missions = _missionRows();
    if (_selectedDay != 1) return const [];
    return missions;
  }

  List<_PlanningMission> _missionRows() {
    Object? payload = _missions;
    if (payload is Map<String, dynamic>) {
      final envelope = payload;
      for (final key in ['results', 'missions', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    if (payload is! List) return const [];
    return payload.whereType<Map<String, dynamic>>().map((mission) {
      final id = _planningText(mission, [
            'reference',
            'ref',
            'bookingReference',
            'id',
          ]) ??
          'Mission';
      final client = _planningNestedText(mission, [
            'clientName',
            'customerName',
            'fullName',
            'name',
          ]) ??
          'Client';
      final vehicle = _planningNestedText(mission, [
            'vehicleName',
            'brand',
            'make',
            'model',
          ]) ??
          'Véhicule';
      final service = _planningNestedText(mission, [
            'serviceName',
            'service',
            'title',
            'name',
          ]) ??
          'Prestation';
      final status = _planningStatus(
        _planningText(mission, ['status', 'state', 'missionStatus']),
      );
      final schedule = _planningText(mission, [
            'scheduledAt',
            'scheduled_at',
            'scheduledDate',
            'scheduled_date',
            'date',
          ]) ??
          '10:30';
      final time = schedule.contains('T')
          ? schedule.split('T').last.substring(0, 5)
          : (schedule.contains(' ') ? schedule.split(' ').last : schedule);
      return _PlanningMission(
        reference: id,
        client: client,
        detail: '$vehicle · $service',
        status: status,
        time: time.length >= 5 ? time.substring(0, 5) : '10:30',
        duration: '90 min',
      );
    }).toList();
  }

  String? _planningNestedText(
    Map<String, dynamic> mission,
    List<String> keys,
  ) {
    for (final value in mission.values) {
      if (value is Map<String, dynamic>) {
        final nested = _planningText(value, keys);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String? _planningText(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
    }
    return null;
  }

  String _planningStatus(String? status) {
    final normalized =
        status?.toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
    return switch (normalized) {
      'completed' ||
      'complete' ||
      'done' ||
      'terminée' ||
      'terminee' =>
        'Terminée',
      'in-progress' || 'started' || 'sur-place' || 'en-cours' => 'En cours',
      'en-route' || 'travelling' => 'En route',
      _ => 'Assignée',
    };
  }
}
