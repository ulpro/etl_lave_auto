import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../routes.dart';
import '../services/api_client.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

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
  final _checks = [true, false, false];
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

  Map<String, dynamic>? _mission;
  bool _loading = false;
  bool _updating = false;
  String? _error;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;

  @override
  void initState() {
    super.initState();
    if (widget.missionId != null && widget.missionId!.isNotEmpty) {
      _loadMission();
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

  String get _currentStatus {
    final raw = _mission?['status']?.toString().toUpperCase().trim();
    if (raw != null && _statusOrder.contains(raw)) return raw;
    return 'EN_ROUTE';
  }

  int get _currentStepIndex {
    final idx = _statusOrder.indexOf(_currentStatus);
    return idx >= 0 ? idx : 1;
  }

  String? get _nextStatus {
    final idx = _currentStepIndex;
    if (idx + 1 < _statusOrder.length) return _statusOrder[idx + 1];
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
        return 'Confirmer mon arrivée';
    }
  }

  Future<void> _handlePrimaryAction() async {
    final missionId = widget.missionId;
    if (missionId == null || missionId.isEmpty) {
      Navigator.pushNamed(context, AppRoutes.vehicleInspection);
      return;
    }

    if (_currentStatus == 'TERMINEE') {
      Navigator.maybePop(context);
      return;
    }

    if (_currentStatus == 'CONTROLE_QUALITE') {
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
          content: Text('Statut mis à jour : ${_steps[_statusOrder.indexOf(next)]}'),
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
    return (ref != null && ref.isNotEmpty) ? ref : 'RL-2026-0842';
  }

  String _clientLabel() {
    final client = _mission?['client'];
    if (client is Map<String, dynamic>) {
      final full =
          '${client['firstName'] ?? ''} ${client['lastName'] ?? ''}'.trim();
      if (full.isNotEmpty) return 'Client · $full';
    }
    return 'Client · Sophie Martin';
  }

  String _vehicleLabel() {
    final vehicle = _mission?['vehicle'];
    if (vehicle is Map<String, dynamic>) {
      final label = '${vehicle['brand'] ?? ''} ${vehicle['model'] ?? ''}'.trim();
      if (label.isNotEmpty) return 'Véhicule · $label';
    }
    return 'Véhicule · BMW Série 3';
  }

  String _addressLabel() {
    final addr = _mission?['address'];
    if (addr is Map<String, dynamic>) {
      final parts = [
        addr['street']?.toString() ?? '',
        addr['city']?.toString() ?? '',
        addr['province']?.toString() ?? '',
      ].where((p) => p.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(', ');
    }
    return '1420 Rue Sherbrooke Ouest, Montréal, QC';
  }

  String _durationLabel() {
    final dur = _mission?['totalDuration']?.toString();
    if (dur != null && dur.isNotEmpty) return 'Durée estimée · $dur';
    return 'Durée estimée · 90 minutes';
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: _ActionFooter(
        label: _updating ? 'Mise à jour...' : _primaryActionLabel,
        onPressed: _updating ? () {} : _handlePrimaryAction,
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.all(wide ? 32 : 20),
              children: [
                _ScreenHeading(
                  title: 'Exécution de mission',
                  subtitle: _missionSubtitle(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.errorLight,
                    child: ListTile(
                      leading: const Icon(Icons.error_outline,
                          color: AppColors.error),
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
                                    flex: 7, child: _executionSummary(context)),
                                const SizedBox(width: 20),
                                Expanded(
                                    flex: 5,
                                    child: _progressAndChecks(context)),
                              ])
                        : Column(children: [
                            _executionSummary(context),
                            const SizedBox(height: 16),
                            _progressAndChecks(context),
                          ]),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _executionSummary(BuildContext context) {
    final currentLabel = _steps[_currentStepIndex];
    final missionId = widget.missionId;
    return Column(
      children: [
        Card(
          color: AppColors.primaryNavy,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.near_me, color: AppColors.aquaAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Étape active : $currentLabel',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: Colors.white)),
                    ),
                    Chip(label: Text('${((_currentStepIndex + 1) / _steps.length * 100).round()} %')),
                  ]),
                  const SizedBox(height: 14),
                  _InfoLine(Icons.location_on_outlined, _addressLabel(),
                      light: true),
                  const SizedBox(height: 8),
                  _InfoLine(
                    Icons.schedule,
                    _mission?['serviceName']?.toString() ??
                        'Arrivée estimée : 10:22 (4,2 km)',
                    light: true,
                  ),
                ]),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Résumé',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          _mission?['totalDuration']?.toString() ??
                              '10:30 · 90 min',
                          style: const TextStyle(color: AppColors.aquaInk),
                        ),
                      ]),
                  const SizedBox(height: 12),
                  _InfoLine(Icons.person_outline, _clientLabel()),
                  _InfoLine(Icons.directions_car_outlined, _vehicleLabel()),
                  _InfoLine(Icons.location_on_outlined, _addressLabel()),
                  _InfoLine(Icons.timer_outlined, _durationLabel()),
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
                ]),
          ),
        ),
      ],
    );
  }

  Widget _progressAndChecks(BuildContext context) {
    final stepIndex = _currentStepIndex;
    final progress = (stepIndex + 1) / _steps.length;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Progression',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text('${(progress * 100).round()} %'),
                      ]),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                      value: progress, color: AppColors.aquaAccent),
                  const SizedBox(height: 14),
                  for (var i = 0; i < _steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(children: [
                        Icon(
                          i < stepIndex
                              ? Icons.check_circle
                              : (i == stepIndex
                                  ? Icons.radio_button_checked
                                  : Icons.circle_outlined),
                          size: 20,
                          color: i <= stepIndex
                              ? AppColors.aquaInk
                              : AppColors.outline,
                        ),
                        const SizedBox(width: 10),
                        Text(_steps[i],
                            style: TextStyle(
                                color: i == stepIndex
                                    ? AppColors.primaryNavy
                                    : AppColors.textSecondary,
                                fontWeight: i == stepIndex
                                    ? FontWeight.w600
                                    : FontWeight.normal)),
                      ]),
                    ),
                ]),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Liste de contrôle',
                      style: Theme.of(context).textTheme.titleMedium),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checks[0],
                    title: const Text('Équipement et produits vérifiés'),
                    onChanged: (v) => setState(() => _checks[0] = v ?? false),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checks[1],
                    title: const Text('Client prévenu de mon arrivée'),
                    onChanged: (v) => setState(() => _checks[1] = v ?? false),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checks[2],
                    title: const Text('Accès stationnement confirmé'),
                    onChanged: (v) => setState(() => _checks[2] = v ?? false),
                  ),
                ]),
          ),
        ),
      ],
    );
  }
}

