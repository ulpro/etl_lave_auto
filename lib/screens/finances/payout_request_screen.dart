import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../services/dashboard_payload.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

class PayoutRequestScreen extends StatefulWidget {
  PayoutRequestScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<PayoutRequestScreen> createState() => _PayoutRequestScreenState();
}

class _PayoutRequestScreenState extends State<PayoutRequestScreen> {
  static const _methods = <(
    String code,
    String title,
    String subtitle,
    IconData icon,
  )>[
    (
      'INTERAC',
      'Virement Interac',
      'Réception rapide sur votre courriel ou cellulaire canadien',
      Icons.bolt_rounded,
    ),
    (
      'VIREMENT',
      'Dépôt direct bancaire',
      'Transfert vers votre compte bancaire (1 à 3 jours ouvrables)',
      Icons.account_balance_outlined,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _accountController = TextEditingController();
  final _holderController = TextEditingController();

  String _selectedMethod = 'INTERAC';
  double? _availableBalance;
  double _minPayout = 20.0;
  List<Map<String, dynamic>> _history = const [];
  bool _loading = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _accountController.dispose();
    _holderController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        widget.apiClient.getJson('/api/v1/technician/finances/'),
        widget.apiClient.getJson('/api/v1/technician/payouts/'),
        widget.apiClient.getJson('/api/v1/auth/me/'),
      ]);

      if (!mounted) return;
      final fin = results[0];
      final payoutsRaw = results[1];
      final meRaw = results[2];

      double? balance;
      double minPayout = 20.0;
      if (fin is Map) {
        final balances = fin['balances'];
        final rawAvail = (balances is Map ? balances['availableForPayout'] : null) ??
            fin['pendingPayoutAmount'] ??
            fin['available_balance'];
        if (rawAvail is num) balance = rawAvail.toDouble();
        final rawMin = fin['minPayoutAmount'];
        if (rawMin is num && rawMin > 0) minPayout = rawMin.toDouble();
      }

      if (meRaw is Map) {
        final userMap = meRaw['user'] is Map ? meRaw['user'] as Map : meRaw;
        final email = userMap['email']?.toString().trim() ?? '';
        final full =
            '${userMap['firstName'] ?? userMap['first_name'] ?? ''} ${userMap['lastName'] ?? userMap['last_name'] ?? ''}'
                .trim();
        if (_accountController.text.isEmpty && email.isNotEmpty) {
          _accountController.text = email;
        }
        if (_holderController.text.isEmpty && full.isNotEmpty) {
          _holderController.text = full;
        }
      }

