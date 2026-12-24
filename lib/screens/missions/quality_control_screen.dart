import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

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
  static const _groups = <String, List<String>>{
    'EXTÉRIEUR': [
      'Carrosserie nettoyée',
      'Jantes nettoyées',
      'Vitres impeccables',
      'Rétroviseurs nettoyés',
      'Finition des pneus',
    ],
    'INTÉRIEUR': [
      'Sièges nettoyés',
      'Tableau de bord nettoyé',
      'Tapis aspirés',
      'Surfaces intérieures nettoyées',
      'Coffre vérifié',
    ],
    'VÉRIFICATION FINALE': [
      'Toutes les demandes du client réalisées',
      'Photos avant/après téléversées',
      'Aucun équipement oublié',
      'Zone de travail laissée propre',
    ],
  };

  static final Set<String> _allValidItems = {
    for (final list in _groups.values) ...list,
  };

  // Initialisé vide (jamais pré-coché à 80 % par défaut).
  final Set<String> _checked = <String>{};
  final _comments = TextEditingController();
  Map<String, dynamic>? _mission;
  bool _submitting = false;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  bool get _isRemote =>
      widget.missionId != null && widget.missionId!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isRemote) {
      _loadMission();
    }
  }

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }

  Future<void> _loadMission() async {
    try {
      final data = await _api.getJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/',
      );
      if (!mounted || data is! Map<String, dynamic>) return;
      setState(() {
        _mission = data;
        final report = data['qualityReport'];
        if (report is Map) {
          if (report['exteriorClean'] == true) {
            _checked.addAll(['Carrosserie nettoyée', 'Rétroviseurs nettoyés']);
          }
          if (report['rimsGlossy'] == true) {
            _checked.addAll(['Jantes nettoyées', 'Finition des pneus']);
          }
          if (report['windowsClean'] == true) {
            _checked.add('Vitres impeccables');
          }
          if (report['interiorVacuumed'] == true) {
            _checked.addAll([
              'Sièges nettoyés',
              'Tableau de bord nettoyé',
              'Tapis aspirés',
              'Surfaces intérieures nettoyées',
              'Coffre vérifié',
            ]);
          }
          if (report['clientPresent'] == true) {
            _checked.add('Toutes les demandes du client réalisées');
          }
          final existingNotes = report['notes']?.toString() ?? '';
          if (existingNotes.isNotEmpty && _comments.text.isEmpty) {
            _comments.text = existingNotes;
          }
        }
      });
    } on ApiException {
      // Garde l'état vide si hors ligne.
    }
  }

  Map<String, Object> _buildQualityBody(int total) {
    final validCount = _checked.where(_allValidItems.contains).length;
    return {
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
      'client_signature_obtained': validCount == total,
      'notes': _comments.text.trim(),
    };
  }

  /// Transition déterministe basée sur le statut courant connu (sans retry aveugle sur 401/500).
  Future<void> _submitQualityAndClose(int total) async {
    if (!_isRemote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ouvrez le contrôle qualité depuis une mission active pour la clôturer.',
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final encodedId = Uri.encodeComponent(widget.missionId!);
    try {
      await _api.postJson(
        '/api/v1/technician/missions/$encodedId/quality/',
        body: _buildQualityBody(total),
      );

      final currentStatus =
          (_mission?['status']?.toString() ?? '').toUpperCase().trim();
      if (currentStatus != 'CONTROLE_QUALITE' && currentStatus != 'TERMINEE') {
        await _api.postJson(
          '/api/v1/technician/missions/$encodedId/status/',
          body: {'status': 'CONTROLE_QUALITE'},
        );
      }
      if (currentStatus != 'TERMINEE') {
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

  /// Signale un incident sans clôturer la mission par surprise.
  Future<void> _reportProblem(int total) async {
    final note = _comments.text.trim();
    if (note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Décrivez l’incident dans les commentaires avant de l’envoyer.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Signaler un incident ?'),
        content: const Text(
          'Votre rapport d’incident sera enregistré sur la mission sans la clôturer afin que le centre d’opérations puisse intervenir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Envoyer le signalement'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    if (!_isRemote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signalement noté en mode aperçu.')),
      );
      return;
    }

    setState(() => _submitting = true);
    final encodedId = Uri.encodeComponent(widget.missionId!);
    try {
      await _api.postJson(
        '/api/v1/technician/missions/$encodedId/quality/',
        body: {
          ..._buildQualityBody(total),
          'notes': '[INCIDENT] $note',
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Incident transmis au centre d’opérations (mission maintenue ouverte).',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d’envoyer le signalement : ${error.message}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _clientVehicleHeader() {
    final c = _mission?['client'];
    final v = _mission?['vehicle'];
    final parts = <String>[];
    if (c is Map) {
      final name = '${c['firstName'] ?? ''} ${c['lastName'] ?? ''}'.trim();
      if (name.isNotEmpty) parts.add(name);
    }
    if (v is Map) {
      final car = '${v['brand'] ?? ''} ${v['model'] ?? ''}'.trim();
      if (car.isNotEmpty) parts.add(car);
    }
    return parts.isEmpty ? 'Client & véhicule · —' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final total = _allValidItems.length;
    final validCheckedCount = _checked.where(_allValidItems.contains).length;
    final percent = total > 0 ? validCheckedCount / total : 0.0;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      child: ListView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          MissionScreenHeading(
            title: 'Contrôle qualité',
            subtitle:
                '${widget.missionId ?? 'Vérification'} · Contrôle final',
          ),
          const SizedBox(height: 18),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            color: AppColors.aquaInk,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_clientVehicleHeader())),
                          if (wide)
                            Text(
                              _mission?['serviceName']?.toString() ?? '—',
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    color: AppColors.primaryNavy,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              const Text(
                                'Complétion du contrôle',
                                style: TextStyle(
                                  color: AppColors.onPrimaryNavy,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$validCheckedCount / $total · ${(percent * 100).round()} %',
                                    style: const TextStyle(
                                      color: AppColors.aquaAccent,
                                    ),
                                  ),
                                  if (validCheckedCount < total) ...[
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () => setState(
                                        () => _checked.addAll(_allValidItems),
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            AppColors.onPrimaryNavy,
                                        minimumSize: const Size(0, 30),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text('Tout cocher'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: percent,
                            color: AppColors.aquaAccent,
                            backgroundColor:
                                AppColors.onPrimaryNavy.withValues(alpha: 0.16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (validCheckedCount < total)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      color: AppColors.aquaLight,
                      child: ListTile(
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warning,
                        ),
                        title: Text(
                          '${total - validCheckedCount} élément(s) restant(s) à vérifier avant de clôturer la mission.',
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: _groups.entries
                                .take(2)
                                .map((e) => _checklist(e.key, e.value))
                                .toList(),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: [
                              _checklist(
                                _groups.keys.last,
                                _groups.values.last,
                              ),
                              const SizedBox(height: 12),
                              _finalNotes(context),
                              const SizedBox(height: 12),
                              _finalActions(context, total, validCheckedCount),
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    for (final group in _groups.entries) ...[
                      _checklist(group.key, group.value),
                      const SizedBox(height: 12),
                    ],
                    _finalNotes(context),
                    const SizedBox(height: 12),
                    _finalActions(context, total, validCheckedCount),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checklist(String title, List<String> items) => Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.aquaInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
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
            ],
          ),
        ),
      );

  Widget _finalNotes(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Commentaires du technicien',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _comments,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Ajoutez une note finale ou décrivez un incident...',
                ),
              ),
            ],
          ),
        ),
      );

  Widget _finalActions(
    BuildContext context,
    int total,
    int validCheckedCount,
  ) {
    final canClose = !_submitting && validCheckedCount == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: canClose ? () => _submitQualityAndClose(total) : null,
          icon: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onPrimaryNavy,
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
          onPressed: _submitting ? null : () => _reportProblem(total),
          icon: const Icon(
            Icons.report_problem_outlined,
            color: AppColors.error,
          ),
          label: const Text('Signaler un problème'),
        ),
      ],
    );
  }
}
