part of '../notifications_screen.dart';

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
