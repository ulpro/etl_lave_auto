import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

class MissionExecutionScreen extends StatefulWidget {
  const MissionExecutionScreen({
    super.key,
    this.missionId,
    this.apiClient,
  });

  final String? missionId;
  final ApiClient? apiClient;

  @override
  State<MissionExecutionScreen> createState() => _MissionExecutionScreenState();
}

class _MissionExecutionScreenState extends State<MissionExecutionScreen> {
  // Persistance en mémoire par mission pour ne pas perdre les coches lors de la navigation.
  static final Map<String, List<bool>> _persistedChecks = {};

  static const _statusOrder = [
    'ASSIGNEE',
    'EN_ROUTE',
    'SUR_PLACE',
    'INSPECTION',
    'EN_COURS',
    'CONTROLE_QUALITE',
    'TERMINEE',
  ];

  static const _steps = [
    'Assignée',
    'En route',
    'Sur place',
    'Inspection',
    'En cours',
    'Contrôle qualité',
    'Terminée',
  ];

  late List<bool> _checks;
  Map<String, dynamic>? _mission;
  bool _loading = false;
  bool _updating = false;
  String? _error;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  String get _cacheKey => widget.missionId ?? '__local__';

  @override
  void initState() {
    super.initState();
    // Initialisé à false partout (jamais pré-coché arbitrairement).
    _checks = List<bool>.from(
      _persistedChecks[_cacheKey] ?? const [false, false, false],
    );
    if (widget.missionId != null && widget.missionId!.isNotEmpty) {
      _loadMission();
    }
  }