class VehicleInspectionScreen extends StatefulWidget {
  const VehicleInspectionScreen({
    super.key,
    this.missionId,
    this.apiClient,
  });

  final String? missionId;
  final ApiClient? apiClient;

  @override
  State<VehicleInspectionScreen> createState() =>
      _VehicleInspectionScreenState();
}

class _VehicleInspectionScreenState extends State<VehicleInspectionScreen> {
  static const _exterior = [
    'Carrosserie',
    'Vitres',
    'Rétroviseurs',
    'Jantes et pneus',
    'Phares',
    'État de la peinture'
  ];
  static const _interior = [
    'Sièges',
    'Tableau de bord',
    'Tapis',
    'Coffre',
    'Surfaces intérieures'
  ];
  final Map<String, String> _status = {
    'Carrosserie': 'Bon état',
    'Vitres': 'Bon état',
    'Rétroviseurs': 'Bon état',
    'Jantes et pneus': 'Bon état',
    'Phares': 'Bon état',
    'État de la peinture': 'À signaler',
    'Sièges': 'Bon état',
    'Tableau de bord': 'Bon état',
    'Tapis': 'Bon état',
    'Coffre': 'Bon état',
    'Surfaces intérieures': 'Bon état',
  };
  final _notes = TextEditingController(
      text:
          "Légère éraflure sur le pare-chocs arrière droit constatée avant l'intervention.");

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final anomalies = _status.values.where((s) => s != 'Bon état').length;
    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: _ActionFooter(
        label: 'Valider l’inspection',
        onPressed: () async {
          final missionId = widget.missionId;
          if (missionId != null && missionId.isNotEmpty) {
            final api = widget.apiClient ?? ApiClient.instance;
            try {
              await api.postJson(
                '/api/v1/technician/missions/${Uri.encodeComponent(missionId)}/status/',
                body: {
                  'status': 'EN_COURS',
                  'comment': _notes.text.trim(),
                },
              );
            } on ApiException {
              // Mission peut déjà être en cours ; on poursuit vers les photos.
            }
          }
          if (!context.mounted) return;
          Navigator.pushNamed(
            context,
            AppRoutes.fieldPhotos,
            arguments: widget.missionId,
          );
        },
      ),
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          _ScreenHeading(
            title: 'Inspection du véhicule',
            subtitle: widget.missionId ?? 'RL-2026-0842',
          ),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(children: [
                Card(
                  color: AppColors.primaryNavy,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 28,
                      runSpacing: 12,
                      children: [
                        _lightText('BMW Série 3 · Sophie Martin · QC-123-ABC'),
                        _lightText('Inspectés 11 / 11'),
                        _lightText('Anomalies $anomalies'),
                        _lightText('Complétion 100 %'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: _inspectionCard(
                            context, 'État extérieur', _exterior)),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _inspectionCard(
                            context, 'État intérieur', _interior)),
                  ])
                else ...[
                  _inspectionCard(context, 'État extérieur', _exterior),
                  const SizedBox(height: 16),
                  _inspectionCard(context, 'État intérieur', _interior),
                ],
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (anomalies > 0)
                            const ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.warning_amber_rounded,
                                  color: AppColors.warning),
                              title: Text(
                                  '1 anomalie signalée : documentez-la par photo avant de démarrer.'),
                            ),
                          Text('Observations complémentaires',
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _notes,
                            maxLines: 3,
                            decoration: const InputDecoration(
                                hintText:
                                    'Décrivez toute rayure, bosse ou anomalie constatée...'),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.fieldPhotos,
                              arguments: widget.missionId,
                            ),
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('Ajouter une photo'),
                          ),
                        ]),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inspectionCard(
          BuildContext context, String title, List<String> items) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final item in items) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item,
                          style: Theme.of(context).textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Row(children: [
                        for (final option in [
                          'Bon état',
                          'À signaler',
                          'Endommagé'
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  backgroundColor: _status[item] == option
                                      ? (option == 'Bon état'
                                          ? AppColors.successLight
                                          : AppColors.aquaLight)
                                      : Colors.white,
                                ),
                                onPressed: () =>
                                    setState(() => _status[item] = option),
                                child: Text(option,
                                    style: const TextStyle(fontSize: 11)),
                              ),
                            ),
                          ),
                      ]),
                    ]),
              ),
              const Divider(height: 1),
            ],
          ]),
        ),
      );
}

class FieldPhotosScreen extends StatefulWidget {
  const FieldPhotosScreen({
    super.key,
    this.pickImage,
    this.missionId,
    this.apiClient,
  });

  final Future<XFile?> Function(ImageSource source)? pickImage;
  final String? missionId;
  final ApiClient? apiClient;

  @override
  State<FieldPhotosScreen> createState() => _FieldPhotosScreenState();
}

class _FieldPhotosScreenState extends State<FieldPhotosScreen> {
  static const _categories = [
    (
      id: 'before',
      title: 'AVANT INTERVENTION',
      description: 'Photographiez le véhicule avant le nettoyage.',
      icon: Icons.directions_car_outlined,
    ),
    (
      id: 'inspection',
      title: 'INSPECTION',
      description: 'Documentez les dommages ou anomalies constatés.',
      icon: Icons.search,
    ),
    (
      id: 'after',
      title: 'APRÈS INTERVENTION',
      description: 'Photographiez le résultat final.',
      icon: Icons.cleaning_services_outlined,
    ),
  ];

