import 'package:flutter/material.dart';

import '../../../services/dashboard_payload.dart';
import '../../../theme/app_theme.dart';

class WeeklySummaryCard extends StatelessWidget {
  const WeeklySummaryCard({super.key, required this.summary});

  final DashboardWeeklySummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Résumé de la semaine',
                          style: textTheme.titleMedium),
                      Text(
                        'Gains nets de la semaine en cours',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  summary.totalFormatted,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: summary.isUnavailable
                        ? AppColors.textSecondary
                        : AppColors.primaryNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 132,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final bar in summary.bars)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Tooltip(
                          message: bar.tooltip,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  bar.shortAmountLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: bar.amount > 0
                                        ? AppColors.primaryNavy
                                        : AppColors.textSecondary,
                                    fontWeight: bar.amount > 0
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: bar.heightFactor,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: bar.isToday
                                            ? AppColors.primaryNavy
                                            : (bar.amount > 0
                                                ? AppColors.aquaAccent
                                                : AppColors.aquaLight),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                bar.label,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: bar.isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: bar.isToday
                                      ? AppColors.primaryNavy
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
