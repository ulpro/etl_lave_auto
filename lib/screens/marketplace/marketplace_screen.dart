import 'dart:async';

import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../services/realtime_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

part 'models/marketplace_offer.dart';
part 'widgets/marketplace_card.dart';

class MarketplaceScreen extends StatefulWidget {
  MarketplaceScreen({super.key, ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient.instance;

  final ApiClient apiClient;

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<_MarketplaceOffer> _offers = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _claimingId;
  StreamSubscription<Map<String, dynamic>>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_loadOffers());
    _realtimeSubscription = RealtimeService.instance.events.listen((event) {
      if (event['type'] == 'dispatch_proposal') {
        unawaited(_loadOffers());
      }
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadOffers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await widget.apiClient.getJson('/api/v1/dispatch/pool/');
      final offers = _parseOffers(response);
      if (!mounted) return;
      setState(() => _offers = offers);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (mounted) {
        setState(
            () => _errorMessage = 'Réponse de la bourse invalide : $error');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_MarketplaceOffer> _parseOffers(Object? response) {
    Object? payload = response;
    final envelope = payload;
    if (envelope is Map<String, dynamic>) {
      for (final key in ['results', 'missions', 'offers', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    if (payload is! List) {
      throw const FormatException('Le serveur n’a pas renvoyé une liste.');
    }
    return payload.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Une offre reçue a un format invalide.');
      }
      return _MarketplaceOffer.fromJson(item);
    }).toList();
  }

  Future<void> _claimOffer(_MarketplaceOffer offer) async {
    if (_claimingId != null) return;
    setState(() => _claimingId = offer.id);
    try {
      await widget.apiClient.postJson(
        '/api/v1/dispatch/pool/${Uri.encodeComponent(offer.id)}/claim/',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mission prise en charge.')),
      );
      Navigator.pushReplacementNamed(context, AppRoutes.missions);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de prendre cette mission : $error')),
      );
    } finally {
      if (mounted) setState(() => _claimingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;
    final crossAxisCount = width >= 1200 ? 3 : (width >= 760 ? 2 : 1);
    return AppShell(
      activeSection: NavSection.marketplace,
      child: RefreshIndicator(
        onRefresh: _loadOffers,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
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
                                'Bourse aux missions',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Offres disponibles pour votre compte technicien',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            color: AppColors.aquaAccent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isLoading
                                  ? 'Chargement des offres…'
                                  : '${_offers.length} mission(s) disponible(s)',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Actualiser',
                            onPressed: _isLoading ? null : _loadOffers,
                            color: AppColors.aquaAccent,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      Card(
                        child: ListTile(
                          title: const Text('Bourse indisponible'),
                          subtitle: Text(_errorMessage!),
                          trailing: IconButton(
                            tooltip: 'Réessayer',
                            onPressed: _loadOffers,
                            icon: const Icon(Icons.refresh),
                          ),
                        ),
                      )
                    else if (_offers.isEmpty)
                      const Card(
                        child: ListTile(
                          title: Text('Aucune mission disponible'),
                          subtitle: Text(
                            'Le serveur ne propose pas de mission pour le moment.',
                          ),
                        ),
                      )
                    else if (crossAxisCount > 1)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: 276,
                        ),
                        itemCount: _offers.length,
                        itemBuilder: (context, index) => _MarketplaceCard(
                          offer: _offers[index],
                          isClaiming: _claimingId == _offers[index].id,
                          onClaim: () => _claimOffer(_offers[index]),
                        ),
                      )
                    else
                      Column(
                        children: _offers
                            .map(
                              (offer) => Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _MarketplaceCard(
                                  offer: offer,
                                  isClaiming: _claimingId == offer.id,
                                  onClaim: () => _claimOffer(offer),
                                ),
                              ),
                            )
                            .toList(),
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
}