  final _picker = ImagePicker();
  final _photos = <_FieldPhoto>[];
  final _notesController = TextEditingController();
  bool _loadingRemote = false;
  bool _uploading = false;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  bool get _isRemote =>
      widget.missionId != null && widget.missionId!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isRemote) {
      _loadRemotePhotos();
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadRemotePhotos() async {
    setState(() => _loadingRemote = true);
    try {
      final response = await _api.getJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/',
      );
      if (!mounted) return;
      final list = response is List ? response : const <Object?>[];
      final loaded = <_FieldPhoto>[];
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          final rawType =
              (item['photoType'] ?? item['photo_type'] ?? 'BEFORE')
                  .toString()
                  .toLowerCase();
          final category = (rawType == 'inspection' || rawType == 'after')
              ? rawType
              : 'before';
          loaded.add(
            _FieldPhoto(
              category: category,
              id: item['id']?.toString(),
              imageUrl: (item['imagePath'] ?? item['image_path'])?.toString(),
              label: item['label']?.toString(),
            ),
          );
        }
      }
      setState(() {
        _photos
          ..clear()
          ..addAll(loaded);
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger les photos : ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _loadingRemote = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final categoryCards = <Widget>[
      for (final category in _categories)
        _PhotoCategory(
          title: category.title,
          description: category.description,
          icon: category.icon,
          photos: _photos
              .asMap()
              .entries
              .where((entry) => entry.value.category == category.id)
              .toList(),
          onTakeCamera: () => _addPhoto(category.id, ImageSource.camera),
          onPickGallery: () => _addPhoto(category.id, ImageSource.gallery),
          onRemovePhoto: _removePhoto,
          onPreviewPhoto: (photo) => _showPhotoPreview(context, photo),
        ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Observations (optionnel)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText:
                      'Ex. : légère éraflure sur le pare-chocs arrière droit.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Photos ajoutées : ${_photos.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ];

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: _ActionFooter(
        label: 'Continuer vers le contrôle qualité',
        onPressed: () => Navigator.pushNamed(
          context,
          AppRoutes.qualityControl,
          arguments: widget.missionId,
        ),
      ),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          _ScreenHeading(
            title: 'Photos terrain',
            subtitle:
                '${widget.missionId ?? 'RL-2026-0842'} · ${_photos.length} photo(s)',
          ),
          if (_loadingRemote || _uploading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(color: AppColors.aquaAccent),
          ],
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              categoryCards[0],
                              const SizedBox(height: 16),
                              categoryCards[2],
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: [
                              categoryCards[1],
                              const SizedBox(height: 16),
                              categoryCards[3],
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < categoryCards.length; i++) ...[
                          categoryCards[i],
                          if (i < categoryCards.length - 1)
                            const SizedBox(height: 16),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Card(
                child: ListTile(
                  leading: Icon(
                    _isRemote
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_upload_outlined,
                    color: _isRemote ? AppColors.success : AppColors.aquaInk,
                  ),
                  title: Text(
                    _isRemote
                        ? 'Synchronisation serveur active'
                        : 'Aperçu local des photos',
                  ),
                  subtitle: Text(
                    _isRemote
                        ? 'Chaque photo prise ou sélectionnée est téléversée automatiquement vers le stockage RL Auto (Google Drive / S3).'
                        : 'Ouvrez cette page depuis une mission assignée pour synchroniser les photos avec le serveur.',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPhoto(String category, ImageSource source) async {
    try {
      final photo = await (widget.pickImage?.call(source) ??
          _picker.pickImage(source: source, imageQuality: 85));
      if (photo == null) return;

      final bytes = await photo.readAsBytes();
      if (!mounted) return;

      if (!_isRemote) {
        setState(() => _photos.add(_FieldPhoto(category: category, bytes: bytes)));
        return;
      }

      setState(() => _uploading = true);
      final apiType = category.toUpperCase();
      final filename = photo.name.isNotEmpty
          ? photo.name
          : '${category}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final response = await _api.postMultipart(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/',
        fields: {
          'photoType': apiType,
          'label': _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : filename,
        },
        files: [
          http.MultipartFile.fromBytes('file', bytes, filename: filename),
        ],
      );
      if (!mounted) return;

      Map<String, dynamic>? created;
      if (response is List && response.isNotEmpty && response.first is Map<String, dynamic>) {
        created = response.first as Map<String, dynamic>;
      } else if (response is Map<String, dynamic>) {
        created = response;
      }

      setState(() {
        _photos.add(
          _FieldPhoto(
            category: category,
            bytes: bytes,
            id: created?['id']?.toString(),
            imageUrl:
                (created?['imagePath'] ?? created?['image_path'])?.toString(),
            label: created?['label']?.toString() ?? filename,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo téléversée avec succès.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec du téléversement : ${error.message}')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’ajouter la photo : $error')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removePhoto(int index) async {
    if (index < 0 || index >= _photos.length) return;
    final photo = _photos[index];
    if (_isRemote && photo.id != null && photo.id!.isNotEmpty) {
      try {
        await _api.deleteJson(
          '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/${Uri.encodeComponent(photo.id!)}/',
        );
      } on ApiException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : ${error.message}')),
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _photos.removeAt(index));
  }

  void _showPhotoPreview(BuildContext context, _FieldPhoto photo) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.primaryNavy,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: photo.bytes != null
                    ? Image.memory(photo.bytes!, fit: BoxFit.contain)
                    : (photo.imageUrl != null && photo.imageUrl!.isNotEmpty)
                        ? Image.network(
                            photo.imageUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.cloud_done_outlined,
                                      size: 48, color: AppColors.aquaAccent),
                                  const SizedBox(height: 12),
                                  Text(
                                    photo.label ?? 'Photo enregistrée sur le serveur',
                                    style: const TextStyle(color: Colors.white),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : const SizedBox(height: 200, width: 200),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                tooltip: 'Fermer',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldPhoto {
  const _FieldPhoto({
    required this.category,
    this.bytes,
    this.id,
    this.imageUrl,
    this.label,
  });

  final String category;
  final Uint8List? bytes;
  final String? id;
  final String? imageUrl;
  final String? label;
}

class QualityControlScreen extends StatefulWidget {
  const QualityControlScreen({
    super.key,
    this.missionId,
    this.apiClient,
  });

  final String? missionId;
  final ApiClient? apiClient;

  @override
  State<QualityControlScreen> createState() => _QualityControlScreenState();
}

class _QualityControlScreenState extends State<QualityControlScreen> {
  static const _groups = {
    'EXTÉRIEUR': [
      'Carrosserie nettoyée',
      'Jantes nettoyées',
      'Vitres impeccables',
      'Rétroviseurs nettoyés',
      'Finition des pneus'
    ],
    'INTÉRIEUR': [
      'Sièges nettoyés',
      'Tableau de bord nettoyé',
      'Tapis aspirés',
      'Surfaces intérieures nettoyées',
      'Coffre vérifié'
    ],
    'VÉRIFICATION FINALE': [
      'Toutes les demandes du client réalisées',
      'Photos avant/après téléversées',
      'Aucun équipement oublié',
      'Zone de travail laissée propre'
    ],
  };
  final Set<String> _checked = {
    'Carrosserie nettoyée',
    'Jantes nettoyées',
    'Vitres impeccables',
    'Rétroviseurs nettoyés',
    'Finition des pneus',
    'Sièges nettoyés',
    'Tableau de bord nettoyé',
    'Tapis aspirés',
    'Surfaces intérieures nettoyées',
    'Toutes les demandes du client réalisées',
    'Photos avant/après téléversées',
    'Aucun équipement oublié',
  };
  final _comments = TextEditingController();
  bool _submitting = false;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  bool get _isRemote =>
      widget.missionId != null && widget.missionId!.trim().isNotEmpty;

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }

  Future<void> _submitQualityAndClose(int total) async {
    if (!_isRemote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ouvrez le contrôle qualité depuis une mission active pour la clôturer.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final missionId = widget.missionId!;
    final encodedId = Uri.encodeComponent(missionId);
    try {
      await _api.postJson(
        '/api/v1/technician/missions/$encodedId/quality/',
        body: {
          'exterior_clean': _checked.contains('Carrosserie nettoyée') &&
              _checked.contains('Rétroviseurs nettoyés'),
          'rims_glossy': _checked.contains('Jantes nettoyées') &&
              _checked.contains('Finition des pneus'),
          'interior_vacuumed': _checked.contains('Tapis aspirés') &&
              _checked.contains('Sièges nettoyés') &&
              _checked.contains('Tableau de bord nettoyé'),
          'windows_clean': _checked.contains('Vitres impeccables'),
          'client_present':
              _checked.contains('Toutes les demandes du client réalisées'),
          'client_signature_obtained': _checked.length == total,
          'notes': _comments.text.trim(),
        },
      );

      // Clôture de la mission : passe par CONTROLE_QUALITE si nécessaire puis TERMINEE.
      try {
        await _api.postJson(
          '/api/v1/technician/missions/$encodedId/status/',
          body: {
            'status': 'TERMINEE',
            'comment': _comments.text.trim(),
          },
        );
      } on ApiException {
        await _api.postJson(
          '/api/v1/technician/missions/$encodedId/status/',
          body: {'status': 'CONTROLE_QUALITE'},
        );
        await _api.postJson(
          '/api/v1/technician/missions/$encodedId/status/',
          body: {
            'status': 'TERMINEE',
            'comment': _comments.text.trim(),
          },
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contrôle qualité enregistré et mission clôturée !'),
        ),
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.missions,
        (route) => false,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la clôture : ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _groups.values.fold<int>(0, (n, items) => n + items.length);
    final percent = _checked.length / total;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          _ScreenHeading(
            title: 'Contrôle qualité',
            subtitle:
                '${widget.missionId ?? 'RL-2026-0842'} · Vérification finale',
          ),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      const Icon(Icons.person_outline,
                          color: AppColors.aquaInk),
                      const SizedBox(width: 8),
                      const Expanded(
                          child: Text('Sophie Martin · BMW Série 3')),
                      if (wide) const Text('Nettoyage intérieur et extérieur'),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: AppColors.primaryNavy,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Complétion du contrôle',
                                style: TextStyle(color: Colors.white)),
                            Text(
                                '${_checked.length} / $total · ${(percent * 100).round()} %',
                                style: const TextStyle(
                                    color: AppColors.aquaAccent)),
                          ]),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                          value: percent, color: AppColors.aquaAccent),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                if (_checked.length < total)
                  Card(
                    color: AppColors.aquaLight,
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded,
                          color: AppColors.warning),
                      title: Text(
                          '${total - _checked.length} éléments restants à vérifier avant de clôturer la mission.'),
                    ),
                  ),
                const SizedBox(height: 12),
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: Column(
                            children: _groups.entries
                                .take(2)
                                .map((e) => _checklist(e.key, e.value))
                                .toList())),
                    const SizedBox(width: 16),
                    Expanded(
                        child: Column(children: [
                      _checklist(_groups.keys.last, _groups.values.last),
                      const SizedBox(height: 12),
                      _finalNotes(context),
                      const SizedBox(height: 12),
                      _finalActions(context),
                    ])),
                  ])
                else ...[
                  for (final group in _groups.entries) ...[
                    _checklist(group.key, group.value),
                    const SizedBox(height: 12),
                  ],
                  _finalNotes(context),
                  const SizedBox(height: 12),
                  _finalActions(context),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checklist(String title, List<String> items) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    color: AppColors.aquaInk, fontWeight: FontWeight.w600)),
            for (final item in items)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _checked.contains(item),
                title: Text(item),
                onChanged: (value) => setState(() {
                  if (value == true) {
                    _checked.add(item);
                  } else {
                    _checked.remove(item);
                  }
                }),
              ),
          ]),
        ),
      );

  Widget _finalNotes(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Commentaires du technicien',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
                controller: _comments,
                maxLines: 3,
                decoration: const InputDecoration(
                    hintText: 'Ajoutez une note finale...')),
          ]),
        ),
      );

  Widget _finalActions(BuildContext context) {
    final total = _groups.values.fold<int>(0, (n, items) => n + items.length);
    return Column(children: [
      ElevatedButton.icon(
        onPressed: _submitting ? null : () => _submitQualityAndClose(total),
        icon: _submitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.task_alt),
        label: Text(
          _submitting
              ? 'Enregistrement...'
              : 'Valider le contrôle et clôturer',
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _submitting
            ? null
            : () {
                if (_comments.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Décrivez le problème dans les commentaires avant de valider.',
                      ),
                    ),
                  );
                } else {
                  _submitQualityAndClose(total);
                }
              },
        icon:
            const Icon(Icons.report_problem_outlined, color: AppColors.error),
        label: const Text('Signaler un problème'),
      ),
    ]);
  }
}

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  int _selectedDay = 1;
  final _days = const [
    ('Lun', '7'),
    ('Mar', '8'),
    ('Mer', '9'),
    ('Jeu', '10'),
    ('Ven', '11'),
    ('Sam', '12'),
    ('Dim', '13')
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return AppShell(
      activeSection: NavSection.planning,
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          Text('Mon planning',
              style: Theme.of(context).textTheme.headlineMedium),
          const Text('Organisez votre semaine'),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          SizedBox(
                              width: 390,
                              child: Column(children: [
                                _calendar(context),
                                const SizedBox(height: 16),
                                _availability(context)
                              ])),
                          const SizedBox(width: 20),
                          Expanded(child: _daySchedule(context)),
                        ])
                  : Column(children: [
                      _calendar(context),
                      const SizedBox(height: 16),
                      _daySchedule(context),
                      const SizedBox(height: 16),
                      _availability(context)
                    ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendar(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(
                  onPressed: () {}, icon: const Icon(Icons.chevron_left)),
              Text('7 – 13 déc. 2026',
                  style: Theme.of(context).textTheme.labelLarge),
              IconButton(
                  onPressed: () {}, icon: const Icon(Icons.chevron_right)),
            ]),
            Row(
              children: List.generate(_days.length, (i) {
                final selected = i == _selectedDay;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedDay = i),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryNavy
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(children: [
                        Text(_days[i].$1,
                            style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 12)),
                        const SizedBox(height: 5),
                        Text(_days[i].$2,
                            style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : AppColors.textMain)),
                        if (i == 1)
                          const Icon(Icons.circle,
                              size: 5, color: AppColors.aquaAccent),
                      ]),
                    ),
                  ),
                );
              }),
            ),
            const Divider(height: 20),
            const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Mardi 8 décembre 2026'),
                  Text('3 rendez-vous',
                      style: TextStyle(color: AppColors.aquaInk)),
                ]),
          ]),
        ),
      );

  Widget _daySchedule(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Horaire du jour',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _Appointment(
                time: '09:00',
                client: 'Marc Tremblay',
                detail: 'Mercedes-Benz C300 · Lavage complet',
                duration: '09:00 · 75 min',
                status: 'Terminée'),
            _Appointment(
                time: '10:00',
                client: 'Sophie Martin',
                detail: 'BMW Série 3 · Nettoyage int. & ext.',
                duration: '10:30 · 90 min',
                status: 'En cours',
                active: true),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Row(children: [
                Text('12:00'),
                Expanded(child: Divider(indent: 12, endIndent: 12)),
                Text('Pause dîner'),
                Expanded(child: Divider(indent: 12))
              ]),
            ),
            _Appointment(
                time: '14:00',
                client: 'Éric Bouchard',
                detail: 'Tesla Model Y · Lavage extérieur & cire',
                duration: '14:00 · 60 min',
                status: 'Assignée'),
            for (final time in ['15:00', '16:00', '17:00'])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  Text(time,
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const Expanded(child: Divider(indent: 12))
                ]),
              ),
          ]),
        ),
      );

  Widget _availability(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Mes disponibilités',
                  style: Theme.of(context).textTheme.titleMedium),
              const Text('Lun – Sam',
                  style: TextStyle(color: AppColors.aquaInk)),
            ]),
            const SizedBox(height: 12),
            const _InfoLine(
                Icons.access_time, 'Plages disponibles · 08:00 – 18:00'),
            const _InfoLine(Icons.event_busy, 'Jours indisponibles · Dimanche'),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Mes disponibilités'),
                  content: const Text(
                      'Disponibilités actuelles : lundi au samedi, de 08:00 à 18:00.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Fermer'))
                  ],
                ),
              ),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text('Modifier mes disponibilités'),
            ),
          ]),
        ),
      );
}

