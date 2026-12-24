import 'package:flutter/material.dart';

import '../../../routes.dart';
import '../../../services/dashboard_payload.dart';
import '../../../theme/app_theme.dart';

class ActiveMissionCard extends StatelessWidget {
  const ActiveMissionCard({super.key, required this.mission});

  final DashboardMissionSummary? mission;

  @override
  Widget build(BuildContext context) {
    final current = mission;
    if (current == null) {
      return _buildEmptyMissionCard(context);
    }

    final textTheme = Theme.of(context).textTheme;
    final heading =
        current.isUpcoming ? 'Prochaine mission' : 'Mission en cours';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(heading, style: textTheme.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    current.reference,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.onAquaLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  if (current.client != null)
                    Text('Client : ${current.client}'),
                  if (current.vehicle != null)
                    Text('Véhicule : ${current.vehicle}'),
                  if (current.service != null)
                    Text('Prestation : ${current.service}'),
                  if (current.address != null)
                    Text('Adresse : ${current.address}'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progression · ${current.statusLabel}',
                  style: textTheme.labelSmall,
                ),
                Text(
                  '${(current.progress * 100).round()} %',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: current.progress,
              minHeight: 8,
              backgroundColor: AppColors.aquaLight,
              color: AppColors.aquaAccent,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.missionDetail,
                arguments: current.reference,
              ),
              icon: const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.aquaAccent,
              ),
              iconAlignment: IconAlignment.end,
              label: const Text('Voir la mission'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyMissionCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: AppColors.aquaInk,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aucune mission en cours',
                          style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Consultez les offres disponibles dans votre secteur.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.marketplace),
              icon: const Icon(
                Icons.explore_outlined,
                color: AppColors.aquaAccent,
              ),
              label: const Text('Voir la bourse aux missions'),
            ),
          ],
        ),
      ),
    );
  }
}
