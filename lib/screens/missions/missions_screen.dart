import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

part 'models/mission_item.dart';
part 'widgets/mission_card.dart';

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