class FinancesScreen extends StatelessWidget {
  const FinancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return AppShell(
      activeSection: NavSection.finances,
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          Text('Mes finances',
              style: Theme.of(context).textTheme.headlineMedium),
          const Text('Suivez vos revenus et paiements'),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(children: [
                if (wide)
                  Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 5, child: _balanceCard(context)),
                        const SizedBox(width: 16),
                        const Expanded(flex: 7, child: _FinancialStats()),
                      ])
                else ...[
                  _balanceCard(context),
                  const SizedBox(height: 12),
                  const _FinancialStats(),
                ],
                const SizedBox(height: 16),
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Expanded(child: _EarningsChart()),
                    const SizedBox(width: 16),
                    const Expanded(child: _MissionBreakdown()),
                  ])
                else ...[
                  const _EarningsChart(),
                  const SizedBox(height: 16),
                  const _MissionBreakdown(),
                ],
                const SizedBox(height: 16),
                const _Transactions(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(BuildContext context) => Card(
        color: AppColors.primaryNavy,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Solde disponible',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            Text('485,00 \$ CAD',
                style: Theme.of(context)
                    .textTheme
                    .headlineLarge
                    ?.copyWith(color: Colors.white)),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.aquaAccent,
                  foregroundColor: AppColors.onAquaAccent),
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.payoutRequest),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Demander un retrait'),
            ),
          ]),
        ),
      );
}

