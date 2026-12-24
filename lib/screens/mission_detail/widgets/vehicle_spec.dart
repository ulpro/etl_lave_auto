part of '../mission_detail_screen.dart';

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
