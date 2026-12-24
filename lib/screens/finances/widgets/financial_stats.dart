part of '../finances_screen.dart';

class _FinancialStats extends StatelessWidget {
  const _FinancialStats({
    required this.today,
    required this.week,
    required this.paid,
    required this.pending,
    required this.tips,
  });

  final String today;
  final String week;
  final String paid;
  final String pending;
  final String tips;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child:
                    _FinanceStatCard(label: 'Gains aujourd\'hui', value: today),
              ),
              const SizedBox(width: 12),
              Expanded(
                child:
                    _FinanceStatCard(label: 'Gains cette semaine', value: week),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _FinanceStatCard(label: 'Total versé', value: paid),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FinanceStatCard(
                  label: 'Paiements en attente',
                  value: pending,
                  valueColor: AppColors.aquaInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _TipsPlaceholder(value: tips),
      ],
    );
  }
}

class _FinanceStatCard extends StatelessWidget {
  const _FinanceStatCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: valueColor,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
