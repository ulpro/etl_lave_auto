import 'dart:async';

import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../services/realtime_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';

class NotificationsScreen extends StatefulWidget {
  NotificationsScreen({
    super.key,
    ApiClient? apiClient,
    RealtimeService? realtimeService,
  })  : apiClient = apiClient ?? ApiClient.instance,
        realtimeService = realtimeService ?? RealtimeService.instance;

  final ApiClient apiClient;
  final RealtimeService realtimeService;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'Toutes';
  List<_NotificationData> _notifications = [];
  final _pendingReads = <String>{};
  bool _isLoading = true;
  bool _isMarkingAllRead = false;
  String? _errorMessage;
  StreamSubscription<Map<String, dynamic>>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    // Abonnement attaché AVANT le premier chargement pour ne perdre aucun événement.
    _realtimeSubscription = widget.realtimeService.events.listen((event) {
      if (event['type'] == 'notification' && mounted) {
        unawaited(_loadNotifications());
      }
    });
    unawaited(_loadNotifications());
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await widget.apiClient.getJson('/api/v1/notifications/');
      final notifications = _parseNotifications(response);
      if (!mounted) return;
      setState(() => _notifications = notifications);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Réponse de notifications invalide : $error',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_NotificationData> _parseNotifications(Object? response) {
    Object? payload = response;
    final envelope = payload;
    if (envelope is Map<String, dynamic>) {
      for (final key in const ['results', 'notifications', 'items', 'data']) {
        if (envelope[key] is List) {
          payload = envelope[key];
          break;
        }
      }
    }
    final resolved = payload;
    if (resolved is! List) {
      throw const FormatException(
        'Le serveur n’a pas renvoyé une liste de notifications.',
      );
    }
    return resolved.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Une notification reçue n’a pas le format attendu.',
        );
      }
      return _NotificationData.fromJson(item);
    }).toList();
  }

  Future<void> _markRead(_NotificationData notification) async {
    if (notification.isRead || _pendingReads.contains(notification.id)) return;
    setState(() => _pendingReads.add(notification.id));
    try {
      await widget.apiClient.postJson(
        '/api/v1/notifications/${Uri.encodeComponent(notification.id)}/read/',
      );
      if (!mounted) return;
      setState(() {
        final index =
            _notifications.indexWhere((item) => item.id == notification.id);
        if (index >= 0) {
          _notifications[index] = _notifications[index].copyWith(isRead: true);
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de marquer comme lu : $error')),
      );
    } finally {
      if (mounted) setState(() => _pendingReads.remove(notification.id));
    }
  }

  /// Routage déterministe basé sur `actionHref` comme source de vérité,
  /// avec repli sur la catégorie uniquement si aucun chemin n'est fourni.
  void _openNotification(_NotificationData notification) {
    unawaited(_markRead(notification));
    final href = notification.actionHref.trim();
    if (href.isNotEmpty) {
      final path = Uri.tryParse(href)?.path.toLowerCase() ?? href.toLowerCase();
      if (path.endsWith('/documents') || path.contains('/documents/')) {
        Navigator.pushNamed(context, AppRoutes.documents);
        return;
      }
      if (path.endsWith('/finances') ||
          path.contains('/finances/') ||
          path.contains('/payout')) {
        Navigator.pushNamed(context, AppRoutes.finances);
        return;
      }
      if (path.endsWith('/planning') || path.contains('/planning/')) {
        Navigator.pushNamed(context, AppRoutes.planning);
        return;
      }
      if (path.endsWith('/missions') || path.contains('/missions/')) {
        Navigator.pushNamed(context, AppRoutes.missions);
        return;
      }
    }

    if (notification.category == 'Paiements') {
      Navigator.pushNamed(context, AppRoutes.finances);
    } else if (notification.category == 'Missions') {
      Navigator.pushNamed(context, AppRoutes.missions);
    }
  }

  /// Exécution parallèle par lots avec gestion d'erreur individuelle par notification.
  Future<void> _markAllRead() async {
    final unread =
        _notifications.where((notification) => !notification.isRead).toList();
    if (unread.isEmpty || _isMarkingAllRead) return;

    setState(() {
      _isMarkingAllRead = true;
      _pendingReads.addAll(unread.map((n) => n.id));
    });

    final succeededIds = <String>{};
    Object? firstError;

    try {
      await Future.wait(
        unread.map((notification) async {
          try {
            await widget.apiClient.postJson(
              '/api/v1/notifications/${Uri.encodeComponent(notification.id)}/read/',
            );
            succeededIds.add(notification.id);
          } on ApiException catch (error) {
            firstError ??= error;
          }
        }),
      );

      if (!mounted) return;
      if (succeededIds.isNotEmpty) {
        setState(() {
          _notifications = _notifications
              .map(
                (item) => succeededIds.contains(item.id)
                    ? item.copyWith(isRead: true)
                    : item,
              )
              .toList();
        });
      }
      if (firstError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Certaines notifications n’ont pas pu être marquées comme lues : $firstError',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMarkingAllRead = false;
          _pendingReads.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const categories = ['Toutes', 'Missions', 'Paiements', 'Système'];
    final items = _notifications
        .where(
          (notification) =>
              _filter == 'Toutes' || notification.category == _filter,
        )
        .toList();
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final width = MediaQuery.sizeOf(context).width;

    return AppShell(
      activeSection: NavSection.notifications,
      child: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: width >= 960 ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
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
                                'Notifications',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Restez informé de votre activité en temps réel',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories
                            .map(
                              (category) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(category),
                                  selected: _filter == category,
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  onSelected: (_) =>
                                      setState(() => _filter = category),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'ALERTES',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                            ),
                            if (unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.aquaLight,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.full),
                                ),
                                child: Text(
                                  '$unreadCount non lue${unreadCount > 1 ? 's' : ''}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.onAquaLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: (_isMarkingAllRead || unreadCount == 0)
                              ? null
                              : _markAllRead,
                          child: _isMarkingAllRead
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Tout marquer comme lu'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_isLoading)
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
                              Text(
                                'Notifications indisponibles',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                onPressed: _loadNotifications,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 42,
                                color: AppColors.aquaInk,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Aucune notification',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Les nouvelles alertes apparaîtront ici en temps réel.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              _NotificationTile(
                                notification: items[i],
                                read: items[i].isRead,
                                onTap: _pendingReads.contains(items[i].id)
                                    ? null
                                    : () => _openNotification(items[i]),
                              ),
                              if (i < items.length - 1)
                                const Divider(height: 1, indent: 72),
                            ],
                          ],
                        ),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.read,
    required this.onTap,
  });

  final _NotificationData notification;
  final bool read;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isPayment = notification.category == 'Paiements';
    return ColoredBox(
      color: read
          ? AppColors.surfaceCard
          : AppColors.aquaLight.withValues(alpha: 0.25),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              isPayment ? AppColors.successLight : AppColors.aquaLight,
          child: Icon(
            notification.icon,
            color: isPayment ? AppColors.success : AppColors.aquaInk,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                notification.title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: read ? FontWeight.w500 : FontWeight.w700,
                    ),
              ),
            ),
            if (notification.time.isNotEmpty)
              Text(
                notification.time,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            if (!read) ...[
              const SizedBox(width: 6),
              const Icon(Icons.circle, size: 8, color: AppColors.aquaAccent),
            ],
          ],
        ),
        subtitle: notification.detail.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  notification.detail,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            : null,
      ),
    );
  }
}
