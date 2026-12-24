part of '../missions_screen.dart';

class _MissionItem {
  const _MissionItem({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.client,
    required this.vehicleService,
    required this.price,
    required this.schedule,
    required this.address,
  });

  factory _MissionItem.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
      if (value is Map<String, dynamic>) {
        final brand = text(value['brand'] ?? value['make']);
        final model = text(value['model']);
        if (brand != null && model != null) return '$brand $model';
        for (final key in [
          'fullName',
          'fullname',
          'name',
          'label',
          'title',
          'street',
          'line1',
          'addressLine',
          'formattedAddress',
        ]) {
          final nested = text(value[key]);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    Object? field(Iterable<String> keys) {
      for (final key in keys) {
        if (json.containsKey(key) && json[key] != null) return json[key];
      }
      return null;
    }

    final id = text(field(['reference', 'ref', 'bookingReference', 'id']));
    final rawStatus = text(field(['status', 'state', 'missionStatus']));
    if (id == null || rawStatus == null) {
      throw const FormatException(
        'Une mission ne contient pas de référence ou de statut.',
      );
    }
    final normalizedStatus =
        rawStatus.toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
    final status = switch (normalizedStatus) {
      'assigned' || 'assignée' || 'assigned-to-technician' => 'assigned',
      'en-route' || 'enroute' || 'travelling' => 'en-route',
      'in-progress' ||
      'started' ||
      'in-progress-work' ||
      'sur-place' =>
        'in-progress',
      'completed' || 'complete' || 'done' || 'terminée' => 'completed',
      _ => normalizedStatus,
    };
    final statusLabel = switch (status) {
      'assigned' => 'Assignée',
      'en-route' => 'En route',
      'in-progress' => 'En cours',
      'completed' => 'Terminée',
      _ => rawStatus,
    };
    final vehicle = text(field(['vehicleName', 'vehicle_name', 'vehicle']));
    final service =
        text(field(['serviceName', 'service_name', 'service', 'title']));
    final vehicleService = [
      if (vehicle != null) vehicle,
      if (service != null && service != vehicle) service,
    ].join(' · ');
    final amount = field(['technicianAmount', 'payout', 'price', 'amount']);
    final price =
        amount is num ? '${amount.toStringAsFixed(2)} \$' : text(amount) ?? '—';
    final rawSchedule = text(field([
      'scheduledAt',
      'scheduled_at',
      'scheduledDate',
      'scheduled_date',
      'date',
    ]));
    final date = rawSchedule == null ? null : DateTime.tryParse(rawSchedule);
    final schedule = date == null
        ? rawSchedule ?? 'Horaire non précisé'
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} · ${date.hour.toString().padLeft(2, '0')} h ${date.minute.toString().padLeft(2, '0')}';
    final rawAddress = field(['address', 'serviceAddress', 'location']);

    return _MissionItem(
      id: id,
      status: status,
      statusLabel: statusLabel,
      client:
          text(field(['clientName', 'customerName', 'client', 'customer'])) ??
              'Client',
      vehicleService:
          vehicleService.isEmpty ? 'Prestation non précisée' : vehicleService,
      price: price,
      schedule: schedule,
      address: text(rawAddress) ?? 'Adresse non précisée',
    );
  }

  final String id;
  final String status;
  final String statusLabel;
  final String client;
  final String vehicleService;
  final String price;
  final String schedule;
  final String address;
}
