part of '../planning_screen.dart';

class _PlanningMission {
  const _PlanningMission({
    required this.reference,
    required this.client,
    required this.detail,
    required this.status,
    required this.time,
    required this.duration,
  });

  final String reference;
  final String client;
  final String detail;
  final String status;
  final String time;
  final String duration;
}
