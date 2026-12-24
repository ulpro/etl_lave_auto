import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';

class MissionProposalScreen extends StatefulWidget {
  const MissionProposalScreen({
    super.key,
    this.proposal,
    this.apiClient,
  });

  final Map<String, dynamic>? proposal;
  final ApiClient? apiClient;

  @override
  State<MissionProposalScreen> createState() => _MissionProposalScreenState();
}

class _MissionProposalScreenState extends State<MissionProposalScreen> {
  static const _reasons = <(String code, String label)>[
    ('unavailable', 'Indisponible'),
    ('distance', 'Trop éloigné'),
    ('schedule', 'Planning incompatible'),
    ('other', 'Autre motif'),
  ];

  Map<String, dynamic>? _proposal;
  int _totalSeconds = 60;
  int _remainingSeconds = 60;
  Timer? _timer;
  bool _loading = true;
  bool _submitting = false;
  bool _showRefusalForm = false;
  String _refusalReason = 'unavailable';
  String? _errorMessage;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;

  @override
  void initState() {
    super.initState();
    if (widget.proposal != null && widget.proposal!.isNotEmpty) {
      _applyProposal(widget.proposal!);
      _loading = false;
    }
    unawaited(_fetchActiveProposal());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchActiveProposal() async {
    if (_proposal == null) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final response = await _api.getJson('/api/v1/dispatch/proposals/');
      final list = response is List
          ? response
          : (response is Map<String, dynamic> && response['results'] is List)
              ? response['results'] as List
              : const <Object?>[];

      final proposals = list
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;
      if (proposals.isNotEmpty) {
        final targetId = _proposalId(_proposal);
        final match = targetId == null
            ? proposals.first
            : proposals.firstWhere(
                (p) => _proposalId(p) == targetId,
                orElse: () => proposals.first,
              );
        setState(() {
          _applyProposal(match);
          _errorMessage = null;
        });
      } else if (widget.proposal == null) {
        setState(() {
          _proposal = null;
          _timer?.cancel();
        });
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_proposal == null) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyProposal(Map<String, dynamic> data) {
    _proposal = data;
    final rem = _computeRemainingSeconds(data);
    _remainingSeconds = rem;
    _totalSeconds = rem > 60 ? rem : 60;
    _startTimer();
  }

  int _computeRemainingSeconds(Map<String, dynamic> data) {
    final rawRem = data['remainingSeconds'] ?? data['remaining_seconds'];
    if (rawRem is int) return rawRem.clamp(0, 3600);
    if (rawRem is num) return rawRem.round().clamp(0, 3600);

    final rawExpires = (data['expiresAt'] ?? data['expires_at'])?.toString();
    if (rawExpires != null && rawExpires.isNotEmpty) {
      final dt = DateTime.tryParse(rawExpires);
      if (dt != null) {
        final diff = dt.difference(DateTime.now().toUtc()).inSeconds;
        return diff.clamp(0, 3600);
      }
    }
    return 45;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 0) {
        timer.cancel();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String? _proposalId(Map<String, dynamic>? data) {
    if (data == null) return null;
    final raw = data['id'] ?? data['proposalId'] ?? data['proposal_id'];
    final str = raw?.toString().trim();
    return (str != null && str.isNotEmpty) ? str : null;
  }

  String get _bookingReference {
    final ref = (_proposal?['bookingReference'] ??
            _proposal?['bookingRef'] ??
            _proposal?['reference'] ??
            '')
        .toString()
        .trim();
    return ref.isNotEmpty ? ref : 'Mission ELT';
  }

  String get _earningsLabel {
    final raw = _proposal?['estimatedEarnings'] ??
        _proposal?['estimated_earnings'] ??
        _proposal?['totalPrice'];
    if (raw == null) return '— \$ CAD';
    final parsed = double.tryParse(raw.toString().replaceAll(',', '.'));
    if (parsed == null) return '$raw \$ CAD';
    return '${parsed.toStringAsFixed(2).replaceAll('.', ',')} \$ CAD';
  }

  String get _durationLabel {
    final mins = _proposal?['durationMinutes'] ?? _proposal?['duration_minutes'];
    if (mins is num && mins > 0) return '${mins.round()} minutes';
    return 'Durée standard';
  }

  String get _serviceLabel {
    final s = (_proposal?['serviceName'] ?? _proposal?['service_name'] ?? '')
        .toString()
        .trim();
    return s.isNotEmpty ? s : 'Intervention esthétique automobile';
  }

  String get _vehicleLabel {
    final v = (_proposal?['vehicleLabel'] ?? _proposal?['vehicle_label'] ?? '')
        .toString()
        .trim();
    return v.isNotEmpty ? v : 'Véhicule client';
  }

  String get _addressLabel {
    final a = (_proposal?['addressLabel'] ??
            _proposal?['address_label'] ??
            _proposal?['city'] ??
            '')
        .toString()
        .trim();
    return a.isNotEmpty ? a : 'Secteur assigné';
  }

  Future<void> _respond({required bool accept, String reason = ''}) async {
    final id = _proposalId(_proposal);
    if (id == null || _submitting) return;

    setState(() => _submitting = true);
    try {
      await _api.postJson(
        '/api/v1/dispatch/proposals/${Uri.encodeComponent(id)}/respond/',
        body: {
          'accept': accept,
          if (!accept && reason.isNotEmpty) 'reason': reason,
        },
      );
      if (!mounted) return;
      _timer?.cancel();
      if (accept) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mission $_bookingReference acceptée !')),
        );
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.missionDetail,
          arguments: _bookingReference,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Proposition refusée.')),
        );
        _closeScreen();
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action impossible : ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _closeScreen() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 600;
    final expired =
        _proposal != null && _remainingSeconds <= 0 && !_showRefusalForm;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkSystemUiOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.primaryNavy,
        body: SafeArea(
          child: Stack(
            children: [
              Align(
                alignment: isDesktop ? Alignment.center : Alignment.bottomCenter,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(isDesktop ? 32 : 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 520 : 440),
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Poignée supérieure discrète (comme sur la maquette)
                            Container(
                              width: 40,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: AppColors.outline,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                            ),
                            if (_loading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 48),
                                child: CircularProgressIndicator(),
                              )
                            else if (_errorMessage != null)
                              _buildErrorView(context)
                            else if (_proposal == null)
                              _buildEmptyView(context)
                            else if (expired)
                              _buildExpiredView(context)
                            else if (_showRefusalForm)
                              _buildRefusalView(context)
                            else
                              _buildProposalView(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 12,
                child: IconButton(
                  tooltip: 'Fermer',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _closeScreen,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProposalView(BuildContext context) {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final progress =
        _totalSeconds > 0 ? (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0) : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.aquaLight,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 4,
                backgroundColor: AppColors.aquaAccent,
              ),
              const SizedBox(width: 8),
              Text(
                'Dispatch en direct',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: AppColors.onAquaLight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Nouvelle mission disponible',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Une intervention vous est proposée',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 112,
          height: 112,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                backgroundColor: AppColors.aquaLight,
                valueColor: const AlwaysStoppedAnimation(AppColors.aquaAccent),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$mins:$secs',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: AppColors.primaryNavy),
                    ),
                    Text(
                      'restant',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Répondez avant expiration du délai',
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: AppColors.aquaInk),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryNavy,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gains estimés',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: Colors.white70),
                    ),
                    Text(
                      _earningsLabel,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryNavy,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      _bookingReference,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: AppColors.aquaAccent),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _durationLabel,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceBg,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.outlineSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_car_wash_outlined,
                    size: 18,
                    color: AppColors.aquaInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _serviceLabel,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.directions_car_outlined,
                    size: 18,
                    color: AppColors.aquaInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _vehicleLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const Divider(color: AppColors.outlineSubtle, height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: AppColors.aquaInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _addressLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _submitting ? null : () => _respond(accept: true),
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.aquaAccent,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Accepter la mission'),
                    SizedBox(width: 8),
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.aquaAccent,
                      size: 20,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed:
              _submitting ? null : () => setState(() => _showRefusalForm = true),
          child: const Text('Refuser'),
        ),
      ],
    );
  }

  Widget _buildRefusalView(BuildContext context) {
    final selectedLabel = _reasons
        .firstWhere(
          (r) => r.$1 == _refusalReason,
          orElse: () => _reasons.first,
        )
        .$2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Motif du refus', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Indiquez pourquoi vous ne pouvez pas accepter cette mission.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        RadioGroup<String>(
          groupValue: _refusalReason,
          onChanged: (v) {
            if (v != null) setState(() => _refusalReason = v);
          },
          child: Column(
            children: _reasons.map((r) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() => _refusalReason = r.$1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.outlineSubtle),
                    ),
                    child: Row(
                      children: [
                        Radio<String>(
                          value: r.$1,
                          activeColor: AppColors.primaryNavy,
                        ),
                        Expanded(
                          child: Text(
                            r.$2,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _submitting
              ? null
              : () => _respond(accept: false, reason: selectedLabel),
          child: Text(
            _submitting ? 'Envoi...' : 'Confirmer le refus',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _submitting
              ? null
              : () => setState(() => _showRefusalForm = false),
          child: const Text('Retour'),
        ),
      ],
    );
  }

  Widget _buildExpiredView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.surfaceBg,
          child: Icon(
            Icons.timer_off_outlined,
            size: 28,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Cette proposition a expiré.',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'La mission $_bookingReference a été réattribuée à un autre technicien.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _closeScreen,
          child: const Text('Fermer'),
        ),
      ],
    );
  }

  Widget _buildEmptyView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.aquaLight,
          child: Icon(
            Icons.bolt_rounded,
            size: 28,
            color: AppColors.aquaInk,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Aucune proposition en attente',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Dès que le bot vous propose une nouvelle intervention, elle s’affichera automatiquement ici en direct.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () =>
              Navigator.pushReplacementNamed(context, AppRoutes.marketplace),
          icon: const Icon(Icons.explore_outlined, color: AppColors.aquaAccent),
          label: const Text('Voir la bourse aux missions'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _fetchActiveProposal,
          child: const Text('Actualiser'),
        ),
      ],
    );
  }

  Widget _buildErrorView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppColors.error,
          size: 32,
        ),
        const SizedBox(height: 12),
        Text(
          _errorMessage!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _fetchActiveProposal,
          child: const Text('Réessayer'),
        ),
      ],
    );
  }
}
