part of '../marketplace_screen.dart';

class _MarketplaceOffer {
  const _MarketplaceOffer({
    required this.id,
    required this.service,
    required this.vehicle,
    required this.amount,
    required this.location,
    required this.distance,
    required this.duration,
  });

  factory _MarketplaceOffer.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
      if (value is Map<String, dynamic>) {
        final brand = text(value['brand'] ?? value['make']);
        final model = text(value['model']);
        if (brand != null && model != null) return '$brand $model';
        for (final key in [
          'name',
          'title',
          'label',
          'fullName',
          'street',
          'line1',
          'formattedAddress',
        ]) {
          final result = text(value[key]);
          if (result != null) return result;
        }
      }
      return null;
    }

    Object? first(Iterable<String> keys) {
      for (final key in keys) {
        if (json.containsKey(key) && json[key] != null) return json[key];
      }
      return null;
    }

    final id =
        text(first(['bookingId', 'booking_id', 'reference', 'ref', 'id']));
    if (id == null) {
      throw const FormatException('Une offre ne contient pas d’identifiant.');
    }
    final amount = first(['technicianAmount', 'payout', 'price', 'amount']);
    return _MarketplaceOffer(
      id: id,
      service:
          text(first(['serviceName', 'service_name', 'service', 'title'])) ??
              'Prestation non précisée',
      vehicle: text(first(['vehicleName', 'vehicle_name', 'vehicle'])) ??
          'Véhicule non précisé',
      amount: amount is num
          ? '${amount.toStringAsFixed(2)} \$'
          : text(amount) ?? '—',
      location: text(first(['address', 'serviceAddress', 'location'])) ??
          'Adresse non précisée',
      distance: text(first(['distance', 'distanceKm', 'distance_km'])) ?? '',
      duration: text(
              first(['duration', 'estimatedDuration', 'estimated_duration'])) ??
          '',
    );
  }

  final String id;
  final String service;
  final String vehicle;
  final String amount;
  final String location;
  final String distance;
  final String duration;
}
