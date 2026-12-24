import 'package:flutter/material.dart';

import '../../services/dashboard_payload.dart';
import '../../theme/app_theme.dart';

class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({super.key, required this.activities});

  final List<DashboardActivityItem> activities;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Activité récente', style: textTheme.titleMedium),
            const Divider(height: 24),
            if (activities.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Aucune activité récente enregistrée pour le moment.',
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (var i = 0; i < activities.length; i++) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: activities[i].isTip
                        ? AppColors.successLight
                        : AppColors.aquaLight,
                    child: Icon(
                      activities[i].icon,
                      size: 18,
                      color: activities[i].isTip
                          ? AppColors.success
                          : AppColors.aquaInk,
                    ),
                  ),
                  title: Text(
                    activities[i].title,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    activities[i].subtitle,
                    style: textTheme.bodySmall,
                  ),
                ),
                if (i < activities.length - 1) const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }
}
