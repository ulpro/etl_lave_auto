import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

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
    'État de la peinture',
  ];

  static const _interior = [
    'Sièges',
    'Tableau de bord',
    'Tapis',
    'Coffre',
    'Surfaces intérieures',
  ];

  // Aucune anomalie ni note fictive pré-remplie : l'utilisateur constate lui-même.
  final Map<String, String?> _status = {};
  final _notes = TextEditingController();
  Map<String, dynamic>? _mission;
  bool _submitting = false;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  int get _totalItems => _exterior.length + _interior.length;
  int get _inspectedCount =>
      [..._exterior, ..._interior].where((k) => _status[k] != null).length;

  @override
  void initState() {
    super.initState();
    if (widget.missionId != null && widget.missionId!.isNotEmpty) {
      _loadMission();
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadMission() async {
    try {
      final data = await _api.getJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/',
      );
      if (mounted && data is Map<String, dynamic>) {
        setState(() => _mission = data);
      }
    } on ApiException {
      // Garde les libellés neutres '—' si hors ligne.
    }
  }

  void _markAllGood() {
    setState(() {
      for (final item in [..._exterior, ..._interior]) {
        _status[item] ??= 'Bon état';
      }
    });
  }

  String _vehicleSummaryLabel() {
    final v = _mission?['vehicle'];
    final c = _mission?['client'];
    final parts = <String>[];
    if (v is Map) {
      final car = '${v['brand'] ?? ''} ${v['model'] ?? ''}'.trim();
      if (car.isNotEmpty) parts.add(car);
      final plate = v['licensePlate']?.toString().trim() ?? '';
      if (plate.isNotEmpty) parts.add(plate);
    }
    if (c is Map) {
      final client = '${c['firstName'] ?? ''} ${c['lastName'] ?? ''}'.trim();
      if (client.isNotEmpty) parts.add(client);
    }
    return parts.isEmpty ? 'Véhicule · —' : parts.join(' · ');
  }

  Future<void> _validateInspection() async {
    if (_submitting) return;
    final missionId = widget.missionId;
    if (missionId != null && missionId.isNotEmpty) {
      setState(() => _submitting = true);
      try {
        await _api.postJson(
          '/api/v1/technician/missions/${Uri.encodeComponent(missionId)}/status/',
          body: {
            'status': 'EN_COURS',
            'comment': _notes.text.trim(),
          },
        );
      } on ApiException {
        // La mission peut déjà être en cours ; on poursuit vers les photos.
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Inspection enregistrée.'),
        ),
      );
    Navigator.pushNamed(
      context,
      AppRoutes.fieldPhotos,
      arguments: widget.missionId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final inspected = _inspectedCount;
    final total = _totalItems;
    final anomalies =
        _status.values.where((s) => s != null && s != 'Bon état').length;
    final completionPct = ((inspected / total) * 100).round();

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: MissionActionFooter(
        label: _submitting ? 'Validation...' : 'Valider l’inspection',
        helperText: inspected < total
            ? '${total - inspected} point(s) restant(s) à vérifier'
            : null,
        onPressed: (inspected == total && !_submitting)
            ? _validateInspection
            : null,
      ),
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          MissionScreenHeading(
            title: 'Inspection du véhicule',
            subtitle: widget.missionId ?? 'Inspection préalable',
          ),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  Card(
                    clipBehavior: Clip.antiAlias,
                    color: AppColors.primaryNavy,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 24,
                              runSpacing: 10,
                              children: [
                                _lightText(_vehicleSummaryLabel()),
                                _lightText('Inspectés $inspected / $total'),
                                _lightText('Anomalies $anomalies'),
                                _lightText('Complétion $completionPct %'),
                              ],
                            ),
                          ),
                          if (inspected < total)
                            TextButton(
                              onPressed: _markAllGood,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.aquaAccent,
                                minimumSize: const Size(0, 36),
                              ),
                              child: const Text('Tout marquer OK'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _inspectionCard(
                            context,
                            'État extérieur',
                            _exterior,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _inspectionCard(
                            context,
                            'État intérieur',
                            _interior,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _inspectionCard(context, 'État extérieur', _exterior),
                    const SizedBox(height: 16),
                    _inspectionCard(context, 'État intérieur', _interior),
                  ],
                  const SizedBox(height: 16),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (anomalies > 0)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.warning,
                              ),
                              title: Text(
                                '$anomalies anomalie(s) signalée(s) : documentez-les par photo avant de démarrer.',
                              ),
                            ),
                          Text(
                            'Observations complémentaires',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _notes,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText:
                                  'Décrivez toute rayure, bosse ou anomalie constatée...',
                            ),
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inspectionCard(
    BuildContext context,
    String title,
    List<String> items,
  ) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final item in items) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item, style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (final option in const [
                          'Bon état',
                          'À signaler',
                          'Endommagé',
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  backgroundColor: _status[item] == option
                                      ? (option == 'Bon état'
                                          ? AppColors.successLight
                                          : AppColors.warningLight)
                                      : AppColors.surfaceCard,
                                ),
                                onPressed: () =>
                                    setState(() => _status[item] = option),
                                child: Text(
                                  option,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _lightText(String text) => Text(
        text,
        style: const TextStyle(
          color: AppColors.onPrimaryNavy,
          fontWeight: FontWeight.w500,
        ),
      );
}
