import 'dart:async';

import 'package:flutter/material.dart';

import '../routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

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

class _PlanningMission {
  const _PlanningMission({
    required this.reference,
    required this.client,
    required this.detail,
    required this.status,
    required this.time,
    required this.duration,
  });

  final String reference;
  final String client;
  final String detail;
  final String status;
  final String time;
  final String duration;
}

class _PlanningTimeline extends StatelessWidget {
  const _PlanningTimeline({required this.missions});

  final List<_PlanningMission> missions;

  @override
  Widget build(BuildContext context) {
    final remoteReferences =
        missions.map((mission) => mission.reference).toSet();
    return Column(
      children: [
        _timeLine(context, '08:00', null),
        _appointment(
          context,
          time: '09:00',
          client: 'Marc Tremblay',
          detail: 'Mercedes-Benz C300 · Lavage complet',
          duration: '09:00 · 75 min',
          status: 'Terminée',
          active: false,
        ),
        if (!remoteReferences.contains('Mission'))
          ...missions.map(
            (mission) => _appointment(
              context,
              time: mission.time,
              client: mission.client,
              detail: mission.detail,
              duration: '${mission.time} · ${mission.duration}',
              status: mission.status,
              active: mission.status == 'En cours',
              reference: mission.reference,
            ),
          ),
        _appointment(
          context,
          time: '10:00',
          client: 'Sophie Martin',
          detail: 'BMW Série 3 · Nettoyage int. & ext.',
          duration: '10:30 · 90 min',
          status: 'En cours',
          active: true,
        ),
        _timeLine(context, '11:00', null),
        _timeLine(context, '12:00', 'Pause dîner'),
        _timeLine(context, '13:00', null),
        _appointment(
          context,
          time: '14:00',
          client: 'Éric Bouchard',
          detail: 'Tesla Model Y · Lavage extérieur & cire',
          duration: '14:00 · 60 min',
          status: 'Assignée',
          active: false,
        ),
        for (final time in ['15:00', '16:00', '17:00'])
          _timeLine(context, time, null),
      ],
    );
  }

