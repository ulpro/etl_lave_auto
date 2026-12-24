import 'dart:async';

import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

part 'widgets/balance_card.dart';
part 'widgets/financial_stats.dart';
part 'widgets/tips_placeholder.dart';
part 'widgets/earnings_chart.dart';
part 'widgets/mission_breakdown.dart';
part 'widgets/transactions.dart';

class FinancesScreen extends StatelessWidget {
  FinancesScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) => _FinancesContent(apiClient: apiClient);
}

class _FinancesContent extends StatefulWidget {
  const _FinancesContent({required this.apiClient});

  final ApiClient apiClient;

  @override
  State<_FinancesContent> createState() => _FinancesContentState();
}

class _FinancesContentState extends State<_FinancesContent> {
  Object? _finances;
  Object? _invoices;
  Object? _payouts;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    final results = await Future.wait([
      _loadEndpoint('/api/v1/technician/finances/'),
      _loadEndpoint('/api/v1/technician/invoices/'),
      _loadEndpoint('/api/v1/technician/payouts/'),
    ]);
    if (!mounted) return;
    setState(() {
      _finances = results[0];
      _invoices = results[1];
      _payouts = results[2];
      _isLoading = false;
    });
  }

  Future<Object?> _loadEndpoint(String path) async {
    try {
      return await widget.apiClient.getJson(path);
    } on ApiException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final balanceValue = _money(_findValue(_finances, [
      'availableBalance',
      'balance',
      'available_balance',
    ]));
    final balance =
        balanceValue == null ? '485,00 \$ CAD' : '$balanceValue CAD';
    final today = _money(_findValue(_finances, [
          'todayEarnings',
          'earningsToday',
          'today_earnings',
        ])) ??
        '189,00 \$';
    final week = _money(_findValue(_finances, [
          'weekEarnings',
          'weeklyEarnings',
          'earningsWeek',
          'week_earnings',
        ])) ??
        '620,00 \$';
    final paid = _money(_findValue(_finances, [
          'totalPaid',
          'paidTotal',
          'total_paid',
        ])) ??
        '2 450,00 \$';
    final pending = _money(_findValue(_finances, [
          'pendingPayments',
          'pendingPayouts',
          'pending',
        ])) ??
        '125,00 \$';
    final tips = _money(_findValue(_finances, [
          'tips',
          'tipsTotal',
          'totalTips',
          'tips_total',
        ])) ??
        '86,00 \$';

    return AppShell(
      activeSection: NavSection.finances,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(isDesktop ? 32 : AppSpacing.pageMargin),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (Navigator.canPop(context)) ...[
                          const AppBackButton(),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mes finances',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              Text(
                                'Suivez vos revenus et paiements',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _BalanceCard(
                              balance: balance,
                              onPayout: () => Navigator.pushNamed(
                                context,
                                AppRoutes.payoutRequest,
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 7,
                            child: _FinancialStats(
                              today: today,
                              week: week,
                              paid: paid,
                              pending: pending,
                              tips: tips,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _BalanceCard(
                        balance: balance,
                        onPayout: () => Navigator.pushNamed(
                          context,
                          AppRoutes.payoutRequest,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FinancialStats(
                        today: today,
                        week: week,
                        paid: paid,
                        pending: pending,
                        tips: tips,
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(child: _EarningsChart()),
                          const SizedBox(width: 24),
                          Expanded(
                            child: _MissionBreakdown(finances: _finances),
                          ),
                        ],
                      )
                    else ...[
                      const _EarningsChart(),
                      const SizedBox(height: 16),
                      _MissionBreakdown(finances: _finances),
                    ],
                    const SizedBox(height: 16),
                    _Transactions(
                      invoices: _invoices,
                      payouts: _payouts,
                    ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Object? _findValue(Object? source, List<String> keys, [int depth = 0]) {
    if (depth > 5) return null;
    if (source is Map<String, dynamic>) {
      for (final key in keys) {
        if (source[key] is num || source[key] is String) return source[key];
      }
      for (final value in source.values) {
        final nested = _findValue(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    } else if (source is List) {
      for (final value in source) {
        final nested = _findValue(value, keys, depth + 1);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String? _money(Object? value) {
    if (value is num) return '${value.toStringAsFixed(2)} \$';
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}
