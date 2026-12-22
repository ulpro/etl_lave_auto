import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes.dart';
import '../theme/app_theme.dart';

class MissionProposalScreen extends StatefulWidget {
  const MissionProposalScreen({super.key});

  @override
  State<MissionProposalScreen> createState() => _MissionProposalScreenState();
}

class _MissionProposalScreenState extends State<MissionProposalScreen> {
  static const int _totalSeconds = 60;
  int _remainingSeconds = 45;
  Timer? _timer;
  bool _showRefusalForm = false;
  String _refusalReason = 'unavailable';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 0) {
        timer.cancel();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 600;
    final expired = _remainingSeconds <= 0 && !_showRefusalForm;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkSystemUiOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.primaryNavy,
        body: SafeArea(
          child: Align(
            alignment: isDesktop ? Alignment.center : Alignment.bottomCenter,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 32 : 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 520 : 440),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: expired
                        ? _buildExpiredView(context)
                        : (_showRefusalForm
                            ? _buildRefusalView(context)
                            : _buildProposalView(context)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProposalView(BuildContext context) {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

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
                  radius: 4, backgroundColor: AppColors.aquaAccent),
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
                value: _remainingSeconds / _totalSeconds,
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
                    Text('restant',
                        style: Theme.of(context).textTheme.labelSmall),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gains estimés',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: Colors.white70)),
                  Text('95,00 \$ CAD',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: Colors.white)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryNavy,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      'RL-2026-0915',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: AppColors.aquaAccent),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('90 minutes',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: Colors.white70)),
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
                  const Icon(Icons.local_car_wash_outlined,
                      size: 18, color: AppColors.aquaInk),
                  const SizedBox(width: 8),
                  Text('Nettoyage intérieur et extérieur',
                      style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.directions_car_outlined,
                          size: 18, color: AppColors.aquaInk),
                      const SizedBox(width: 8),
                      Text('Audi Q5',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  Text('3,8 km',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: AppColors.aquaInk)),
                ],
              ),
              const Divider(color: AppColors.outlineSubtle, height: 18),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 18, color: AppColors.aquaInk),
                  const SizedBox(width: 8),
                  Text('Laval, Québec · Stationnement privé',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () =>
              Navigator.pushReplacementNamed(context, AppRoutes.missionDetail),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Accepter la mission'),
              SizedBox(width: 8),
              Icon(Icons.check_circle_outline_rounded,
                  color: AppColors.aquaAccent, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => setState(() => _showRefusalForm = true),
          child: const Text('Refuser'),
        ),
      ],
    );
  }

  Widget _buildRefusalView(BuildContext context) {
    final reasons = [
      ('unavailable', 'Indisponible'),
      ('distance', 'Trop éloigné'),
      ('schedule', 'Planning incompatible'),
      ('other', 'Autre motif'),
    ];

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
            children: reasons.map((r) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() => _refusalReason = r.$1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                        Text(r.$2,
                            style: Theme.of(context).textTheme.bodySmall),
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
          onPressed: () => Navigator.pop(context),
          child: const Text('Confirmer le refus'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() => _showRefusalForm = false),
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
          child: Icon(Icons.timer_off_outlined,
              size: 28, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Text('Cette proposition a expiré.',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          'La mission RL-2026-0915 a été réattribuée à un autre technicien.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
