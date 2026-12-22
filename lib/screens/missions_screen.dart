import 'dart:async';

import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class MissionsScreen extends StatefulWidget {
  MissionsScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  String _selectedFilter = 'all';
  String _query = '';
  List<_MissionItem> _missions = [];
  bool _isLoading = true;
  String? _errorMessage;

  static const _filters = [
    ('all', 'Toutes'),
    ('assigned', 'Assignées'),
    ('en-route', 'En route'),
    ('in-progress', 'En cours'),
    ('completed', 'Terminées'),
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_loadMissions());
  }

  Future<void> _loadMissions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response =
          await widget.apiClient.getJson('/api/v1/technician/missions/');
      final missions = _parseMissions(response);
      if (!mounted) return;
      setState(() => _missions = missions);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Réponse de missions invalide : $error');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_MissionItem> _parseMissions(Object? response) {
    Object? payload = response;
    final envelope = payload;
    if (envelope is Map<String, dynamic>) {
      for (final key in ['results', 'missions', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    if (payload is! List) {
      throw const FormatException(
        'Le serveur n’a pas renvoyé une liste de missions.',
      );
    }
    return payload.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Une mission reçue n’a pas le format attendu.',
        );
      }
      return _MissionItem.fromJson(item);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;
    final filtered = _missions.where((m) {
      final matchesFilter =
          _selectedFilter == 'all' || m.status == _selectedFilter;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          m.id.toLowerCase().contains(q) ||
          m.client.toLowerCase().contains(q) ||
          m.vehicleService.toLowerCase().contains(q) ||
          m.address.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return AppShell(
      activeSection: NavSection.missions,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
          vertical: 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (Navigator.canPop(context)) ...[
                      const AppBackButton(),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mes missions',
                              style: Theme.of(context).textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          Text('Gérez vos interventions',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    if (width >= 600)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.marketplace),
                        icon: const Icon(Icons.explore_rounded,
                            color: AppColors.aquaAccent, size: 18),
                        label: const Text('Bourse aux missions'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: isDesktop ? 360 : double.infinity,
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: const InputDecoration(
                          hintText: 'Rechercher une mission, un client...',
                          prefixIcon: Icon(Icons.search_rounded,
                              color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _filters.map((f) {
                          final selected = _selectedFilter == f.$1;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f.$2),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: AppColors.primaryNavy,
                              backgroundColor: AppColors.surfaceCard,
                              labelStyle: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primaryNavy
                                    : AppColors.outlineSubtle,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedFilter = f.$1),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_errorMessage != null)
                  Card(
                    child: ListTile(
                      title: const Text('Missions indisponibles'),
                      subtitle: Text(_errorMessage!),
                      trailing: IconButton(
                        tooltip: 'Réessayer',
                        onPressed: _loadMissions,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  )
                else if (filtered.isEmpty)
                  const Card(
                    child: ListTile(
                      title: Text('Aucune mission'),
                      subtitle: Text(
                        'Aucune mission ne correspond à ces filtres.',
                      ),
                    ),
                  )
                else if (width >= 760)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 268,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _MissionCard(
                      item: filtered[i],
                      onOpen: () => Navigator.pushNamed(
                        context,
                        AppRoutes.missionDetail,
                        arguments: filtered[i].id,
                      ),
                    ),
                  )
                else
                  Column(
                    children: filtered
                        .map((m) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _MissionCard(
                                item: m,
                                onOpen: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.missionDetail,
                                  arguments: m.id,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissionItem {
  const _MissionItem({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.client,
    required this.vehicleService,
    required this.price,
    required this.schedule,
    required this.address,
  });

  factory _MissionItem.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
      if (value is Map<String, dynamic>) {
        final brand = text(value['brand'] ?? value['make']);
        final model = text(value['model']);
        if (brand != null && model != null) return '$brand $model';
        for (final key in [
          'fullName',
          'fullname',
          'name',
          'label',
          'title',
          'street',
          'line1',
          'addressLine',
          'formattedAddress',
        ]) {
          final nested = text(value[key]);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    Object? field(Iterable<String> keys) {
      for (final key in keys) {
        if (json.containsKey(key) && json[key] != null) return json[key];
      }
      return null;
    }

    final id = text(field(['reference', 'ref', 'bookingReference', 'id']));
    final rawStatus = text(field(['status', 'state', 'missionStatus']));
    if (id == null || rawStatus == null) {
      throw const FormatException(
        'Une mission ne contient pas de référence ou de statut.',
      );
    }
    final normalizedStatus =
        rawStatus.toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
    final status = switch (normalizedStatus) {
      'assigned' || 'assignée' || 'assigned-to-technician' => 'assigned',
      'en-route' || 'enroute' || 'travelling' => 'en-route',
      'in-progress' ||
      'started' ||
      'in-progress-work' ||
      'sur-place' =>
        'in-progress',
      'completed' || 'complete' || 'done' || 'terminée' => 'completed',
      _ => normalizedStatus,
    };
    final statusLabel = switch (status) {
      'assigned' => 'Assignée',
      'en-route' => 'En route',
      'in-progress' => 'En cours',
      'completed' => 'Terminée',
      _ => rawStatus,
    };
    final vehicle = text(field(['vehicleName', 'vehicle_name', 'vehicle']));
    final service =
        text(field(['serviceName', 'service_name', 'service', 'title']));
    final vehicleService = [
      if (vehicle != null) vehicle,
      if (service != null && service != vehicle) service,
    ].join(' · ');
    final amount = field(['technicianAmount', 'payout', 'price', 'amount']);
    final price =
        amount is num ? '${amount.toStringAsFixed(2)} \$' : text(amount) ?? '—';
    final rawSchedule = text(field([
      'scheduledAt',
      'scheduled_at',
      'scheduledDate',
      'scheduled_date',
      'date',
    ]));
    final date = rawSchedule == null ? null : DateTime.tryParse(rawSchedule);
    final schedule = date == null
        ? rawSchedule ?? 'Horaire non précisé'
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} · ${date.hour.toString().padLeft(2, '0')} h ${date.minute.toString().padLeft(2, '0')}';
    final rawAddress = field(['address', 'serviceAddress', 'location']);

    return _MissionItem(
      id: id,
      status: status,
      statusLabel: statusLabel,
      client:
          text(field(['clientName', 'customerName', 'client', 'customer'])) ??
              'Client',
      vehicleService:
          vehicleService.isEmpty ? 'Prestation non précisée' : vehicleService,
      price: price,
      schedule: schedule,
      address: text(rawAddress) ?? 'Adresse non précisée',
    );
  }

  final String id;
  final String status;
  final String statusLabel;
  final String client;
  final String vehicleService;
  final String price;
  final String schedule;
  final String address;
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.item, required this.onOpen});

  final _MissionItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isCompleted = item.status == 'completed';
    final badgeBg = switch (item.status) {
      'in-progress' => AppColors.aquaLight,
      'en-route' => AppColors.secondaryNavy,
      'completed' => AppColors.successLight,
      _ => AppColors.surfaceBg,
    };
    final badgeFg = switch (item.status) {
      'in-progress' => AppColors.onAquaLight,
      'en-route' => AppColors.onSecondaryNavy,
      'completed' => AppColors.onSuccess,
      _ => AppColors.textMain,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.id,
                        style: Theme.of(context).textTheme.labelSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: item.status == 'assigned'
                            ? Border.all(color: AppColors.outline)
                            : null,
                      ),
                      child: Text(
                        item.statusLabel,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: badgeFg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.client,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(item.vehicleService,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Text(
                      item.price,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppColors.primaryNavy),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.outlineSubtle),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              size: 16, color: AppColors.aquaInk),
                          const SizedBox(width: 8),
                          Text(item.schedule,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 16, color: AppColors.aquaInk),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.address,
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isCompleted)
              OutlinedButton(
                onPressed: onOpen,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Voir les détails'),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: AppColors.aquaInk),
                  ],
                ),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: onOpen,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Voir les détails'),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: AppColors.aquaAccent),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
