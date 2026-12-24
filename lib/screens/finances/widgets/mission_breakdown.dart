part of '../finances_screen.dart';

class _MissionBreakdown extends StatelessWidget {
  const _MissionBreakdown({required this.finances});

  final Object? finances;

  @override
  Widget build(BuildContext context) {
    final invoice = _readMoney([
          'invoiceAmount',
          'invoiceTotal',
          'clientInvoice',
        ]) ??
        '110,00 \$';
    final commission = _readMoney([
          'commissionAmount',
          'commission',
        ]) ??
        '- 16,50 \$';
    final tip = _readMoney([
          'tipAmount',
          'tip',
          'todayTips',
        ]) ??
        '+ 12,00 \$';
    final net = _readMoney([
          'netEarnings',
          'technicianEarnings',
          'net',
        ]) ??
        '105,50 \$';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Détail par mission',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'RL-2026-0841',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineSubtle),
              ),
              child: Column(
                children: [
                  _FinanceLine(label: 'Facture client', value: invoice),
                  _FinanceLine(
                    label: 'Commission ELT LAVE-AUTO (15 %)',
                    value: commission,
                    valueColor: AppColors.textSecondary,
                  ),
                  _FinanceLine(
                    label: 'Pourboire client (0 % commission)',
                    value: tip,
                    valueColor: AppColors.aquaInk,
                  ),
                  const Divider(height: 20),
                  _FinanceLine(
                    label: 'Revenu net technicien',
                    value: net,
                    valueStyle: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Les pourboires sont reversés à 100 % au technicien '
              'et ne sont soumis à aucune commission ELT LAVE-AUTO.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  String? _readMoney(List<String> keys) {
    Object? value = _find(finances, keys);
    if (value is num) {
      if (keys.first.contains('commission')) {
        return '- ${value.abs().toStringAsFixed(2)} \$';
      }
      if (keys.first.contains('tip')) return '+ ${value.toStringAsFixed(2)} \$';
      return '${value.toStringAsFixed(2)} \$';
    }
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  Object? _find(Object? source, List<String> keys, [int depth = 0]) {
    if (depth > 5) return null;
    if (source is Map<String, dynamic>) {
      for (final key in keys) {
        if (source[key] is num || source[key] is String) return source[key];
      }
      for (final value in source.values) {
        final nested = _find(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    } else if (source is List) {
      for (final value in source) {
        final nested = _find(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    }
    return null;
  }
}

class _FinanceLine extends StatelessWidget {
  const _FinanceLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueStyle,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: valueStyle ??
                Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: valueColor,
                    ),
          ),
        ],
      ),
    );
  }
}
