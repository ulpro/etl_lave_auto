import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class DashboardMetricData {
  const DashboardMetricData({
    required this.label,
    required this.value,
    required this.icon,
    this.isUnavailable = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isUnavailable;
}

class DashboardMissionSummary {
  const DashboardMissionSummary({
    required this.reference,
    required this.client,
    required this.vehicle,
    required this.address,
    required this.service,
    required this.progress,
    required this.statusLabel,
    this.isUpcoming = false,
  });

  final String reference;
  final String? client;
  final String? vehicle;
  final String? address;
  final String? service;
  final double progress;
  final String statusLabel;
  final bool isUpcoming;
}

class DashboardDayBar {
  const DashboardDayBar({
    required this.label,
    required this.amount,
    required this.shortAmountLabel,
    required this.tooltip,
    required this.heightFactor,
    required this.isToday,
  });

  final String label;
  final double amount;
  final String shortAmountLabel;
  final String tooltip;
  final double heightFactor;
  final bool isToday;
}

class DashboardWeeklySummary {
  const DashboardWeeklySummary({
    required this.totalFormatted,
    required this.bars,
    this.isUnavailable = false,
  });

  final String totalFormatted;
  final List<DashboardDayBar> bars;
  final bool isUnavailable;
}

class DashboardActivityItem {
  const DashboardActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isTip,
    this.isCompleted = false,
    this.trailingBadge,
    this.missionReference,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isTip;
  final bool isCompleted;
  final String? trailingBadge;
  final String? missionReference;
}

/// Parseur pur et testable isolément pour agréger les réponses des endpoints
/// du tableau de bord sans jamais afficher de fausses données codées en dur.
class DashboardPayload {
  DashboardPayload({
    required Object? dashboard,
    required Object? profile,
    required Object? missions,
    required Object? finances,
    this.dashboardFailed = false,
    this.financesFailed = false,
  })  : _dashboardMap = _unwrapEnvelope(dashboard),
        _profileMap = _unwrapProfile(profile),
        _financesMap = _unwrapEnvelope(finances),
        _missionsList = _extractMissionList(missions) {
    _dashboardIndex = _indexScalars(_dashboardMap);
    _financesIndex = _indexScalars(_financesMap);
  }

  final Map<String, dynamic>? _dashboardMap;
  final Map<String, dynamic>? _profileMap;
  final Map<String, dynamic>? _financesMap;
  final List<Map<String, dynamic>> _missionsList;
  final bool dashboardFailed;
  final bool financesFailed;

  late final Map<String, Object> _dashboardIndex;
  late final Map<String, Object> _financesIndex;

  bool get hasPartialError => dashboardFailed || financesFailed;

  /// Nom affiché dans l'en-tête (null tant que non chargé : jamais de prénom fictif).
  String? get profileName {
    final p = _profileMap ?? _nestedMap(_dashboardMap, 'technician');
    if (p == null) return null;
    final full = _directString(p, const ['fullName', 'fullname', 'name']);
    if (full != null) return full;
    final first = _directString(p, const ['firstName', 'first_name']);
    final last = _directString(p, const ['lastName', 'last_name']);
    final joined = [first, last].whereType<String>().join(' ').trim();
    return joined.isEmpty ? null : joined;
  }

  /// Statut de disponibilité réel lu depuis le backend.
  bool? get availabilityFromServer {
    final rawBool = _lookup(_dashboardIndex, const [
      'isAvailable',
      'is_available',
    ]);
    if (rawBool is bool) return rawBool;

    final rawStatus = _lookup(_dashboardIndex, const [
      'availabilityStatus',
      'availability_status',
    ]);
    if (rawStatus is String && rawStatus.trim().isNotEmpty) {
      final upper = rawStatus.trim().toUpperCase();
      return upper != 'UNAVAILABLE' &&
          upper != 'OFFLINE' &&
          upper != 'INACTIVE' &&
          upper != 'HORS_LIGNE';
    }
    return null;
  }

  int get unreadNotificationsCount {
    final raw = _lookup(_dashboardIndex, const [
      'unreadNotificationsCount',
      'unread_notifications_count',
    ]);
    return _toDouble(raw)?.round() ?? 0;
  }

  List<DashboardMetricData> buildMetrics() {
    // 1. Missions terminées
    final rawCompleted = _lookup(_dashboardIndex, const [
          'completedMissions',
          'missionsCompleted',
          'todayCompletedCount',
          'completedToday',
          'completedCount',
        ]) ??
        (_missionsList.isNotEmpty
            ? _missionsList
                .where((m) => isCompletedStatus(_missionStatus(m)))
                .length
            : null) ??
        _lookup(_financesIndex, const ['completedMissionsCount']);

    // 2. Gains du jour
    final todayBlock = _nestedMap(_financesMap, 'today');
    final rawTodayEarnings = _lookup(_financesIndex, const [
          'todayEarnings',
          'earningsToday',
          'dailyEarnings',
          'earningsTodayCad',
        ]) ??
        todayBlock?['net'] ??
        _lookup(_dashboardIndex, const [
          'todayEarnings',
          'earningsToday',
        ]);

    // 3. Pourboires
    final rawTips = _lookup(_financesIndex, const [
          'todayTips',
          'tipsToday',
          'dailyTips',
        ]) ??
        todayBlock?['tips'] ??
        _nestedMap(_financesMap, 'allTime')?['tips'] ??
        _lookup(_dashboardIndex, const ['todayTips', 'tipsToday']);

    // 4. Note moyenne
    final techBlock = _nestedMap(_dashboardMap, 'technician') ??
        _nestedMap(_financesMap, 'technician');
    final rawRating = techBlock?['rating'] ??
        _lookup(_dashboardIndex, const [
          'averageRating',
          'rating',
          'technicianRating',
        ]) ??
        _lookup(_financesIndex, const ['rating']);

    return [
      DashboardMetricData(
        label: 'Missions terminées',
        value: rawCompleted != null
            ? (_toDouble(rawCompleted)?.round().toString() ??
                rawCompleted.toString())
            : (dashboardFailed ? '—' : '0'),
        icon: Icons.task_alt_rounded,
        isUnavailable: rawCompleted == null && dashboardFailed,
      ),
      DashboardMetricData(
        label: 'Gains du jour',
        value: rawTodayEarnings != null
            ? formatCad(_toDouble(rawTodayEarnings) ?? 0)
            : (financesFailed ? '—' : formatCad(0)),
        icon: Icons.payments_outlined,
        isUnavailable: rawTodayEarnings == null && financesFailed,
      ),
      DashboardMetricData(
        label: 'Pourboires',
        value: rawTips != null
            ? formatCad(_toDouble(rawTips) ?? 0)
            : (financesFailed ? '—' : formatCad(0)),
        icon: Icons.volunteer_activism_outlined,
        isUnavailable: rawTips == null && financesFailed,
      ),
      DashboardMetricData(
        label: 'Note moyenne',
        value: rawRating != null ? formatRating(rawRating) : '—',
        icon: Icons.star_rounded,
        isUnavailable: rawRating == null && dashboardFailed,
      ),
    ];
  }

  /// Mission active en cours, ou à défaut prochaine mission assignée (jamais de mission fictive).
  DashboardMissionSummary? get featuredMission {
    final current = _nestedMap(_dashboardMap, 'currentMission') ??
        _nestedMap(_dashboardMap, 'activeMission') ??
        _missionsList
            .where((m) => isActiveStatus(_missionStatus(m)))
            .firstOrNull;
    if (current != null) {
      return _toMissionSummary(current, isUpcoming: false);
    }

    final next = _nestedMap(_dashboardMap, 'nextMission') ??
        _missionsList
            .where((m) => isUpcomingStatus(_missionStatus(m)))
            .firstOrNull;
    if (next != null) {
      return _toMissionSummary(next, isUpcoming: true);
    }
    return null;
  }

  DashboardWeeklySummary buildWeeklySummary({DateTime? now}) {
    final anchor = (now ?? DateTime.now()).toLocal();
    final monday = DateTime(anchor.year, anchor.month, anchor.day)
        .subtract(Duration(days: anchor.weekday - 1));
    const dayLabels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final dailyTotals = List<double>.filled(7, 0.0);

    final invoices = _extractInvoices(_financesMap);
    for (final inv in invoices) {
      final rawDate = _directString(inv, const [
        'issuedAt',
        'issued_at',
        'createdAt',
        'created_at',
        'date',
      ]);
      final parsed = _parseFlexibleDate(rawDate);
      if (parsed == null) continue;
      final dayOnly = DateTime(parsed.year, parsed.month, parsed.day);
      final diff = dayOnly.difference(monday).inDays;
      if (diff >= 0 && diff < 7) {
        final net = _toDouble(
              inv['technicianNetEarnings'] ??
                  inv['technicianNet'] ??
                  inv['technician_net_earnings'] ??
                  inv['netAmount'] ??
                  inv['amount'],
            ) ??
            0.0;
        dailyTotals[diff] += net;
      }
    }

    final weekBlock = _nestedMap(_financesMap, 'week');
    final explicitWeekTotal = _toDouble(
      weekBlock?['net'] ?? _lookup(_financesIndex, const ['weeklyEarnings']),
    );
    final computedSum = dailyTotals.fold<double>(0.0, (a, b) => a + b);
    final total = explicitWeekTotal ?? computedSum;
    final maxAmount =
        dailyTotals.reduce((a, b) => a > b ? a : b);

    final todayIndex = (anchor.weekday - 1).clamp(0, 6);
    final bars = List<DashboardDayBar>.generate(7, (i) {
      final amount = dailyTotals[i];
      final factor = maxAmount > 0
          ? (amount / maxAmount).clamp(0.08, 1.0)
          : 0.08;
      return DashboardDayBar(
        label: dayLabels[i],
        amount: amount,
        shortAmountLabel: amount > 0 ? '${amount.round()} \$' : '0 \$',
        tooltip: '${dayLabels[i]} : ${formatCad(amount)}',
        heightFactor: factor,
        isToday: i == todayIndex,
      );
    });

    final unavailable = financesFailed && _financesMap == null;
    return DashboardWeeklySummary(
      totalFormatted: unavailable ? '—' : formatCad(total),
      bars: bars,
      isUnavailable: unavailable,
    );
  }

  List<DashboardActivityItem> buildRecentActivities() {
    final items = <DashboardActivityItem>[];

    for (final mission in _missionsList) {
      final status = _missionStatus(mission);
      final completed = isCompletedStatus(status);
      final active = isActiveStatus(status);
      if (!completed && !active) continue;

      final ref = _directString(mission, const [
            'bookingReference',
            'reference',
            'ref',
            'id',
          ]) ??
          'Mission';
      final service = _extractService(mission);
      final shortLocation = _extractShortCity(mission);
      final rawDate = _directString(mission, const [
        'completedAt',
        'completed_at',
        'scheduledAt',
        'scheduled_at',
      ]);
      final shortDate = _formatShortDayMonth(_parseFlexibleDate(rawDate));

      final subtitleParts = <String>[
        if (service != null) service,
        if (shortLocation != null) shortLocation,
        if (shortDate != null) shortDate,
      ];

      final netVal = _toDouble(
        mission['netAmount'] ??
            mission['technicianNet'] ??
            mission['technicianAmount'],
      );
      final badge = completed
          ? (netVal != null && netVal > 0 ? '+${formatCad(netVal)}' : 'Terminée')
          : _humanStatus(status, isUpcoming: false);

      items.add(
        DashboardActivityItem(
          title: completed ? 'Mission $ref terminée' : 'Mission $ref en cours',
          subtitle: subtitleParts.isEmpty
              ? 'Intervention enregistrée'
              : subtitleParts.join(' · '),
          icon: completed
              ? Icons.check_circle_outline_rounded
              : Icons.timelapse_rounded,
          isTip: false,
          isCompleted: completed,
          trailingBadge: badge,
          missionReference: ref,
        ),
      );
      if (items.length >= 4) break;
    }

    for (final inv in _extractInvoices(_financesMap)) {
      final tip = _toDouble(inv['tipAmount'] ?? inv['tip_amount']) ?? 0;
      if (tip <= 0) continue;
      final ref = _directString(inv, const [
            'bookingReference',
            'invoiceNumber',
            'reference',
            'number',
          ]) ??
          'Prestation';
      final clientMap = inv['client'];
      final clientName = clientMap is Map
          ? _directString(
              Map<String, dynamic>.from(clientMap),
              const ['name', 'fullName'],
            )
          : null;
      items.add(
        DashboardActivityItem(
          title: 'Pourboire reçu',
          subtitle: clientName != null ? '$clientName · $ref' : 'Réf. $ref',
          icon: Icons.volunteer_activism_outlined,
          isTip: true,
          isCompleted: true,
          trailingBadge: '+${formatCad(tip)}',
        ),
      );
      if (items.length >= 5) break;
    }

    return items.take(4).toList();
  }

  DashboardMissionSummary _toMissionSummary(
    Map<String, dynamic> mission, {
    required bool isUpcoming,
  }) {
    final reference = _directString(mission, const [
          'bookingReference',
          'reference',
          'ref',
          'bookingId',
          'id',
        ]) ??
        'Mission';

    final rawProgress =
        mission['progress'] ?? mission['progressPercent'] ?? mission['completion'];
    double progress;
    if (rawProgress is num) {
      progress = (rawProgress.toDouble().clamp(0, 100)) / 100.0;
    } else if (mission['stepIndex'] is num) {
      final step = (mission['stepIndex'] as num).toInt().clamp(0, 6);
      progress = (step + 1) / 7.0;
    } else {
      progress = isUpcoming ? 0.14 : 0.5;
    }

    return DashboardMissionSummary(
      reference: reference,
      client: _extractClient(mission),
      vehicle: _extractVehicle(mission),
      address: _extractAddress(mission),
      service: _extractService(mission),
      progress: progress,
      statusLabel: _humanStatus(_missionStatus(mission), isUpcoming: isUpcoming),
      isUpcoming: isUpcoming,
    );
  }

  static String? _extractClient(Map<String, dynamic> mission) {
    final direct = _directString(mission, const [
      'clientName',
      'client_name',
      'customerName',
    ]);
    if (direct != null) return direct;
    final client = mission['client'];
    if (client is String && client.trim().isNotEmpty) return client.trim();
    if (client is Map) {
      final map = Map<String, dynamic>.from(client);
      final full = _directString(map, const ['fullName', 'fullname', 'name']);
      if (full != null) return full;
      final first = _directString(map, const ['firstName', 'first_name']);
      final last = _directString(map, const ['lastName', 'last_name']);
      final joined = [first, last].whereType<String>().join(' ').trim();
      if (joined.isNotEmpty) return joined;
    }
    return null;
  }

  static String? _extractVehicle(Map<String, dynamic> mission) {
    final direct = _directString(mission, const ['vehicleName', 'vehicle_name']);
    if (direct != null) return direct;
    final veh = mission['vehicle'] ?? mission['car'];
    if (veh is String && veh.trim().isNotEmpty) return veh.trim();
    if (veh is Map) {
      final map = Map<String, dynamic>.from(veh);
      final full = _directString(map, const ['name', 'label', 'title']);
      if (full != null) return full;
      final brand = _directString(map, const ['brand', 'make']);
      final model = _directString(map, const ['model']);
      final joined = [brand, model].whereType<String>().join(' ').trim();
      if (joined.isNotEmpty) return joined;
    }
    return null;
  }

  static String? _extractAddress(Map<String, dynamic> mission) {
    final direct = _directString(mission, const [
      'serviceAddress',
      'formattedAddress',
      'location',
    ]);
    if (direct != null) return direct;
    final addr = mission['address'];
    if (addr is String && addr.trim().isNotEmpty) return addr.trim();
    if (addr is Map) {
      final map = Map<String, dynamic>.from(addr);
      final formatted = _directString(map, const ['formattedAddress', 'label']);
      if (formatted != null) return formatted;
      final street = _directString(map, const ['street']);
      final city = _directString(map, const ['city']);
      final parts = [street, city].whereType<String>().toList();
      if (parts.isNotEmpty) return parts.join(', ');
    }
    return null;
  }

  static String? _extractShortCity(Map<String, dynamic> mission) {
    final addr = mission['address'];
    if (addr is Map) {
      final map = Map<String, dynamic>.from(addr);
      final neighborhood = _directString(map, const ['neighborhood']);
      if (neighborhood != null) return neighborhood;
      final city = _directString(map, const ['city']);
      if (city != null) {
        // Garde uniquement le premier segment court (ex. "Plateau-Mont-Royal")
        return city.split(',').first.trim();
      }
    }
    final full = _extractAddress(mission);
    if (full == null) return null;
    final segments = full.split(',');
    return segments.length > 1 ? segments[1].trim() : segments.first.trim();
  }

  static DateTime? _parseFlexibleDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final iso = DateTime.tryParse(raw.trim());
    if (iso != null) return iso.toLocal();

    // Format Django factures : "23 Dec 2026 • 02:03"
    final match = RegExp(
      r'^(\d{1,2})\s+([A-Za-zÀ-ÿ]+)\s+(\d{4})',
    ).firstMatch(raw.trim());
    if (match != null) {
      final day = int.tryParse(match.group(1)!);
      final monRaw = match.group(2)!.toLowerCase();
      final year = int.tryParse(match.group(3)!);
      const months = <String, int>{
        'jan': 1,
        'fev': 2,
        'fév': 2,
        'feb': 2,
        'mar': 3,
        'avr': 4,
        'apr': 4,
        'mai': 5,
        'may': 5,
        'jun': 6,
        'juin': 6,
        'jul': 7,
        'juil': 7,
        'aug': 8,
        'aou': 8,
        'aoû': 8,
        'sep': 9,
        'oct': 10,
        'nov': 11,
        'dec': 12,
        'déc': 12,
      };
      int? month;
      for (final entry in months.entries) {
        if (monRaw.startsWith(entry.key)) {
          month = entry.value;
          break;
        }
      }
      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    return null;
  }

  static String? _formatShortDayMonth(DateTime? dt) {
    if (dt == null) return null;
    const labels = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juill.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${dt.day} ${labels[dt.month - 1]}';
  }

  static String? _extractService(Map<String, dynamic> mission) {
    final direct = _directString(mission, const ['serviceName', 'service_name']);
    if (direct != null) return direct;
    final svc = mission['service'];
    if (svc is String && svc.trim().isNotEmpty) return svc.trim();
    if (svc is Map) {
      return _directString(
        Map<String, dynamic>.from(svc),
        const ['name', 'title', 'label'],
      );
    }
    return null;
  }

  static String? _missionStatus(Map<String, dynamic> mission) =>
      _directString(mission, const ['status', 'state', 'missionStatus']);

  static bool isCompletedStatus(String? status) {
    final norm = status?.toLowerCase().replaceAll('_', '-') ?? '';
    return const {
      'completed',
      'complete',
      'done',
      'terminée',
      'terminee',
    }.contains(norm);
  }

  static bool isActiveStatus(String? status) {
    final norm = status?.toLowerCase().replaceAll('_', '-') ?? '';
    return const {
      'en-route',
      'in-progress',
      'started',
      'sur-place',
      'inspection',
      'en-cours',
      'en cours',
      'controle-qualite',
      'accepted',
    }.contains(norm);
  }

  static bool isUpcomingStatus(String? status) {
    final norm = status?.toLowerCase().replaceAll('_', '-') ?? '';
    return const {
      'assigned',
      'assignée',
      'assignee',
      'scheduled',
      'planifiee',
    }.contains(norm);
  }

  static String _humanStatus(String? status, {required bool isUpcoming}) {
    final norm = status?.toUpperCase().replaceAll('-', '_') ?? '';
    return switch (norm) {
      'EN_ROUTE' => 'En route',
      'SUR_PLACE' => 'Sur place',
      'INSPECTION' => 'Inspection',
      'EN_COURS' || 'IN_PROGRESS' => 'En cours',
      'CONTROLE_QUALITE' => 'Contrôle qualité',
      'ASSIGNEE' || 'ASSIGNED' => 'Assignée',
      _ => isUpcoming ? 'Prochaine mission' : 'En cours',
    };
  }

  /// Formatage monétaire fr-CA : `1 142,00 $` (sans dépendance externe).
  static String formatCad(num amount) {
    final negative = amount < 0;
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(intPart[i]);
    }
    return '${negative ? '-' : ''}$buffer,$decPart \$';
  }

  static String formatRating(Object raw) {
    final numVal = _toDouble(raw);
    if (numVal == null) {
      final str = raw.toString().trim();
      return str.contains('★') ? str : '$str ★';
    }
    final formatted = numVal
        .toStringAsFixed(numVal * 10 == (numVal * 10).roundToDouble() ? 1 : 2)
        .replaceAll('.', ',');
    return '$formatted ★';
  }

  static double? _toDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned =
          value.replaceAll(RegExp(r'[^0-9,.\-]'), '').replaceAll(',', '.');
      return double.tryParse(cleaned);
    }
    return null;
  }

  static Map<String, Object> _indexScalars(
    Map<String, dynamic>? source, [
    int depth = 0,
  ]) {
    final index = <String, Object>{};
    if (source == null || depth > 3) return index;
    void visit(Object? node, int level) {
      if (level > 3 || node is! Map) return;
      for (final entry in node.entries) {
        final key = _normalizeKey(entry.key.toString());
        final val = entry.value;
        if (val != null && val is! Map && val is! List) {
          index.putIfAbsent(key, () => val);
        } else if (val is Map) {
          visit(val, level + 1);
        }
      }
    }

    visit(source, 0);
    return index;
  }

  static Object? _lookup(Map<String, Object> index, List<String> keys) {
    for (final key in keys) {
      final hit = index[_normalizeKey(key)];
      if (hit != null) {
        if (kDebugMode) {
          // Trace discrète utile en debug uniquement
        }
        return hit;
      }
    }
    return null;
  }

  static Map<String, dynamic>? _unwrapEnvelope(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    if (map['data'] is Map) {
      return Map<String, dynamic>.from(map['data'] as Map);
    }
    return map;
  }

  static Map<String, dynamic>? _unwrapProfile(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    for (final key in const ['user', 'profile', 'data']) {
      if (map[key] is Map) {
        return Map<String, dynamic>.from(map[key] as Map);
      }
    }
    return map;
  }

  static Map<String, dynamic>? _nestedMap(
    Map<String, dynamic>? parent,
    String key,
  ) {
    if (parent == null) return null;
    final val = parent[key];
    if (val is Map) return Map<String, dynamic>.from(val);
    return null;
  }

  static List<Map<String, dynamic>> _extractMissionList(Object? raw) {
    Object? candidate = raw;
    final envelope = raw;
    if (envelope is Map) {
      for (final key in const ['missions', 'results', 'items', 'data']) {
        final list = envelope[key];
        if (list is List) {
          candidate = list;
          break;
        }
      }
    }
    final resolved = candidate;
    if (resolved is List) {
      return resolved
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const [];
  }

  static List<Map<String, dynamic>> _extractInvoices(
    Map<String, dynamic>? finances,
  ) {
    if (finances == null) return const [];
    final raw = finances['invoices'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const [];
  }

  static String? _directString(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final k in keys) {
      final v = map[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is num) return v.toString();
    }
    return null;
  }

  static String _normalizeKey(String key) =>
      key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}
