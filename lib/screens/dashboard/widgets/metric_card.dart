import 'package:flutter/material.dart';

import '../../../services/dashboard_payload.dart';
import '../../../theme/app_theme.dart';

class DashboardMetricCard extends StatelessWidget {
  const DashboardMetricCard({super.key, required this.metric});

  final DashboardMetricData metric;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.outlineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(metric.icon, size: 19, color: AppColors.aquaInk),
              ),
              if (metric.isUnavailable)
                Tooltip(
                  message: 'Donnée temporairement indisponible',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 12,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Hors ligne',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            metric.value,
            style: textTheme.headlineMedium?.copyWith(
              color: metric.isUnavailable
                  ? AppColors.textSecondary
                  : AppColors.textMain,
            ),
          ),
          const SizedBox(height: 2),
          Text(metric.label, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Grille responsive à hauteur minimale homogène (sans IntrinsicHeight coûteux).
class AdaptiveStatGrid extends StatelessWidget {
  const AdaptiveStatGrid({
    super.key,
    required this.columns,
    required this.metrics,
  });

  final int columns;
  final List<DashboardMetricData> metrics;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < metrics.length; i += columns) {
      final rowChildren = <Widget>[];
      for (var j = 0; j < columns; j++) {
        final idx = i + j;
        rowChildren.add(
          Expanded(
            child: idx < metrics.length
                ? DashboardMetricCard(metric: metrics[idx])
                : const SizedBox.shrink(),
          ),
        );
        if (j < columns - 1) rowChildren.add(const SizedBox(width: 12));
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowChildren,
        ),
      );
      if (i + columns < metrics.length) rows.add(const SizedBox(height: 12));
    }
    return Column(children: rows);
  }
}