class _FinancialStats extends StatelessWidget {
  const _FinancialStats();
  @override
  Widget build(BuildContext context) => Column(children: [
        Row(children: const [
          Expanded(
              child: _StatCard(label: 'Gains aujourd’hui', value: '189,00 \$')),
          SizedBox(width: 8),
          Expanded(
              child:
                  _StatCard(label: 'Gains cette semaine', value: '620,00 \$')),
        ]),
        const SizedBox(height: 8),
        Row(children: const [
          Expanded(
              child: _StatCard(label: 'Total versé', value: '2 450,00 \$')),
          SizedBox(width: 8),
          Expanded(
              child:
                  _StatCard(label: 'Paiements en attente', value: '125,00 \$')),
        ]),
        const SizedBox(height: 8),
        const _StatCard(
            label: 'Pourboires cumulés · 100 % versés au technicien',
            value: '86,00 \$'),
      ]);
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 7),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
      );
}

class _EarningsChart extends StatelessWidget {
  const _EarningsChart();
  @override
  Widget build(BuildContext context) {
    const values = [0.45, 0.85, 0.60, 0.70, 0.50, 0.92, 0.30];
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Revenus de la semaine · 620,00 \$',
              style: Theme.of(context).textTheme.titleMedium),
          const Text('Lundi à dimanche (CAD)'),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                  values.length,
                  (i) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: values[i],
                                      child: Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: i == 1
                                              ? AppColors.aquaAccent
                                              : AppColors.aquaLight,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(days[i],
                                    style:
                                        Theme.of(context).textTheme.labelSmall),
                              ]),
                        ),
                      )),
            ),
          ),
        ]),
      ),
    );
  }
}

