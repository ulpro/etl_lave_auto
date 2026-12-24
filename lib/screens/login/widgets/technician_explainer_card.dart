part of '../login_screen.dart';

/// Carte visuelle explicative : photo d'un technicien ELT Lave-Auto en action
/// + bandeau récapitulatif des 3 étapes d'une intervention.
class _TechnicianExplainerCard extends StatelessWidget {
  const _TechnicianExplainerCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.outlineSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Visuel photo 16:9 avec dégradé marine et légende explicative
          SizedBox(
            height: 176,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  kTechnicianHeroAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.primaryNavy,
                    child: const Center(
                      child: Icon(
                        Icons.local_car_wash_rounded,
                        size: 48,
                        color: AppColors.aquaAccent,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.15, 0.55, 1.0],
                      colors: [
                        AppColors.primaryNavy.withValues(alpha: 0.12),
                        AppColors.primaryNavy.withValues(alpha: 0.40),
                        AppColors.primaryNavy.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: AppColors.aquaAccent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.aquaAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Opérations mobiles · Québec',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onPrimaryNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Comment fonctionne votre journée ?',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.onPrimaryNavy,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pilotez chaque intervention de A à Z depuis votre mobile.',
                        style: textTheme.bodySmall?.copyWith(
                          color:
                              AppColors.onPrimaryNavy.withValues(alpha: 0.84),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bandeau explicatif des 3 étapes terrain
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: LayoutBuilder(
              builder: (context, box) {
                const steps = [
                  (
                    Icons.bolt_rounded,
                    '1. Mission',
                    'Offre reçue en direct',
                  ),
                  (
                    Icons.photo_camera_outlined,
                    '2. Terrain',
                    'Photos & checklist',
                  ),
                  (
                    Icons.payments_outlined,
                    '3. Paiement',
                    'Gains nets en CAD',
                  ),
                ];

                if (box.maxWidth < 280) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < steps.length; i++) ...[
                        _WorkflowStepRow(
                          icon: steps[i].$1,
                          title: steps[i].$2,
                          subtitle: steps[i].$3,
                        ),
                        if (i < steps.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < steps.length; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: i == 1 ? 6 : 2,
                          ),
                          child: _WorkflowStepColumn(
                            icon: steps[i].$1,
                            title: steps[i].$2,
                            subtitle: steps[i].$3,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkflowStepColumn extends StatelessWidget {
  const _WorkflowStepColumn({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.aquaLight,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, size: 18, color: AppColors.aquaInk),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          textAlign: TextAlign.center,
          style: textTheme.labelMedium?.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryNavy,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            height: 1.25,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _WorkflowStepRow extends StatelessWidget {
  const _WorkflowStepRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryNavy,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
