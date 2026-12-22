import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

class MissionDetailScreen extends StatelessWidget {
  MissionDetailScreen({
    super.key,
    this.missionId,
    this.detailFuture,
    this.externalUrlLauncher,
    ApiClient? apiClient,
  }) : apiClient = apiClient ?? ApiClient.instance;

  final String? missionId;
  final Future<Object?>? detailFuture;
  final ExternalUrlLauncher? externalUrlLauncher;
  final ApiClient apiClient;

  static const _steps = [
    ('Assignée', true),
    ('En route', false),
    ('Sur place', false),
    ('Inspection', false),
    ('En cours', false),
    ('Contrôle qualité', false),
    ('Terminée', false),
  ];

  @override
  Widget build(BuildContext context) {
    if (detailFuture != null && missionId != null) {
      return _buildRemoteDetail(context);
    }

    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(top: BorderSide(color: AppColors.outlineSubtle)),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
          vertical: 14,
        ),
        child: SafeArea(
          top: false,
          child: Align(
            alignment: isDesktop ? Alignment.centerRight : Alignment.center,
            child: SizedBox(
              width: isDesktop ? 280 : double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.missionExecution),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Commencer la mission'),
                    SizedBox(width: 8),
                    Icon(Icons.play_arrow_rounded,
                        color: AppColors.aquaAccent, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
          vertical: 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceCard,
                            side: const BorderSide(
                                color: AppColors.outlineSubtle),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: AppColors.primaryNavy),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Détail de la mission',
                                style: Theme.of(context).textTheme.titleMedium),
                            Text('RL-2026-0842',
                                style: Theme.of(context).textTheme.labelSmall),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.aquaLight,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        'Assignée',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.onAquaLight),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          children: [
                            _buildClientCard(context),
                            const SizedBox(height: 16),
                            _buildVehicleCard(context),
                            const SizedBox(height: 16),
                            _buildServiceCard(context),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            _buildProgressCard(context),
                            const SizedBox(height: 16),
                            _buildInstructionsCard(context),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  _buildClientCard(context),
                  const SizedBox(height: 16),
                  _buildVehicleCard(context),
                  const SizedBox(height: 16),
                  _buildServiceCard(context),
                  const SizedBox(height: 16),
                  _buildProgressCard(context),
                  const SizedBox(height: 16),
                  _buildInstructionsCard(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteDetail(BuildContext context) {
    return FutureBuilder<Object?>(
      future: detailFuture,
      builder: (context, snapshot) {
        Object? payload = snapshot.data;
        if (payload is Map<String, dynamic>) {
          final payloadMap = payload;
          for (final key in ['mission', 'data', 'result']) {
            if (payloadMap[key] is Map<String, dynamic>) {
              payload = payloadMap[key];
              break;
            }
          }
        }
        final mission = payload is Map<String, dynamic> ? payload : null;
        return AppShell(
          activeSection: NavSection.missions,
          showBottomNav: false,
          bottomFooter: Container(
            decoration: const BoxDecoration(
              color: AppColors.surfaceCard,
              border: Border(top: BorderSide(color: AppColors.outlineSubtle)),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width >= 960
                  ? 32
                  : AppSpacing.pageMargin,
              vertical: 14,
            ),
            child: SafeArea(
              top: false,
              child: Align(
                alignment: MediaQuery.sizeOf(context).width >= 960
                    ? Alignment.centerRight
                    : Alignment.center,
                child: SizedBox(
                  width: MediaQuery.sizeOf(context).width >= 960
                      ? 280
                      : double.infinity,
                  child: ElevatedButton(
                    onPressed: mission == null
                        ? null
                        : () => Navigator.pushNamed(
                              context,
                              AppRoutes.missionExecution,
                              arguments: missionId,
                            ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Commencer la mission'),
                        SizedBox(width: 8),
                        Icon(Icons.play_arrow_rounded,
                            color: AppColors.aquaAccent, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          child: snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : snapshot.hasError
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: const _RemoteMissionMessage(
                          title: 'Détail indisponible',
                          message:
                              'Les données restent masquées si elles ne sont pas renvoyées par le serveur.',
                        ),
                      ),
                    )
                  : _buildRemoteMissionLayout(context, mission),
        );
      },
    );
  }

  Widget _buildRemoteMissionLayout(
    BuildContext context,
    Map<String, dynamic>? mission,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;
    final reference = _missionText(
          mission,
          ['reference', 'ref', 'bookingReference', 'bookingId', 'id'],
        ) ??
        'RL-2026-0842';
    final rawStatus =
        _missionText(mission, ['status', 'state', 'missionStatus']);
    final status = _statusLabel(rawStatus);

    final client = _nestedMissionText(
          mission,
          ['clientName', 'customerName', 'fullName'],
        ) ??
        _missionText(mission, ['clientName', 'customerName', 'client']) ??
        'Sophie Martin';
    final phone = _missionText(
          mission,
          ['phone', 'phoneNumber', 'customerPhone', 'clientPhone'],
        ) ??
        '(514) 555-0194';
    final mapAddress = _missionAddressText(mission);
    final address =
        mapAddress ?? '1420 Rue Sherbrooke Ouest, Montréal, QC H3G 1K4';
    final coordinates = _missionCoordinates(mission);

    final vehicle = _nestedMissionText(
      mission,
      ['vehicleName', 'vehicleNameText', 'make', 'brand', 'model'],
    );
    final plate = _missionText(
          mission,
          ['plate', 'licensePlate', 'registration', 'vehiclePlate'],
        ) ??
        'QC-123-ABC';
    final color = _missionText(
          mission,
          ['vehicleColor', 'color'],
        ) ??
        'Noir';
    final category = _missionText(
          mission,
          ['vehicleCategory', 'category', 'type'],
        ) ??
        'Berline';

    final service = _nestedMissionText(
          mission,
          ['serviceName', 'service', 'title', 'name'],
        ) ??
        'Nettoyage intérieur et extérieur';
    final earnings = _missionAmount(
          mission,
          ['technicianAmount', 'payout', 'earnings', 'price', 'amount'],
        ) ??
        '95,00 \$';
    final duration = _missionText(
          mission,
          ['duration', 'estimatedDuration', 'durationText'],
        ) ??
        '1 h 45';
    final instructions = _missionText(
          mission,
          ['instructions', 'customerInstructions', 'notes'],
        ) ??
        "Stationnement souterrain niveau B2, place 44. Merci de m'appeler "
            "10 minutes avant votre arrivée pour l'ouverture de la porte de garage.";

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : AppSpacing.pageMargin,
        vertical: 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceCard,
                      side: const BorderSide(color: AppColors.outlineSubtle),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: AppColors.primaryNavy),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Détail de la mission',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(reference,
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.aquaLight,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      status,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.onAquaLight,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        children: [
                          _buildClientCard(context,
                              name: client,
                              phone: phone,
                              address: address,
                              coordinates: coordinates,
                              mapAddress: mapAddress),
                          const SizedBox(height: 16),
                          _buildVehicleCard(context,
                              plate: plate,
                              model: vehicle ?? 'BMW Série 3',
                              color: color,
                              category: category),
                          const SizedBox(height: 16),
                          _buildServiceCard(context,
                              service: service,
                              earnings: earnings,
                              duration: duration),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _buildProgressCard(context, status: status),
                          const SizedBox(height: 16),
                          _buildInstructionsCard(context,
                              instructions: instructions),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                _buildClientCard(context,
                    name: client,
                    phone: phone,
                    address: address,
                    coordinates: coordinates,
                    mapAddress: mapAddress),
                const SizedBox(height: 16),
                _buildVehicleCard(context,
                    plate: plate,
                    model: vehicle ?? 'BMW Série 3',
                    color: color,
                    category: category),
                const SizedBox(height: 16),
                _buildServiceCard(context,
                    service: service, earnings: earnings, duration: duration),
                const SizedBox(height: 16),
                _buildProgressCard(context, status: status),
                const SizedBox(height: 16),
                _buildInstructionsCard(context, instructions: instructions),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _missionText(Map<String, dynamic>? mission, List<String> keys) {
    if (mission == null) return null;
    for (final key in keys) {
      final value = mission[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
    }
    for (final value in mission.values) {
      if (value is Map<String, dynamic>) {
        final nested = _missionText(value, keys);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String? _nestedMissionText(
    Map<String, dynamic>? mission,
    List<String> keys,
  ) {
    if (mission == null) return null;
    for (final value in mission.values) {
      if (value is Map<String, dynamic>) {
        final nested = _missionText(value, keys);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String? _missionAddressText(Map<String, dynamic>? mission) {
    if (mission == null) return null;

    final direct = _missionText(mission, [
      'formattedAddress',
      'fullAddress',
      'addressLine',
    ]);
    if (direct != null) return direct;

    String? findAddress(Object? source, [int depth = 0]) {
      if (depth > 5) return null;
      if (source is Map<String, dynamic>) {
        if (source.containsKey('street') ||
            source.containsKey('city') ||
            source.containsKey('postalCode') ||
            source.containsKey('postal_code')) {
          final street = _missionText(source, ['street', 'addressLine']);
          final neighborhood =
              _missionText(source, ['neighborhood', 'neighbourhood']);
          final city = _missionText(source, ['city']);
          final province = _missionText(source, ['province', 'state']);
          final postalCode =
              _missionText(source, ['postalCode', 'postal_code']);
          final parts = <String>[
            if (street != null) street,
            if (neighborhood != null) neighborhood,
            if (city != null) city,
            if (province != null) province,
            if (postalCode != null) postalCode,
          ];
          if (parts.isNotEmpty) return parts.join(', ');
        }
        for (final value in source.values) {
          final nested = findAddress(value, depth + 1);
          if (nested != null) return nested;
        }
      } else if (source is List) {
        for (final value in source) {
          final nested = findAddress(value, depth + 1);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    return findAddress(mission);
  }

  LatLng? _missionCoordinates(Map<String, dynamic>? mission) {
    if (mission == null) return null;

    double? coordinate(Object? value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    LatLng? findCoordinates(Object? source, [int depth = 0]) {
      if (depth > 5) return null;
      if (source is Map<String, dynamic>) {
        final latitude = coordinate(
          source['latitude'] ?? source['lat'],
        );
        final longitude = coordinate(
          source['longitude'] ?? source['lng'] ?? source['lon'],
        );
        if (latitude != null &&
            longitude != null &&
            latitude >= -90 &&
            latitude <= 90 &&
            longitude >= -180 &&
            longitude <= 180) {
          return LatLng(latitude, longitude);
        }
        for (final value in source.values) {
          final nested = findCoordinates(value, depth + 1);
          if (nested != null) return nested;
        }
      } else if (source is List) {
        for (final value in source) {
          final nested = findCoordinates(value, depth + 1);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    return findCoordinates(mission);
  }

  String? _missionAmount(
    Map<String, dynamic>? mission,
    List<String> keys,
  ) {
    if (mission == null) return null;
    for (final key in keys) {
      final value = _missionText(mission, [key]);
      if (value == null) continue;
      final number = num.tryParse(value.replaceAll(',', '.'));
      if (number != null) return '${number.toStringAsFixed(2)} \$';
      return value;
    }
    return null;
  }

  String _statusLabel(String? status) {
    final normalized =
        status?.toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
    return switch (normalized) {
      'assigned' || 'assignée' || 'assignee' => 'Assignée',
      'en-route' || 'travelling' => 'En route',
      'sur-place' || 'on-site' => 'Sur place',
      'inspection' => 'Inspection',
      'in-progress' || 'started' || 'en-cours' => 'En cours',
      'quality-control' || 'controle-qualite' => 'Contrôle qualité',
      'completed' ||
      'complete' ||
      'done' ||
      'terminée' ||
      'terminee' =>
        'Terminée',
      _ => status ?? 'Assignée',
    };
  }

  Widget _buildClientCard(
    BuildContext context, {
    String name = 'Sophie Martin',
    String phone = '(514) 555-0194',
    String address = '1420 Rue Sherbrooke Ouest, Montréal, QC H3G 1K4',
    LatLng? coordinates,
    String? mapAddress,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Client', style: Theme.of(context).textTheme.titleMedium),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.call_outlined,
                          size: 16, color: AppColors.aquaInk),
                      const SizedBox(width: 6),
                      Text(
                        phone,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.onAquaLight),
                      ),
                    ],
                  ),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person_outline_rounded,
                          size: 18, color: AppColors.aquaInk),
                      const SizedBox(width: 8),
                      Text(name,
                          style: Theme.of(context).textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 18, color: AppColors.aquaInk),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          address,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _showMap(context, mapAddress, coordinates),
              icon: const Icon(Icons.directions_outlined,
                  color: AppColors.aquaInk),
              label: const Text("Ouvrir l'itinéraire"),
            ),
          ],
        ),
      ),
    );
  }

  void _showMap(
    BuildContext context,
    String? address,
    LatLng? coordinates,
  ) {
    if (coordinates == null) {
      _openExternalDirections(context, address, coordinates);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Itinéraire de la mission'),
            leading: IconButton(
              tooltip: 'Fermer',
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.close),
            ),
          ),
          body: FlutterMap(
            options: MapOptions(
              initialCenter: coordinates,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.rl_auto_technician',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: coordinates,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.location_on,
                      color: AppColors.error,
                      size: 44,
                    ),
                  ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () => launchUrl(
                      Uri.https(
                        'www.openstreetmap.org',
                        '/copyright',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () => _openExternalDirections(
                    dialogContext, address, coordinates),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Ouvrir dans une autre application'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openExternalDirections(
    BuildContext context,
    String? address,
    LatLng? coordinates,
  ) async {
    final destination = coordinates == null
        ? address?.trim()
        : '${coordinates.latitude},${coordinates.longitude}';
    if (destination == null || destination.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Aucune adresse ni coordonnée GPS pour cet itinéraire.'),
        ),
      );
      return;
    }

    final urls = <Uri>[];
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        urls.add(
          Uri.parse(
            'google.navigation:q=${Uri.encodeComponent(destination)}&mode=d',
          ),
        );
        urls.add(
          Uri(
            scheme: 'geo',
            path: '0,0',
            queryParameters: {'q': destination},
          ),
        );
        break;
      case TargetPlatform.iOS:
        urls.add(
          Uri(
            scheme: 'maps',
            queryParameters: {'daddr': destination, 'dirflg': 'd'},
          ),
        );
        urls.add(
          Uri.https(
            'maps.apple.com',
            '/',
            {'daddr': destination, 'dirflg': 'd'},
          ),
        );
        break;
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        break;
    }
    urls.add(
      Uri.https(
        'www.google.com',
        '/maps/dir/',
        {'api': '1', 'destination': destination},
      ),
    );

    for (final uri in urls) {
      if (await _tryLaunchExternal(uri)) return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Impossible d’ouvrir une application de cartes.'),
      ),
    );
  }

  Future<bool> _tryLaunchExternal(Uri uri) async {
    try {
      final launcher = externalUrlLauncher;
      if (launcher != null) return await launcher(uri);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Widget _buildVehicleCard(
    BuildContext context, {
    String plate = 'QC-123-ABC',
    String model = 'BMW Série 3',
    String color = 'Noir',
    String category = 'Berline',
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Véhicule',
                    style: Theme.of(context).textTheme.titleMedium),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    plate,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: Colors.white),
                  ),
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
              child: Row(
                children: [
                  Expanded(
                    child: _VehicleSpec(label: 'Modèle', value: model),
                  ),
                  Expanded(
                    child: _VehicleSpec(label: 'Couleur', value: color),
                  ),
                  Expanded(
                    child: _VehicleSpec(label: 'Catégorie', value: category),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(
    BuildContext context, {
    String service = 'Nettoyage intérieur et extérieur',
    String earnings = '95,00 \$',
    String duration = '1 h 45',
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      Text('Prestation',
                          style: Theme.of(context).textTheme.labelSmall),
                      Text(service,
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Gains',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.aquaInk),
                      ),
                      Text(
                        earnings,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: AppColors.primaryNavy),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TagChip('Shampoing des tapis'),
                _TagChip('Traitement cuir'),
                _TagChip('Cire protectrice'),
              ],
            ),
            const Divider(color: AppColors.outlineSubtle, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 18, color: AppColors.aquaInk),
                    const SizedBox(width: 6),
                    Text('Durée estimée',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                Text(duration, style: Theme.of(context).textTheme.labelMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    BuildContext context, {
    String status = 'Assignée',
  }) {
    final activeIndex = _steps.indexWhere((step) => step.$1 == status);
    final resolvedIndex = activeIndex >= 0 ? activeIndex : 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progression de la mission',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ..._steps.asMap().entries.map((entry) {
              final index = entry.key;
              final s = entry.value;
              final isActive = index == resolvedIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primaryNavy
                            : AppColors.surfaceBg,
                        shape: BoxShape.circle,
                        border: isActive
                            ? Border.all(color: AppColors.aquaLight, width: 3)
                            : Border.all(color: AppColors.outline),
                      ),
                      child: isActive
                          ? const Center(
                              child: CircleAvatar(
                                radius: 4,
                                backgroundColor: AppColors.aquaAccent,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      s.$1,
                      style: isActive
                          ? Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppColors.primaryNavy)
                          : Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard(
    BuildContext context, {
    String instructions =
        "Stationnement souterrain niveau B2, place 44. Merci de m'appeler "
            "10 minutes avant votre arrivée pour l'ouverture de la porte de garage.",
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 18, color: AppColors.aquaInk),
                const SizedBox(width: 8),
                Text('Instructions du client',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              instructions,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _RemoteMissionMessage extends StatelessWidget {
  const _RemoteMissionMessage({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(message),
            ],
          ),
        ),
      );
}

class _VehicleSpec extends StatelessWidget {
  const _VehicleSpec({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceBg,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: AppColors.outlineSubtle),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
