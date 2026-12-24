import 'dart:async';

import 'package:flutter/material.dart';

import '../routes.dart';
import '../services/api_client.dart';
import '../services/dashboard_payload.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/dashboard/active_mission_card.dart';
import '../widgets/dashboard/availability_card.dart';
import '../widgets/dashboard/metric_card.dart';
import '../widgets/dashboard/recent_activity_card.dart';
import '../widgets/dashboard/weekly_summary_card.dart';

class DashboardScreen extends StatefulWidget {
  DashboardScreen({
    super.key,
    ApiClient? apiClient,
    RealtimeService? realtimeService,
  })  : apiClient = apiClient ?? ApiClient.instance,
        realtimeService = realtimeService ?? RealtimeService.instance;

  final ApiClient apiClient;
  final RealtimeService realtimeService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardPayload _payload = DashboardPayload(
    dashboard: null,
    profile: null,
    missions: null,
    finances: null,
  );

  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isAvailable = true;
  bool _isUpdatingAvailability = false;
  StreamSubscription<Map<String, dynamic>>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDashboard());
    _realtimeSubscription = widget.realtimeService.events.listen((event) {
      final type = event['type']?.toString();
      if ((type == 'notification' || type == 'dispatch_proposal') && mounted) {
        unawaited(_loadDashboard(silent: true));
      }
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final results = await Future.wait([
        _loadEndpoint('/api/v1/technician/dashboard/'),
        _loadEndpoint('/api/v1/auth/me/'),
        _loadEndpoint('/api/v1/technician/missions/'),
        _loadEndpoint('/api/v1/technician/finances/'),
      ]);

      if (!mounted) return;

      final nextPayload = DashboardPayload(
        dashboard: results[0].data,
        profile: results[1].data,
        missions: results[2].data,
        finances: results[3].data,
        dashboardFailed: results[0].error != null,
        financesFailed: results[3].error != null,
      );

      setState(() {
        _payload = nextPayload;
        final serverAvailability = nextPayload.availabilityFromServer;
        if (serverAvailability != null) {
          _isAvailable = serverAvailability;
        }
        _isLoading = false;
      });
    } finally {
      _isRefreshing = false;
    }
  }

  Future<({Object? data, String? error})> _loadEndpoint(String path) async {
    try {
      final data = await widget.apiClient.getJson(path);
      if (data == null) {
        return (data: null, error: 'Aucune donnée reçue.');
      }
      return (data: data, error: null);
    } on ApiException catch (error) {
      return (data: null, error: error.message);
    } on FormatException catch (error) {
      return (data: null, error: error.message);
    }
  }

  Future<void> _toggleAvailability(bool nextValue) async {
    if (_isUpdatingAvailability) return;
    final previous = _isAvailable;
    setState(() {
      _isAvailable = nextValue;
      _isUpdatingAvailability = true;
    });

    try {
      await widget.apiClient.patchJson(
        '/api/v1/technician/availability/',
        body: {
          'is_available': nextValue,
          'status': nextValue ? 'AVAILABLE' : 'UNAVAILABLE',
        },
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isAvailable = previous);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Impossible de modifier la disponibilité : ${error.message}',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingAvailability = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;
    final crossAxisCount = isDesktop ? 4 : 2;
    final name = _payload.profileName;
    final greeting =
        (name == null || name.isEmpty) ? 'Bonjour' : 'Bonjour, $name';
    final unread = _payload.unreadNotificationsCount;

    final metrics = _payload.buildMetrics();
    final featuredMission = _payload.featuredMission;
    final weeklySummary = _payload.buildWeeklySummary();
    final recentActivities = _payload.buildRecentActivities();

    return AppShell(
      activeSection: NavSection.dashboard,
      child: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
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
                                greeting,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tableau de bord de vos interventions',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              tooltip: 'Notifications',
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRoutes.notifications,
                              ),
                              icon: const Icon(Icons.notifications_outlined),
                            ),
                            if (unread > 0)
                              Positioned(
                                top: 10,
                                right: 10,
                                child: IgnorePointer(
                                  child: Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: AppColors.aquaAccent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.surfaceBg,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Actualiser',
                          onPressed: _isLoading ? null : _loadDashboard,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    if (_isLoading) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        color: AppColors.aquaAccent,
                      ),
                    ],
                    const SizedBox(height: 20),
                    AdaptiveStatGrid(
                      columns: crossAxisCount,
                      metrics: metrics,
                    ),
                    const SizedBox(height: 20),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: AvailabilityCard(
                              isAvailable: _isAvailable,
                              isUpdating: _isUpdatingAvailability,
                              onChanged: _toggleAvailability,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 7,
                            child: ActiveMissionCard(mission: featuredMission),
                          ),
                        ],
                      )
                    else ...[
                      AvailabilityCard(
                        isAvailable: _isAvailable,
                        isUpdating: _isUpdatingAvailability,
                        onChanged: _toggleAvailability,
                      ),
                      const SizedBox(height: 16),
                      ActiveMissionCard(mission: featuredMission),
                    ],
                    const SizedBox(height: 20),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: WeeklySummaryCard(summary: weeklySummary),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: RecentActivityCard(
                              activities: recentActivities,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      WeeklySummaryCard(summary: weeklySummary),
                      const SizedBox(height: 16),
                      RecentActivityCard(activities: recentActivities),
                    ],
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
