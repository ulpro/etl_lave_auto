part of '../notifications_screen.dart';

class _NotificationData {
  const _NotificationData({
    required this.id,
    required this.category,
    required this.icon,
    required this.title,
    required this.detail,
    required this.time,
    required this.isRead,
    this.actionHref = '',
  });

  factory _NotificationData.fromJson(Map<String, dynamic> json) {
    String? stringField(Iterable<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
        if (value is int) return value.toString();
      }
      return null;
    }

    final id = stringField(const ['id', 'notification_id', 'uuid']);
    final title = stringField(const ['title', 'subject', 'name']);
    if (id == null || title == null) {
      throw const FormatException(
        'La notification reçue ne contient pas son identifiant ou son titre.',
      );
    }

    final rawCategory =
        (stringField(const ['category', 'type', 'notification_type']) ?? '')
            .toLowerCase();
    final actionHref =
        stringField(const ['actionHref', 'action_url', 'actionUrl']) ?? '';
    final detail = stringField(
          const ['desc', 'message', 'body', 'description', 'detail'],
        ) ??
        '';
    final path = actionHref.toLowerCase();

    final category = (rawCategory.contains('payment') ||
            rawCategory.contains('payout') ||
            rawCategory.contains('paiement') ||
            path.contains('finance') ||
            path.contains('payout'))
        ? 'Paiements'
        : (rawCategory.contains('mission') || path.contains('mission'))
            ? 'Missions'
            : 'Système';

    final rawTime = stringField(
      const ['createdAt', 'created_at', 'sentAt', 'sent_at', 'time'],
    );
    final date = rawTime == null ? null : DateTime.tryParse(rawTime);
    final readValue = json['isRead'] ?? json['is_read'] ?? json['read'];
    final readAt = json['readAt'] ?? json['read_at'];

    return _NotificationData(
      id: id,
      category: category,
      icon: category == 'Missions'
          ? Icons.local_car_wash_outlined
          : category == 'Paiements'
              ? Icons.payments_outlined
              : path.contains('document')
                  ? Icons.folder_shared_outlined
                  : Icons.notifications_outlined,
      title: title,
      detail: detail,
      time: date == null
          ? (rawTime ?? '')
          : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
      isRead: readValue == true || readAt != null,
      actionHref: actionHref,
    );
  }

  final String id;
  final String category;
  final IconData icon;
  final String title;
  final String detail;
  final String time;
  final bool isRead;
  final String actionHref;

  _NotificationData copyWith({bool? isRead}) => _NotificationData(
        id: id,
        category: category,
        icon: icon,
        title: title,
        detail: detail,
        time: time,
        isRead: isRead ?? this.isRead,
        actionHref: actionHref,
      );
}
