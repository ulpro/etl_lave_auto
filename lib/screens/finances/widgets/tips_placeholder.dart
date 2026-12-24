part of '../finances_screen.dart';

class _TipsPlaceholder extends StatelessWidget {
  const _TipsPlaceholder({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.aquaLight.withValues(alpha: 0.7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                Icons.volunteer_activism_outlined,
                color: AppColors.aquaInk,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pourboires cumulés',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    '100 % versés au technicien',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            Text(value),
          ],
        ),
      ),
    );
  }
}