      List<Map<String, dynamic>> history = const [];
      final Object? resolvedList =
          (payoutsRaw is Map && payoutsRaw['results'] is List)
              ? payoutsRaw['results']
              : payoutsRaw;
      if (resolvedList is List) {
        history = resolvedList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      setState(() {
        _availableBalance = balance ?? 0.0;
        _minPayout = minPayout;
        _history = history;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double? _parsedAmount() {
    final cleaned = _amountController.text.trim().replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  Future<void> _submitPayout() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) return;

    final amount = _parsedAmount();
    if (amount == null) return;

    setState(() => _submitting = true);
    try {
      await widget.apiClient.postJson(
        '/api/v1/technician/payouts/',
        body: {
          'amount': amount,
          'method': _selectedMethod,
          'accountNumber': _accountController.text.trim(),
          'accountName': _holderController.text.trim(),
        },
      );
      if (!mounted) return;
      _amountController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Demande de retrait de ${DashboardPayload.formatCad(amount)} transmise.',
          ),
        ),
      );
      await _loadData();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Demande refusée : ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final balance = _availableBalance;

    return AppShell(
      activeSection: NavSection.finances,
      showBottomNav: false,
      child: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(wide ? 32 : 20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MissionScreenHeading(
                      title: 'Demande de retrait',
                      subtitle: 'Versement de vos gains nets en CAD',
                      fallbackRoute: AppRoutes.finances,
                    ),
                    const SizedBox(height: 20),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 32,
                              ),
                              const SizedBox(height: 10),
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                onPressed: _loadData,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      _buildBalanceBanner(context, balance ?? 0.0),
                      const SizedBox(height: 18),
                      _buildFormCard(context, balance ?? 0.0),
                      if (_history.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildHistoryCard(context),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceBanner(BuildContext context, double balance) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Solde disponible pour retrait',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.onPrimaryNavy.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${DashboardPayload.formatCad(balance)} CAD',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.onPrimaryNavy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Minimum par demande : ${DashboardPayload.formatCad(_minPayout)}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.aquaAccent,
                  ),
                ),
              ],
            ),
          ),
          if (balance > 0)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onPrimaryNavy,
                side: BorderSide(
                  color: AppColors.aquaAccent.withValues(alpha: 0.6),
                ),
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: () {
                _amountController.text =
                    balance.toStringAsFixed(2).replaceAll('.', ',');
              },
              child: const Text('Tout retirer'),
            ),
        ],
      ),
    );
  }

  Widget _buildFormCard(BuildContext context, double balance) {
    final textTheme = Theme.of(context).textTheme;
    final isInterac = _selectedMethod == 'INTERAC';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Montant à retirer (CAD)', style: textTheme.labelMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                enabled: !_submitting,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: const InputDecoration(
                  hintText: 'Ex. : 100,00',
                  prefixIcon: Icon(Icons.attach_money_rounded),
                  suffixText: 'CAD',
                ),
                validator: (raw) {
                  final val = _parsedAmount();
                  if (val == null || val <= 0) {
                    return 'Saisissez un montant valide.';
                  }
                  if (val < _minPayout) {
                    return 'Le montant minimum est de ${DashboardPayload.formatCad(_minPayout)}.';
                  }
                  if (val > balance) {
                    return 'Montant supérieur à votre solde disponible (${DashboardPayload.formatCad(balance)}).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              Text('Mode de versement', style: textTheme.labelMedium),
              const SizedBox(height: 8),
              for (final method in _methods) ...[
                _MethodOptionTile(
                  title: method.$2,
                  subtitle: method.$3,
                  icon: method.$4,
                  selected: _selectedMethod == method.$1,
                  onTap: _submitting
                      ? null
                      : () => setState(() => _selectedMethod = method.$1),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              Text(
                isInterac
                    ? 'Courriel ou numéro Interac'
                    : 'Numéro de compte / IBAN canadien',
                style: textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accountController,
                enabled: !_submitting,
                keyboardType: isInterac
                    ? TextInputType.emailAddress
                    : TextInputType.text,
                decoration: InputDecoration(
                  hintText: isInterac
                      ? 'votre.courriel@exemple.ca'
                      : 'Institution - Transit - Compte',
                  prefixIcon: Icon(
                    isInterac
                        ? Icons.alternate_email_rounded
                        : Icons.numbers_rounded,
                  ),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Coordonnée de réception requise.'
                    : null,
              ),
              const SizedBox(height: 14),
              Text('Nom du titulaire', style: textTheme.labelMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _holderController,
                enabled: !_submitting,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Prénom et nom du bénéficiaire',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nom du titulaire requis.'
                    : null,
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed:
                    (_submitting || balance <= 0) ? null : _submitPayout,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.aquaAccent,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: AppColors.aquaAccent,
                      ),
                label: Text(
                  _submitting
                      ? 'Transmission...'
                      : 'Confirmer ma demande de retrait',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dernières demandes', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            const Divider(height: 1),
            for (var i = 0; i < _history.length && i < 6; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _history[i]['reference']?.toString() ?? 'Retrait',
                            style: textTheme.labelMedium,
                          ),
                          Text(
                            _history[i]['method']?.toString() ?? 'INTERAC',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DashboardPayload.formatCad(
                            (_history[i]['amount'] is num)
                                ? (_history[i]['amount'] as num)
                                : (double.tryParse(
                                      _history[i]['amount']?.toString() ?? '0',
                                    ) ??
                                    0),
                          ),
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _statusFr(_history[i]['status']?.toString()),
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.aquaInk,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (i < _history.length - 1 && i < 5) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  static String _statusFr(String? raw) {
    return switch ((raw ?? '').toUpperCase()) {
      'PAID' || 'COMPLETED' || 'VERSE' => 'Versé',
      'REJECTED' || 'FAILED' => 'Refusé',
      _ => 'En traitement',
    };
  }
}

class _MethodOptionTile extends StatelessWidget {
  const _MethodOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.aquaLight.withValues(alpha: 0.45)
              : AppColors.surfaceBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.aquaAccent : AppColors.outlineSubtle,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryNavy : AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                icon,
                size: 19,
                color: selected ? AppColors.aquaAccent : AppColors.aquaInk,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.aquaInk : AppColors.outline,
            ),
          ],
        ),
      ),
    );
  }
}
