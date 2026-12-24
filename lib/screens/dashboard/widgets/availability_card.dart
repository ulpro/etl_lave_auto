import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.isAvailable,
    required this.isUpdating,
    required this.onChanged,
  });

  final bool isAvailable;
  final bool isUpdating;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeLabel = isAvailable ? 'En service' : 'Hors ligne';
    final badgeColor = isAvailable ? AppColors.success : AppColors.outline;

    return Container(
      constraints: const BoxConstraints(minHeight: 172),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Statut de disponibilité',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.onPrimaryNavy.withValues(alpha: 0.72),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.onPrimaryNavy.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: badgeColor),
                    const SizedBox(width: 6),
                    Text(
                      badgeLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onPrimaryNavy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAvailable
                          ? 'Disponible pour le dispatch'
                          : 'Réception en pause',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.onPrimaryNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAvailable
                          ? 'Visible pour les nouvelles propositions de missions'
                          : 'Activez votre statut pour recevoir des offres',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.onPrimaryNavy.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isUpdating)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.aquaAccent,
                  ),
                )
              else
                Switch(
                  value: isAvailable,
                  onChanged: onChanged,
                  thumbColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.aquaAccent;
                    }
                    return AppColors.outline;
                  }),
                  trackColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.aquaAccent.withValues(alpha: 0.32);
                    }
                    return AppColors.onPrimaryNavy.withValues(alpha: 0.16);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