  void _toggleCheck(int index, bool value) {
    setState(() {
      _checks[index] = value;
      _persistedChecks[_cacheKey] = List<bool>.from(_checks);
    });
    if (_checks.every((c) => c)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Pré-contrôle de départ complété.'),
          ),
        );
    }
  }

  Future<void> _loadMission() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/',
      );
      if (!mounted) return;
      if (data is Map<String, dynamic>) {
        setState(() => _mission = data);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Retourne null tant que la mission n'est pas chargée (pas de faux "EN_ROUTE").
  String? get _currentStatus {
    final raw = _mission?['status']?.toString().toUpperCase().trim();
    if (raw != null && _statusOrder.contains(raw)) return raw;
    return null;
  }

  int get _currentStepIndex {
    final status = _currentStatus;
    if (status == null) return -1;
    return _statusOrder.indexOf(status);
  }

  String? get _nextStatus {
    final idx = _currentStepIndex;
    if (idx >= 0 && idx + 1 < _statusOrder.length) {
      return _statusOrder[idx + 1];
    }
    return null;
  }

  String get _primaryActionLabel {
    switch (_currentStatus) {
      case 'ASSIGNEE':
        return 'Démarrer le trajet (En route)';
      case 'EN_ROUTE':
        return 'Confirmer mon arrivée';
      case 'SUR_PLACE':
        return 'Démarrer l’inspection';
      case 'INSPECTION':
        return 'Démarrer le lavage';
      case 'EN_COURS':
        return 'Passer au contrôle qualité';
      case 'CONTROLE_QUALITE':
        return 'Ouvrir le contrôle qualité';
      case 'TERMINEE':
        return 'Mission terminée';
      default:
        return widget.missionId == null
            ? 'Ouvrir l’inspection'
            : 'Chargement du statut…';
    }
  }

  Future<void> _handlePrimaryAction() async {
    final missionId = widget.missionId;
    if (missionId == null || missionId.isEmpty) {
      Navigator.pushNamed(context, AppRoutes.vehicleInspection);
      return;
    }

    final status = _currentStatus;
    if (status == null) return;

    if (status == 'TERMINEE') {
      Navigator.maybePop(context);
      return;
    }

    if (status == 'CONTROLE_QUALITE') {
      Navigator.pushNamed(
        context,
        AppRoutes.qualityControl,
        arguments: missionId,
      );
      return;
    }

    final next = _nextStatus;
    if (next == null) return;

    setState(() => _updating = true);
    try {
      final updated = await _api.postJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(missionId)}/status/',
        body: {'status': next},
      );
      if (!mounted) return;
      if (updated is Map<String, dynamic>) {
        setState(() => _mission = updated);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Statut mis à jour : ${_steps[_statusOrder.indexOf(next)]}',
          ),
        ),
      );
      if (next == 'INSPECTION') {
        Navigator.pushNamed(
          context,
          AppRoutes.vehicleInspection,
          arguments: missionId,
        );
      } else if (next == 'EN_COURS') {
        Navigator.pushNamed(
          context,
          AppRoutes.fieldPhotos,
          arguments: missionId,
        );
      } else if (next == 'CONTROLE_QUALITE') {
        Navigator.pushNamed(
          context,
          AppRoutes.qualityControl,
          arguments: missionId,
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de mise à jour : ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  String _missionSubtitle() {
    final ref = _mission?['bookingReference']?.toString() ??
        _mission?['id']?.toString() ??
        widget.missionId;
    return (ref != null && ref.isNotEmpty) ? ref : 'Aucune mission sélectionnée';
  }

  String _clientLabel() {
    final client = _mission?['client'];
    if (client is Map) {
      final full =
          '${client['firstName'] ?? ''} ${client['lastName'] ?? ''}'.trim();
      if (full.isNotEmpty) return 'Client · $full';
    }
    return 'Client · —';
  }

  String _vehicleLabel() {
    final vehicle = _mission?['vehicle'];
    if (vehicle is Map) {
      final label = '${vehicle['brand'] ?? ''} ${vehicle['model'] ?? ''}'.trim();
      if (label.isNotEmpty) return 'Véhicule · $label';
    }
    return 'Véhicule · —';
  }

  String _addressLabel() {
    final addr = _mission?['address'];
    if (addr is Map) {
      final parts = [
        addr['street']?.toString() ?? '',
        addr['city']?.toString() ?? '',
        addr['province']?.toString() ?? '',
      ].where((p) => p.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(', ');
    }
    return 'Adresse · —';
  }

  String _durationLabel() {
    final dur = _mission?['totalDuration']?.toString();
    if (dur != null && dur.isNotEmpty) return 'Durée estimée · $dur';
    return 'Durée estimée · —';
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final canAct = !_updating &&
        !_loading &&
        (widget.missionId == null || _currentStatus != null);

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: MissionActionFooter(
        label: _updating ? 'Mise à jour...' : _primaryActionLabel,
        onPressed: canAct ? _handlePrimaryAction : null,
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.all(wide ? 32 : 20),
              children: [
                MissionScreenHeading(
                  title: 'Exécution de mission',
                  subtitle: _missionSubtitle(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    color: AppColors.errorLight,
                    child: ListTile(
                      leading: const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                      ),
                      title: Text(_error!),
                      trailing: TextButton(
                        onPressed: _loadMission,
                        child: const Text('Réessayer'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 7,
                                child: _executionSummary(context),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: _progressAndChecks(context),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _executionSummary(context),
                              const SizedBox(height: 16),
                              _progressAndChecks(context),
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _executionSummary(BuildContext context) {
    final stepIdx = _currentStepIndex;
    final currentLabel =
        stepIdx >= 0 ? 'Étape active : ${_steps[stepIdx]}' : 'Statut en attente';
    final percentLabel = stepIdx >= 0
        ? '${((stepIdx + 1) / _steps.length * 100).round()} %'
        : '—';
    final missionId = widget.missionId;

    return Column(
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          color: AppColors.primaryNavy,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.near_me, color: AppColors.aquaAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        currentLabel,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: AppColors.onPrimaryNavy),
                      ),
                    ),
                    Chip(label: Text(percentLabel)),
                  ],
                ),
                const SizedBox(height: 14),
                MissionInfoLine(
                  Icons.location_on_outlined,
                  _addressLabel(),
                  light: true,
                ),
                const SizedBox(height: 8),
                MissionInfoLine(
                  Icons.cleaning_services_outlined,
                  _mission?['serviceName']?.toString() ?? 'Prestation · —',
                  light: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Résumé',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      _mission?['totalDuration']?.toString() ?? '—',
                      style: const TextStyle(color: AppColors.aquaInk),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MissionInfoLine(Icons.person_outline, _clientLabel()),
                MissionInfoLine(Icons.directions_car_outlined, _vehicleLabel()),
                MissionInfoLine(Icons.location_on_outlined, _addressLabel()),
                MissionInfoLine(Icons.timer_outlined, _durationLabel()),
                if (missionId != null && missionId.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.vehicleInspection,
                          arguments: missionId,
                        ),
                        icon: const Icon(Icons.fact_check_outlined, size: 18),
                        label: const Text('Inspection'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.fieldPhotos,
                          arguments: missionId,
                        ),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Photos terrain'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.qualityControl,
                          arguments: missionId,
                        ),
                        icon: const Icon(Icons.verified_outlined, size: 18),
                        label: const Text('Contrôle qualité'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _progressAndChecks(BuildContext context) {
    final stepIndex = _currentStepIndex;
    final progress = stepIndex >= 0 ? (stepIndex + 1) / _steps.length : 0.0;
    final checkedCount = _checks.where((c) => c).length;

    return Column(
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progression',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      stepIndex >= 0 ? '${(progress * 100).round()} %' : '—',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  color: AppColors.aquaAccent,
                  backgroundColor: AppColors.aquaLight,
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          stepIndex >= 0 && i < stepIndex
                              ? Icons.check_circle
                              : (i == stepIndex
                                  ? Icons.radio_button_checked
                                  : Icons.circle_outlined),
                          size: 20,
                          color: stepIndex >= 0 && i <= stepIndex
                              ? AppColors.aquaInk
                              : AppColors.outline,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _steps[i],
                          style: TextStyle(
                            color: i == stepIndex
                                ? AppColors.primaryNavy
                                : AppColors.textSecondary,
                            fontWeight: i == stepIndex
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Liste de contrôle',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '$checkedCount / ${_checks.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: checkedCount == _checks.length
                                ? AppColors.success
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _checks[0],
                  title: const Text('Équipement et produits vérifiés'),
                  onChanged: (v) => _toggleCheck(0, v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _checks[1],
                  title: const Text('Client prévenu de mon arrivée'),
                  onChanged: (v) => _toggleCheck(1, v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _checks[2],
                  title: const Text('Accès stationnement confirmé'),
                  onChanged: (v) => _toggleCheck(2, v ?? false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
