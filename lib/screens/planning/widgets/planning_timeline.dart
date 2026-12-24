part of '../planning_screen.dart';

class _PlanningTimeline extends StatelessWidget {
  const _PlanningTimeline({required this.missions});

  final List<_PlanningMission> missions;

  @override
  Widget build(BuildContext context) {
    final remoteReferences =
        missions.map((mission) => mission.reference).toSet();
    return Column(
      children: [
        _timeLine(context, '08:00', null),
        _appointment(
          context,
          time: '09:00',
          client: 'Marc Tremblay',
          detail: 'Mercedes-Benz C300 · Lavage complet',
          duration: '09:00 · 75 min',
          status: 'Terminée',
          active: false,
        ),
        if (!remoteReferences.contains('Mission'))
          ...missions.map(
            (mission) => _appointment(
              context,
              time: mission.time,
              client: mission.client,
              detail: mission.detail,
              duration: '${mission.time} · ${mission.duration}',
              status: mission.status,
              active: mission.status == 'En cours',
              reference: mission.reference,
            ),
          ),
        _appointment(
          context,
          time: '10:00',
          client: 'Sophie Martin',
          detail: 'BMW Série 3 · Nettoyage int. & ext.',
          duration: '10:30 · 90 min',
          status: 'En cours',
          active: true,
        ),
        _timeLine(context, '11:00', null),
        _timeLine(context, '12:00', 'Pause dîner'),
        _timeLine(context, '13:00', null),
        _appointment(
          context,
          time: '14:00',
          client: 'Éric Bouchard',
          detail: 'Tesla Model Y · Lavage extérieur & cire',
          duration: '14:00 · 60 min',
          status: 'Assignée',
          active: false,
        ),
        for (final time in ['15:00', '16:00', '17:00'])
          _timeLine(context, time, null),
      ],
    );
  }

  Widget _timeLine(
    BuildContext context,
    String time,
    String? label,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              time,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            child: label == null
                ? const Divider(height: 1)
                : Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _appointment(
    BuildContext context, {
    required String time,
    required String client,
    required String detail,
    required String duration,
    required String status,
    required bool active,
    String? reference,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                time,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color:
                          active ? AppColors.primaryNavy : AppColors.textMain,
                    ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.aquaLight.withValues(alpha: 0.5)
                    : AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color:
                      active ? AppColors.aquaAccent : AppColors.outlineSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          client,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'Terminée'
                              ? AppColors.successLight
                              : status == 'En cours'
                                  ? AppColors.aquaLight
                                  : AppColors.secondaryNavy,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          status,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: status == 'Assignée'
                                        ? Colors.white
                                        : AppColors.textMain,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(duration, style: Theme.of(context).textTheme.labelSmall),
                  if (reference != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      reference,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
