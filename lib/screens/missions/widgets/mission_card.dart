part of '../missions_screen.dart';

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.item, required this.onOpen});

  final _MissionItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isCompleted = item.status == 'completed';
    final badgeBg = switch (item.status) {
      'in-progress' => AppColors.aquaLight,
      'en-route' => AppColors.secondaryNavy,
      'completed' => AppColors.successLight,
      _ => AppColors.surfaceBg,
    };
    final badgeFg = switch (item.status) {
      'in-progress' => AppColors.onAquaLight,
      'en-route' => AppColors.onSecondaryNavy,
      'completed' => AppColors.onSuccess,
      _ => AppColors.textMain,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.id,
                        style: Theme.of(context).textTheme.labelSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: item.status == 'assigned'
                            ? Border.all(color: AppColors.outline)
                            : null,
                      ),
                      child: Text(
                        item.statusLabel,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: badgeFg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.client,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(item.vehicleService,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Text(
                      item.price,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppColors.primaryNavy),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.outlineSubtle),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              size: 16, color: AppColors.aquaInk),
                          const SizedBox(width: 8),
                          Text(item.schedule,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 16, color: AppColors.aquaInk),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.address,
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isCompleted)
              OutlinedButton(
                onPressed: onOpen,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Voir les détails'),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: AppColors.aquaInk),
                  ],
                ),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: onOpen,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Voir les détails'),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: AppColors.aquaAccent),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