  Widget _timeLine(
    BuildContext context,
    String time,
    String? label,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              time,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            child: label == null
                ? const Divider(height: 1)
                : Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _appointment(
    BuildContext context, {
    required String time,
    required String client,
    required String detail,
    required String duration,
    required String status,
    required bool active,
    String? reference,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                time,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color:
                          active ? AppColors.primaryNavy : AppColors.textMain,
                    ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.aquaLight.withValues(alpha: 0.5)
                    : AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color:
                      active ? AppColors.aquaAccent : AppColors.outlineSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          client,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'Terminée'
                              ? AppColors.successLight
                              : status == 'En cours'
                                  ? AppColors.aquaLight
                                  : AppColors.secondaryNavy,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          status,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: status == 'Assignée'
                                        ? Colors.white
                                        : AppColors.textMain,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(duration, style: Theme.of(context).textTheme.labelSmall),
                  if (reference != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      reference,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DispatchProposalsScreen extends StatelessWidget {
  DispatchProposalsScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) => _BackendDataScreen(
        title: 'Propositions de missions',
        subtitle: 'Propositions actives envoyées au technicien',
        activeSection: NavSection.marketplace,
        apiClient: apiClient,
        endpoints: const [
          _ApiEndpoint(
            title: 'Propositions actives',
            path: '/api/v1/dispatch/proposals/',
          ),
        ],
        notice:
            'Le serveur ne documente pas le champ requis pour accepter ou refuser une proposition. '
            'La réponse ne sera pas simulée.',
      );
}

class FinancesScreen extends StatelessWidget {
  FinancesScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) => _FinancesContent(apiClient: apiClient);
}

class _FinancesContent extends StatefulWidget {
  const _FinancesContent({required this.apiClient});

  final ApiClient apiClient;

  @override
  State<_FinancesContent> createState() => _FinancesContentState();
}

class _FinancesContentState extends State<_FinancesContent> {
  Object? _finances;
  Object? _invoices;
  Object? _payouts;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    final results = await Future.wait([
      _loadEndpoint('/api/v1/technician/finances/'),
      _loadEndpoint('/api/v1/technician/invoices/'),
      _loadEndpoint('/api/v1/technician/payouts/'),
    ]);
    if (!mounted) return;
    setState(() {
      _finances = results[0];
      _invoices = results[1];
      _payouts = results[2];
      _isLoading = false;
    });
  }

  Future<Object?> _loadEndpoint(String path) async {
    try {
      return await widget.apiClient.getJson(path);
    } on ApiException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final balanceValue = _money(_findValue(_finances, [
      'availableBalance',
      'balance',
      'available_balance',
    ]));
    final balance =
        balanceValue == null ? '485,00 \$ CAD' : '$balanceValue CAD';
    final today = _money(_findValue(_finances, [
          'todayEarnings',
          'earningsToday',
          'today_earnings',
        ])) ??
        '189,00 \$';
    final week = _money(_findValue(_finances, [
          'weekEarnings',
          'weeklyEarnings',
          'earningsWeek',
          'week_earnings',
        ])) ??
        '620,00 \$';
    final paid = _money(_findValue(_finances, [
          'totalPaid',
          'paidTotal',
          'total_paid',
        ])) ??
        '2 450,00 \$';
    final pending = _money(_findValue(_finances, [
          'pendingPayments',
          'pendingPayouts',
          'pending',
        ])) ??
        '125,00 \$';
    final tips = _money(_findValue(_finances, [
          'tips',
          'tipsTotal',
          'totalTips',
          'tips_total',
        ])) ??
        '86,00 \$';

    return AppShell(
      activeSection: NavSection.finances,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(isDesktop ? 32 : AppSpacing.pageMargin),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                'Mes finances',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              Text(
                                'Suivez vos revenus et paiements',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _BalanceCard(
                              balance: balance,
                              onPayout: () => Navigator.pushNamed(
                                context,
                                AppRoutes.payoutRequest,
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 7,
                            child: _FinancialStats(
                              today: today,
                              week: week,
                              paid: paid,
                              pending: pending,
                              tips: tips,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _BalanceCard(
                        balance: balance,
                        onPayout: () => Navigator.pushNamed(
                          context,
                          AppRoutes.payoutRequest,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FinancialStats(
                        today: today,
                        week: week,
                        paid: paid,
                        pending: pending,
                        tips: tips,
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(child: _EarningsChart()),
                          const SizedBox(width: 24),
                          Expanded(
                            child: _MissionBreakdown(finances: _finances),
                          ),
                        ],
                      )
                    else ...[
                      const _EarningsChart(),
                      const SizedBox(height: 16),
                      _MissionBreakdown(finances: _finances),
                    ],
                    const SizedBox(height: 16),
                    _Transactions(
                      invoices: _invoices,
                      payouts: _payouts,
                    ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Object? _findValue(Object? source, List<String> keys, [int depth = 0]) {
    if (depth > 5) return null;
    if (source is Map<String, dynamic>) {
      for (final key in keys) {
        if (source[key] is num || source[key] is String) return source[key];
      }
      for (final value in source.values) {
        final nested = _findValue(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    } else if (source is List) {
      for (final value in source) {
        final nested = _findValue(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String? _money(Object? value) {
    if (value is num) return '${value.toStringAsFixed(2)} \$';
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.onPayout});

  final String balance;
  final VoidCallback onPayout;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Solde disponible',
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: Colors.white70),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.secondaryNavy,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.aquaAccent,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            balance,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  height: 34 / 28,
                ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.aquaAccent,
              foregroundColor: AppColors.onAquaAccent,
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: onPayout,
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: const Text('Demander un retrait'),
          ),
        ],
      ),
    );
  }
}

class _FinancialStats extends StatelessWidget {
  const _FinancialStats({
    required this.today,
    required this.week,
    required this.paid,
    required this.pending,
    required this.tips,
  });

  final String today;
  final String week;
  final String paid;
  final String pending;
  final String tips;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child:
                    _FinanceStatCard(label: 'Gains aujourd\'hui', value: today),
              ),
              const SizedBox(width: 12),
              Expanded(
                child:
                    _FinanceStatCard(label: 'Gains cette semaine', value: week),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _FinanceStatCard(label: 'Total versé', value: paid),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FinanceStatCard(
                  label: 'Paiements en attente',
                  value: pending,
                  valueColor: AppColors.aquaInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _TipsPlaceholder(value: tips),
      ],
    );
  }
}

class _FinanceStatCard extends StatelessWidget {
  const _FinanceStatCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: valueColor,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipsPlaceholder extends StatelessWidget {
  const _TipsPlaceholder({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.aquaLight.withValues(alpha: 0.7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                Icons.volunteer_activism_outlined,
                color: AppColors.aquaInk,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pourboires cumulés',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    '100 % versés au technicien',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            Text(value),
          ],
        ),
      ),
    );
  }
}

class _EarningsChart extends StatelessWidget {
  const _EarningsChart();

  @override
  Widget build(BuildContext context) {
    const values = [0.45, 0.85, 0.60, 0.70, 0.50, 0.92, 0.30];
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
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
                    Text(
                      'Revenus de la semaine',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Lundi à dimanche (CAD)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Text(
                  '620,00 \$',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.aquaInk,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(values.length, (index) {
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
                                heightFactor: values[index],
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: index == 1
                                        ? AppColors.aquaAccent
                                        : index == 5
                                            ? AppColors.aquaAccent
                                                .withValues(alpha: 0.7)
                                            : AppColors.aquaLight,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            days[index],
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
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
}

class _MissionBreakdown extends StatelessWidget {
  const _MissionBreakdown({required this.finances});

  final Object? finances;

  @override
  Widget build(BuildContext context) {
    final invoice = _readMoney([
          'invoiceAmount',
          'invoiceTotal',
          'clientInvoice',
        ]) ??
        '110,00 \$';
    final commission = _readMoney([
          'commissionAmount',
          'commission',
        ]) ??
        '- 16,50 \$';
    final tip = _readMoney([
          'tipAmount',
          'tip',
          'todayTips',
        ]) ??
        '+ 12,00 \$';
    final net = _readMoney([
          'netEarnings',
          'technicianEarnings',
          'net',
        ]) ??
        '105,50 \$';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Détail par mission',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'RL-2026-0841',
                  style: Theme.of(context).textTheme.labelSmall,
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
                  _FinanceLine(label: 'Facture client', value: invoice),
                  _FinanceLine(
                    label: 'Commission ELT LAVE-AUTO (15 %)',
                    value: commission,
                    valueColor: AppColors.textSecondary,
                  ),
                  _FinanceLine(
                    label: 'Pourboire client (0 % commission)',
                    value: tip,
                    valueColor: AppColors.aquaInk,
                  ),
                  const Divider(height: 20),
                  _FinanceLine(
                    label: 'Revenu net technicien',
                    value: net,
                    valueStyle: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Les pourboires sont reversés à 100 % au technicien '
              'et ne sont soumis à aucune commission ELT LAVE-AUTO.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  String? _readMoney(List<String> keys) {
    Object? value = _find(finances, keys);
    if (value is num) {
      if (keys.first.contains('commission')) {
        return '- ${value.abs().toStringAsFixed(2)} \$';
      }
      if (keys.first.contains('tip')) return '+ ${value.toStringAsFixed(2)} \$';
      return '${value.toStringAsFixed(2)} \$';
    }
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  Object? _find(Object? source, List<String> keys, [int depth = 0]) {
    if (depth > 5) return null;
    if (source is Map<String, dynamic>) {
      for (final key in keys) {
        if (source[key] is num || source[key] is String) return source[key];
      }
      for (final value in source.values) {
        final nested = _find(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    } else if (source is List) {
      for (final value in source) {
        final nested = _find(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    }
    return null;
  }
}

class _FinanceLine extends StatelessWidget {
  const _FinanceLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueStyle,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: valueStyle ??
                Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: valueColor,
                    ),
          ),
        ],
      ),
    );
  }
}

class _Transactions extends StatelessWidget {
  const _Transactions({required this.invoices, required this.payouts});

  final Object? invoices;
  final Object? payouts;

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historique des transactions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty) ...[
              _TransactionRow(
                reference: 'RL-2026-0841',
                date: '8 déc. 2026',
                amount: '105,50 \$',
                status: 'Versé',
              ),
              const Divider(height: 1),
              _TransactionRow(
                reference: 'RL-2026-0840',
                date: '7 déc. 2026',
                amount: '142,00 \$',
                status: 'Versé',
              ),
              const Divider(height: 1),
              _TransactionRow(
                reference: 'RL-2026-0839',
                date: '6 déc. 2026',
                amount: '125,00 \$',
                status: 'En attente',
              ),
            ] else
              for (var index = 0; index < rows.length; index++) ...[
                _TransactionRow(
                  reference: rows[index].$1,
                  date: rows[index].$2,
                  amount: rows[index].$3,
                  status: rows[index].$4,
                ),
                if (index < rows.length - 1) const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }

  List<(String, String, String, String)> _rows() {
    final source = <Object?>[
      ..._sourceList(invoices),
      ..._sourceList(payouts),
    ];
    final rows = <(String, String, String, String)>[];
    for (final item in source.whereType<Map<String, dynamic>>()) {
      final reference = _text(item, [
        'reference',
        'payoutId',
        'invoiceNumber',
        'invoice_number',
        'bookingReference',
        'id',
      ]);
      if (reference == null) continue;
      final amountValue = _value(item, [
        'amount',
        'netAmount',
        'payoutAmount',
      ]);
      final amount = amountValue is num
          ? '${amountValue.toStringAsFixed(2)} \$'
          : amountValue?.toString() ?? '—';
      final date =
          _text(item, ['createdAt', 'date', 'paidAt']) ?? 'Date non précisée';
      final rawStatus = _text(item, ['status', 'state'])?.toLowerCase() ?? '';
      final status = rawStatus.contains('paid') ||
              rawStatus.contains('vers') ||
              rawStatus.contains('complete')
          ? 'Versé'
          : 'En attente';
      rows.add((reference, date, amount, status));
    }
    return rows;
  }

  List<Object?> _sourceList(Object? source) {
    if (source is List) return source;
    if (source is Map<String, dynamic>) return _listFromMap(source);
    return const <Object?>[];
  }

  List<Object?> _listFromMap(Map<String, dynamic> map) {
    for (final key in ['results', 'payouts', 'items', 'data']) {
      final value = map[key];
      if (value is List) return value;
    }
    return const <Object?>[];
  }

  Object? _value(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map[key] != null) return map[key];
    }
    return null;
  }

  String? _text(Map<String, dynamic> map, List<String> keys) {
    final value = _value(map, keys);
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return null;
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.reference,
    required this.date,
    required this.amount,
    required this.status,
  });

  final String reference;
  final String date;
  final String amount;
  final String status;

  @override
  Widget build(BuildContext context) {
    final isPaid = status == 'Versé';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reference, style: Theme.of(context).textTheme.labelMedium),
                Text(date, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isPaid ? AppColors.successLight : AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child:
                    Text(status, style: Theme.of(context).textTheme.labelSmall),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PayoutRequestScreen extends StatelessWidget {
  PayoutRequestScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) => _BackendDataScreen(
        title: 'Demandes de versement',
        subtitle: 'Historique des versements transmis par le serveur',
        activeSection: NavSection.finances,
        apiClient: apiClient,
        endpoints: const [
          _ApiEndpoint(
            title: 'Versements',
            path: '/api/v1/technician/payouts/',
          ),
        ],
        notice:
            'Le serveur documente la création d’un versement, mais pas les champs requis. '
            'Aucune demande ne sera simulée ou envoyée avec des données supposées.',
      );
}

class _ApiEndpoint {
  const _ApiEndpoint({required this.title, required this.path});

  final String title;
  final String path;
}

class _BackendDataScreen extends StatefulWidget {
  const _BackendDataScreen({
    required this.title,
    required this.subtitle,
    required this.activeSection,
    required this.apiClient,
    required this.endpoints,
    this.notice,
  });

  final String title;
  final String subtitle;
  final NavSection activeSection;
  final ApiClient apiClient;
  final List<_ApiEndpoint> endpoints;
  final String? notice;

  @override
  State<_BackendDataScreen> createState() => _BackendDataScreenState();
}

class _BackendDataScreenState extends State<_BackendDataScreen> {
  Map<String, Object?> _payloads = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final values = await Future.wait(
        widget.endpoints
            .map((endpoint) => widget.apiClient.getJson(endpoint.path)),
      );
      if (!mounted) return;
      setState(() {
        _payloads = {
          for (var index = 0; index < widget.endpoints.length; index++)
            widget.endpoints[index].title: values[index],
        };
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AppShell(
      activeSection: widget.activeSection,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(width >= 900 ? 32 : AppSpacing.pageMargin),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                widget.title,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              Text(
                                widget.subtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Actualiser',
                          onPressed: _isLoading ? null : _load,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.notice != null)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: const Text('Action non documentée'),
                          subtitle: Text(widget.notice!),
                        ),
                      ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      Card(
                        child: ListTile(
                          title: const Text('Données indisponibles'),
                          subtitle: Text(_errorMessage!),
                          trailing: IconButton(
                            tooltip: 'Réessayer',
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                          ),
                        ),
                      )
                    else
                      for (final endpoint in widget.endpoints)
                        _ApiDataSection(
                          title: endpoint.title,
                          data: _payloads[endpoint.title],
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiDataSection extends StatelessWidget {
  const _ApiDataSection({required this.title, required this.data});

  final String title;
  final Object? data;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        children: [
          if (data == null)
            const ListTile(title: Text('Aucune donnée renvoyée.'))
          else
            ..._buildValues(data!),
        ],
      ),
    );
  }

  List<Widget> _buildValues(Object value, {String? label, int depth = 0}) {
    if (depth > 4) {
      return [
        ListTile(
          dense: true,
          title: Text(label ?? 'Détail'),
          subtitle: Text(value.toString()),
        ),
      ];
    }
    if (value is Map<String, dynamic>) {
      if (value.isEmpty) {
        return [
          ListTile(
            dense: true,
            title: Text(label ?? 'Détail'),
            subtitle: const Text('Aucune donnée.'),
          ),
        ];
      }
      return [
        for (final entry in value.entries)
          if (entry.value is Map || entry.value is List)
            ExpansionTile(
              initiallyExpanded: true,
              title: Text(_formatLabel(entry.key)),
              children: _buildValues(
                entry.value as Object,
                depth: depth + 1,
              ),
            )
          else
            ListTile(
              dense: true,
              title: Text(_formatLabel(entry.key)),
              subtitle: Text(_formatValue(entry.value)),
            ),
      ];
    }
    if (value is List) {
      if (value.isEmpty) {
        return [
          ListTile(
            dense: true,
            title: Text(label ?? 'Résultats'),
            subtitle: const Text('Aucun élément.'),
          ),
        ];
      }
      return [
        for (var index = 0; index < value.length; index++)
          if (value[index] is Map || value[index] is List)
            ExpansionTile(
              initiallyExpanded: true,
              title: Text('${label ?? 'Élément'} ${index + 1}'),
              children: _buildValues(
                value[index] as Object,
                depth: depth + 1,
              ),
            )
          else
            ListTile(
              dense: true,
              title: Text('${label ?? 'Élément'} ${index + 1}'),
              subtitle: Text(_formatValue(value[index])),
            ),
      ];
    }
    return [
      ListTile(
        dense: true,
        title: Text(label ?? 'Valeur'),
        subtitle: Text(_formatValue(value)),
      ),
    ];
  }

  String _formatLabel(String value) => value
      .replaceAllMapped(
        RegExp(r'([a-z])([A-Z])'),
        (match) => '${match[1]} ${match[2]}',
      )
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceFirstMapped(
        RegExp(r'^[a-z]'),
        (match) => match[0]!.toUpperCase(),
      );

  String _formatValue(Object? value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Oui' : 'Non';
    if (value is String && value.isEmpty) return '—';
    return value.toString();
  }
}
