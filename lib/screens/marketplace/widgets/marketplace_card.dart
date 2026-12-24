part of '../marketplace_screen.dart';

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard({
    required this.offer,
    required this.isClaiming,
    required this.onClaim,
  });

  final _MarketplaceOffer offer;
  final bool isClaiming;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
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
                Text(offer.id, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                Text(offer.service,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(offer.vehicle,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Text(
                  'Gains estimés : ${offer.amount}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.aquaInk,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  offer.location,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (offer.distance.isNotEmpty || offer.duration.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    [offer.distance, offer.duration]
                        .where((value) => value.isNotEmpty)
                        .join(' · '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
            ElevatedButton(
              onPressed: isClaiming ? null : onClaim,
              child: isClaiming
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.aquaAccent,
                      ),
                    )
                  : const Text('Prendre en charge'),
            ),
          ],
        ),
      ),
    );
  }
}