class _MissionBreakdown extends StatelessWidget {
  const _MissionBreakdown();
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Détail par mission · RL-2026-0841',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            const _InfoLine(Icons.receipt_long, 'Facture client · 110,00 \$'),
            const _InfoLine(Icons.remove_circle_outline,
                'Commission ELT LAVE-AUTO (15 %) · - 16,50 \$'),
            const _InfoLine(
                Icons.volunteer_activism, 'Pourboire client · + 12,00 \$'),
            const Divider(),
            const _InfoLine(Icons.account_balance_wallet_outlined,
                'Revenu net technicien · 105,50 \$'),
            const SizedBox(height: 10),
            const Text(
                'Les pourboires sont reversés à 100 % au technicien, sans commission.'),
          ]),
        ),
      );
}

class _Transactions extends StatelessWidget {
  const _Transactions();
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Historique des transactions',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final row in [
              ('RL-2026-0841', '8 déc. 2026', '105,50 \$', 'Versé'),
              ('RL-2026-0840', '7 déc. 2026', '142,00 \$', 'Versé'),
              ('RL-2026-0839', '6 déc. 2026', '125,00 \$', 'En attente'),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.$1),
                subtitle: Text(row.$2),
                trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(row.$3,
                          style: Theme.of(context).textTheme.labelLarge),
                      Text(row.$4,
                          style: const TextStyle(color: AppColors.aquaInk)),
                    ]),
              ),
          ]),
        ),
      );
}

class PayoutRequestScreen extends StatefulWidget {
  const PayoutRequestScreen({super.key});

  @override
  State<PayoutRequestScreen> createState() => _PayoutRequestScreenState();
}

class _PayoutRequestScreenState extends State<PayoutRequestScreen> {
  static const _balance = 485.0;
  final _amountController = TextEditingController(text: '100');
  final _emailController = TextEditingController(text: 'jean.gagnon@rlauto.ca');
  String _method = 'Virement Interac';

  double get _amount =>
      double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0;

  @override
  void dispose() {
    _amountController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _amount >= 25 && _amount <= _balance;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Column(children: [
      Card(
        color: AppColors.primaryNavy,
        child: const ListTile(
          title:
              Text('Solde disponible', style: TextStyle(color: Colors.white70)),
          subtitle: Text('485,00 \$ CAD',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          trailing: Text('Min. 25,00 \$',
              style: TextStyle(color: AppColors.aquaAccent)),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Montant à retirer',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(suffixText: '\$ CAD'),
              onChanged: (_) => setState(() {}),
            ),
            if (!valid)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                    'Le montant doit être compris entre 25,00 \$ et 485,00 \$ CAD.',
                    style: TextStyle(color: AppColors.error)),
              ),
            const SizedBox(height: 10),
            Wrap(
                spacing: 6,
                children: [25, 50, 100, 485]
                    .map((n) => OutlinedButton(
                          onPressed: () {
                            _amountController.text = '$n';
                            setState(() {});
                          },
                          child: Text(n == 485 ? 'Maximum' : '$n \$'),
                        ))
                    .toList()),
            const Divider(),
            _InfoLine(Icons.account_balance_wallet_outlined,
                'Solde restant après retrait · ${(_balance - _amount).clamp(0, _balance).toStringAsFixed(2)} \$ CAD'),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mode de paiement',
                style: Theme.of(context).textTheme.titleMedium),
            RadioGroup<String>(
              groupValue: _method,
              onChanged: (value) {
                if (value != null) setState(() => _method = value);
              },
              child: Column(
                children: [
                  for (final method in [
                    'Virement Interac',
                    'Dépôt direct bancaire',
                    'Carte de débit'
                  ])
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: method,
                      title: Text(method),
                      subtitle: Text(method == 'Virement Interac'
                          ? 'Recevoir votre paiement par Interac'
                          : method == 'Dépôt direct bancaire'
                              ? 'Transfert vers votre compte canadien'
                              : 'Visa Débit et Mastercard Débit admissibles'),
                    ),
                ],
              ),
            ),
            if (_method == 'Virement Interac') ...[
              const Text('Courriel Interac'),
              const SizedBox(height: 6),
              TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress),
            ],
            if (_method == 'Dépôt direct bancaire') ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Institution'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Transit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const TextField(
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Numéro de compte'),
              ),
            ],
          ]),
        ),
      ),
    ]);

    return AppShell(
      activeSection: NavSection.finances,
      showBottomNav: false,
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          Row(children: [
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back)),
            Text('Demande de retrait',
                style: Theme.of(context).textTheme.headlineMedium),
          ]),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Expanded(flex: 7, child: form),
                          const SizedBox(width: 16),
                          Expanded(
                              flex: 5, child: _payoutSummary(context, valid)),
                        ])
                  : Column(children: [
                      form,
                      const SizedBox(height: 12),
                      _payoutSummary(context, valid)
                    ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payoutSummary(BuildContext context, bool valid) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Résumé', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _InfoLine(Icons.payments_outlined,
                'Montant du retrait · ${_amount.toStringAsFixed(2)} \$ CAD'),
            _InfoLine(
                Icons.account_balance_outlined, 'Mode de paiement · $_method'),
            const _InfoLine(Icons.receipt_outlined,
                'Frais applicables · 0,00 \$ (Gratuit)'),
            const _InfoLine(
                Icons.schedule, 'Délai estimé · Instantané à 30 min'),
            const SizedBox(height: 12),
            const Text(
                'Vos renseignements financiers sont chiffrés et protégés selon les normes canadiennes.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: valid ? _confirmRequest : null,
              child: const Text('Confirmer ma demande'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
          ]),
        ),
      );

  Future<void> _confirmRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Demande enregistrée'),
        content: Text(
            'Votre demande de ${_amount.toStringAsFixed(2)} \$ par $_method est prête à être traitée.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Terminé'))
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.finances);
    }
  }
}

class _NotificationData {
  const _NotificationData({
    required this.id,
    required this.category,
    required this.icon,
    required this.title,
    required this.detail,
    required this.time,
    required this.isRead,
    this.actionHref = '',
  });

  factory _NotificationData.fromJson(Map<String, dynamic> json) {
    String? stringField(Iterable<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
        if (value is int) return value.toString();
      }
      return null;
    }

