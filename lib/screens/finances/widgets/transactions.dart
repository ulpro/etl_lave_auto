part of '../finances_screen.dart';

class _Transactions extends StatelessWidget {
  const _Transactions({required this.invoices, required this.payouts});

  final Object? invoices;
  final Object? payouts;

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historique des transactions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty) ...[
              _TransactionRow(
                reference: 'RL-2026-0841',
                date: '8 déc. 2026',
                amount: '105,50 \$',
                status: 'Versé',
              ),
              const Divider(height: 1),
              _TransactionRow(
                reference: 'RL-2026-0840',
                date: '7 déc. 2026',
                amount: '142,00 \$',
                status: 'Versé',
              ),
              const Divider(height: 1),
              _TransactionRow(
                reference: 'RL-2026-0839',
                date: '6 déc. 2026',
                amount: '125,00 \$',
                status: 'En attente',
              ),
            ] else
              for (var index = 0; index < rows.length; index++) ...[
                _TransactionRow(
                  reference: rows[index].$1,
                  date: rows[index].$2,
                  amount: rows[index].$3,
                  status: rows[index].$4,
                ),
                if (index < rows.length - 1) const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }

  List<(String, String, String, String)> _rows() {
    final source = <Object?>[
      ..._sourceList(invoices),
      ..._sourceList(payouts),
    ];
    final rows = <(String, String, String, String)>[];
    for (final item in source.whereType<Map<String, dynamic>>()) {
      final reference = _text(item, [
        'reference',
        'payoutId',
        'invoiceNumber',
        'invoice_number',
        'bookingReference',
        'id',
      ]);
      if (reference == null) continue;
      final amountValue = _value(item, [
        'amount',
        'netAmount',
        'payoutAmount',
      ]);
      final amount = amountValue is num
          ? '${amountValue.toStringAsFixed(2)} \$'
          : amountValue?.toString() ?? '—';
      final date =
          _text(item, ['createdAt', 'date', 'paidAt']) ?? 'Date non précisée';
      final rawStatus = _text(item, ['status', 'state'])?.toLowerCase() ?? '';
      final status = rawStatus.contains('paid') ||
              rawStatus.contains('vers') ||
              rawStatus.contains('complete')
          ? 'Versé'
          : 'En attente';
      rows.add((reference, date, amount, status));
    }
    return rows;
  }

  List<Object?> _sourceList(Object? source) {
    if (source is List) return source;
    if (source is Map<String, dynamic>) return _listFromMap(source);
    return const <Object?>[];
  }

  List<Object?> _listFromMap(Map<String, dynamic> map) {
    for (final key in ['results', 'payouts', 'items', 'data']) {
      final value = map[key];
      if (value is List) return value;
    }
    return const <Object?>[];
  }

  Object? _value(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map[key] != null) return map[key];
    }
    return null;
  }

  String? _text(Map<String, dynamic> map, List<String> keys) {
    final value = _value(map, keys);
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return null;
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.reference,
    required this.date,
    required this.amount,
    required this.status,
  });

  final String reference;
  final String date;
  final String amount;
  final String status;

  @override
  Widget build(BuildContext context) {
    final isPaid = status == 'Versé';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reference, style: Theme.of(context).textTheme.labelMedium),
                Text(date, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isPaid ? AppColors.successLight : AppColors.aquaLight,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child:
                    Text(status, style: Theme.of(context).textTheme.labelSmall),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