    final id = stringField(['id', 'notification_id', 'uuid']);
    final title = stringField(['title', 'subject', 'name']);
    if (id == null || title == null) {
      throw const FormatException(
        'La notification reçue ne contient pas son identifiant ou son titre.',
      );
    }
    final rawCategory =
        (stringField(['category', 'type', 'notification_type']) ?? '')
            .toLowerCase();
    final actionHref =
        (stringField(['actionHref', 'action_url', 'actionUrl']) ?? '')
            .toLowerCase();
    final detail =
        stringField(['desc', 'message', 'body', 'description', 'detail']) ?? '';
    final haystack =
        '$rawCategory $actionHref ${title.toLowerCase()} ${detail.toLowerCase()}';
    final category = (rawCategory.contains('payment') ||
            rawCategory.contains('payout') ||
            rawCategory.contains('paiement') ||
            actionHref.contains('finance') ||
            haystack.contains('paiement') ||
            haystack.contains('retrait') ||
            haystack.contains('pourboire') ||
            haystack.contains('gain'))
        ? 'Paiements'
        : (rawCategory.contains('mission') ||
                actionHref.contains('mission') ||
                haystack.contains('mission') ||
                haystack.contains('intervention') ||
                haystack.contains('proposition'))
            ? 'Missions'
            : 'Système';
    final rawTime =
        stringField(['createdAt', 'created_at', 'sentAt', 'sent_at', 'time']);
    final date = rawTime == null ? null : DateTime.tryParse(rawTime);
    final readValue = json['isRead'] ?? json['is_read'] ?? json['read'];
    final readAt = json['readAt'] ?? json['read_at'];

    return _NotificationData(
      id: id,
      category: category,
      icon: category == 'Missions'
          ? Icons.local_car_wash_outlined
          : category == 'Paiements'
              ? Icons.payments_outlined
              : haystack.contains('document')
                  ? Icons.folder_shared_outlined
                  : Icons.notifications_outlined,
      title: title,
      detail: detail,
      time: date == null
          ? (rawTime ?? '')
          : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
      isRead: readValue == true || readAt != null,
      actionHref: actionHref,
    );
  }

  final String id;
  final String category;
  final IconData icon;
  final String title;
  final String detail;
  final String time;
  final bool isRead;
  final String actionHref;

  _NotificationData copyWith({bool? isRead}) => _NotificationData(
        id: id,
        category: category,
        icon: icon,
        title: title,
        detail: detail,
        time: time,
        isRead: isRead ?? this.isRead,
        actionHref: actionHref,
      );
}

class NotificationsScreen extends StatefulWidget {
  NotificationsScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'Toutes';
  List<_NotificationData> _notifications = [];
  final _pendingReads = <String>{};
  bool _isLoading = true;
  bool _isMarkingAllRead = false;
  String? _errorMessage;
  StreamSubscription<Map<String, dynamic>>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_loadNotifications());
    _realtimeSubscription = RealtimeService.instance.events.listen((event) {
      if (event['type'] == 'notification') {
        unawaited(_loadNotifications());
      }
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await widget.apiClient.getJson('/api/v1/notifications/');
      final notifications = _parseNotifications(response);
      if (!mounted) return;
      setState(() => _notifications = notifications);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(
          () => _errorMessage = 'Réponse de notifications invalide : $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_NotificationData> _parseNotifications(Object? response) {
    Object? payload = response;
    final envelope = payload;
    if (envelope is Map<String, dynamic>) {
      for (final key in ['results', 'notifications', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    if (payload is! List) {
      throw const FormatException(
        'Le serveur n’a pas renvoyé une liste de notifications.',
      );
    }
    return payload.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Une notification reçue n’a pas le format attendu.',
        );
      }
      return _NotificationData.fromJson(item);
    }).toList();
  }

  Future<void> _markRead(_NotificationData notification) async {
    if (notification.isRead || _pendingReads.contains(notification.id)) return;
    setState(() => _pendingReads.add(notification.id));
    try {
      await widget.apiClient.postJson(
        '/api/v1/notifications/${Uri.encodeComponent(notification.id)}/read/',
      );
      if (!mounted) return;
      setState(() {
        final index =
            _notifications.indexWhere((item) => item.id == notification.id);
        if (index >= 0) {
          _notifications[index] = _notifications[index].copyWith(isRead: true);
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de marquer comme lu : $error')),
      );
    } finally {
      if (mounted) setState(() => _pendingReads.remove(notification.id));
    }
  }

  void _openNotification(_NotificationData notification) {
    unawaited(_markRead(notification));
    final text =
        '${notification.actionHref} ${notification.title.toLowerCase()} ${notification.detail.toLowerCase()}';
    if (text.contains('document')) {
      Navigator.pushNamed(context, AppRoutes.documents);
    } else if (notification.category == 'Paiements') {
      Navigator.pushNamed(context, AppRoutes.finances);
    } else if (notification.category == 'Missions') {
      Navigator.pushNamed(context, AppRoutes.missions);
    }
  }

  Future<void> _markAllRead() async {
    final unread = _notifications.where((notification) => !notification.isRead);
    if (unread.isEmpty || _isMarkingAllRead) return;
    setState(() {
      _isMarkingAllRead = true;
      _pendingReads.addAll(unread.map((notification) => notification.id));
    });
    try {
      for (final notification in unread) {
        await widget.apiClient.postJson(
          '/api/v1/notifications/${Uri.encodeComponent(notification.id)}/read/',
        );
        if (!mounted) return;
        setState(() {
          final index =
              _notifications.indexWhere((item) => item.id == notification.id);
          if (index >= 0) {
            _notifications[index] =
                _notifications[index].copyWith(isRead: true);
          }
        });
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de tout marquer comme lu : $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMarkingAllRead = false;
          _pendingReads.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['Toutes', 'Missions', 'Paiements', 'Système'];
    final items = _notifications
        .where((notification) =>
            _filter == 'Toutes' || notification.category == _filter)
        .toList();
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final width = MediaQuery.sizeOf(context).width;

    return AppShell(
      activeSection: NavSection.notifications,
      child: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: width >= 960 ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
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
                                'Notifications',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Restez informé de votre activité en temps réel',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories
                            .map((category) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(category),
                                    selected: _filter == category,
                                    onSelected: (_) =>
                                        setState(() => _filter = category),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              'ALERTES',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                            ),
                            if (unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.aquaLight,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.full),
                                ),
                                child: Text(
                                  '$unreadCount non lue${unreadCount > 1 ? 's' : ''}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.onAquaLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: (_isMarkingAllRead || unreadCount == 0)
                              ? null
                              : _markAllRead,
                          child: _isMarkingAllRead
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Tout marquer comme lu'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 32,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Notifications indisponibles',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _loadNotifications,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 42,
                                color: AppColors.aquaInk,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Aucune notification',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Les nouvelles alertes apparaîtront ici en temps réel.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              _NotificationTile(
                                notification: items[i],
                                read: items[i].isRead,
                                onTap: _pendingReads.contains(items[i].id)
                                    ? null
                                    : () => _openNotification(items[i]),
                              ),
                              if (i < items.length - 1)
                                const Divider(height: 1, indent: 72),
                            ],
                          ],
                        ),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.read,
    required this.onTap,
  });

  final _NotificationData notification;
  final bool read;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isPayment = notification.category == 'Paiements';
    return Container(
      color: read
          ? Colors.transparent
          : AppColors.aquaLight.withValues(alpha: 0.25),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              isPayment ? AppColors.successLight : AppColors.aquaLight,
          child: Icon(
            notification.icon,
            color: isPayment ? AppColors.success : AppColors.aquaInk,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                notification.title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: read ? FontWeight.w500 : FontWeight.w700,
                    ),
              ),
            ),
            if (notification.time.isNotEmpty)
              Text(
                notification.time,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            if (!read) ...[
              const SizedBox(width: 6),
              const Icon(Icons.circle, size: 8, color: AppColors.aquaAccent),
            ],
          ],
        ),
        subtitle: notification.detail.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  notification.detail,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            : null,
      ),
    );
  }
}

class _ScreenHeading extends StatelessWidget {
  const _ScreenHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Row(children: [
        const AppBackButton(fallbackRoute: AppRoutes.missions),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
          ]),
        ),
      ]);
}

class _ActionFooter extends StatelessWidget {
  const _ActionFooter({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(top: BorderSide(color: AppColors.outlineSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(onPressed: onPressed, child: Text(label)),
              ),
            ),
          ),
        ),
      );
}

class _PhotoCategory extends StatelessWidget {
  const _PhotoCategory({
    required this.title,
    required this.description,
    required this.icon,
    required this.photos,
    required this.onTakeCamera,
    required this.onPickGallery,
    required this.onRemovePhoto,
    required this.onPreviewPhoto,
  });

  final String title;
  final String description;
  final IconData icon;
  final List<MapEntry<int, _FieldPhoto>> photos;
  final VoidCallback onTakeCamera;
  final VoidCallback onPickGallery;
  final ValueChanged<int> onRemovePhoto;
  final ValueChanged<_FieldPhoto> onPreviewPhoto;

  @override
  Widget build(BuildContext context) {
    final count = photos.length;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(
          color: count > 0 ? AppColors.aquaAccent : AppColors.outlineSubtle,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.aquaInk),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.aquaInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: count > 0
                        ? AppColors.successLight
                        : AppColors.surfaceBg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(
                      color: count > 0
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.outlineSubtle,
                    ),
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'photo' : 'photos'}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: count > 0
                              ? AppColors.onSuccess
                              : AppColors.textSecondary,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            if (photos.isEmpty)
              InkWell(
                onTap: onTakeCamera,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.aquaAccent.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_a_photo_outlined,
                        size: 20,
                        color: AppColors.aquaInk,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Appuyez pour prendre une photo',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: AppColors.primaryNavy,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in photos)
                    Stack(
                      children: [
                        InkWell(
                          onTap: () => onPreviewPhoto(entry.value),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            width: 84,
                            height: 84,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppColors.aquaLight,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border:
                                  Border.all(color: AppColors.outlineSubtle),
                            ),
                            child: entry.value.bytes != null
                                ? Image.memory(
                                    entry.value.bytes!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.broken_image_outlined,
                                        color: AppColors.aquaInk,
                                      );
                                    },
                                  )
                                : (entry.value.imageUrl != null &&
                                        entry.value.imageUrl!.isNotEmpty)
                                    ? Image.network(
                                        entry.value.imageUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return const Icon(
                                            Icons.cloud_done_outlined,
                                            color: AppColors.aquaInk,
                                          );
                                        },
                                      )
                                    : const Icon(
                                        Icons.photo_outlined,
                                        color: AppColors.aquaInk,
                                      ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: InkWell(
                            onTap: () => onRemovePhoto(entry.key),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 240;
                final cameraButton = ElevatedButton.icon(
                  onPressed: onTakeCamera,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  icon: const Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: AppColors.aquaAccent,
                  ),
                  label: const Text('Caméra'),
                );
                final galleryButton = OutlinedButton.icon(
                  onPressed: onPickGallery,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galerie'),
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cameraButton,
                      const SizedBox(height: 8),
                      galleryButton,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: cameraButton),
                    const SizedBox(width: 10),
                    Expanded(child: galleryButton),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Appointment extends StatelessWidget {
  const _Appointment({
    required this.time,
    required this.client,
    required this.detail,
    required this.duration,
    required this.status,
    this.active = false,
  });
  final String time;
  final String client;
  final String detail;
  final String duration;
  final String status;
  final bool active;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 54,
              child: Padding(
                  padding: const EdgeInsets.only(top: 10), child: Text(time))),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: active ? AppColors.aquaLight : AppColors.surfaceBg,
                border: Border.all(
                    color: active
                        ? AppColors.aquaAccent
                        : AppColors.outlineSubtle),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                              child: Text(client,
                                  style:
                                      Theme.of(context).textTheme.labelLarge)),
                          Text(status,
                              style: Theme.of(context).textTheme.labelSmall),
                        ]),
                    Text(detail, style: Theme.of(context).textTheme.bodySmall),
                    Text(duration,
                        style: Theme.of(context).textTheme.labelSmall),
                  ]),
            ),
          ),
        ]),
      );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text, {this.light = false});
  final IconData icon;
  final String text;
  final bool light;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icon,
              size: 18,
              color: light ? AppColors.aquaAccent : AppColors.aquaInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: light ? Colors.white70 : AppColors.textSecondary)),
          ),
        ]),
      );
}

Widget _lightText(String text) => Text(text,
    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500));
