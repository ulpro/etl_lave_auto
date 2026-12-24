import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'screens/intro/intro_screen.dart';
import 'screens/login/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/missions/missions_screen.dart';
import 'screens/marketplace/marketplace_screen.dart';
import 'screens/mission_detail/mission_detail_screen.dart';
import 'screens/mission_proposal/mission_proposal_screen.dart';
import 'screens/mission_execution/mission_execution_screen.dart';
import 'screens/vehicle_inspection/vehicle_inspection_screen.dart';
import 'screens/field_photos/field_photos_screen.dart';
import 'screens/quality_control/quality_control_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/payout_request/payout_request_screen.dart';
import 'screens/planning/planning_screen.dart';
import 'screens/finances/finances_screen.dart';
import 'screens/documents/documents_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'services/api_client.dart';
import 'services/realtime_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUiOverlayStyle);
  runApp(const RlAutoTechnicianApp());
}

class RlAutoTechnicianApp extends StatefulWidget {
  const RlAutoTechnicianApp({super.key});

  @override
  State<RlAutoTechnicianApp> createState() => _RlAutoTechnicianAppState();
}

class _RlAutoTechnicianAppState extends State<RlAutoTechnicianApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Map<String, dynamic>>? _dispatchSubscription;
  bool _showingProposal = false;

  @override
  void initState() {
    super.initState();
    _dispatchSubscription = RealtimeService.instance.events.listen((event) {
      if (event['type'] == 'dispatch_proposal' && !_showingProposal) {
        final payload = event['payload'];
        final nav = _navigatorKey.currentState;
        if (nav == null) return;
        _showingProposal = true;
        nav
            .pushNamed(
              AppRoutes.missionProposal,
              arguments: payload is Map
                  ? Map<String, dynamic>.from(payload)
                  : null,
            )
            .whenComplete(() => _showingProposal = false);
      }
    });
  }

  @override
  void dispose() {
    _dispatchSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'ELT LAVE-AUTO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.systemUiOverlayStyle,
        child: child ?? const SizedBox.shrink(),
      ),
      initialRoute: AppRoutes.intro,
      routes: {
        AppRoutes.intro: (_) => const IntroScreen(),
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.dashboard: (_) => DashboardScreen(),
        AppRoutes.missions: (_) => MissionsScreen(),
        AppRoutes.profile: (_) => ProfileScreen(),
        AppRoutes.marketplace: (_) => MarketplaceScreen(),
        AppRoutes.missionDetail: (context) {
          final missionId = ModalRoute.of(context)?.settings.arguments;
          if (missionId is! String || missionId.isEmpty) {
            return MissionDetailScreen();
          }
          return MissionDetailScreen(
            missionId: missionId,
            detailFuture: ApiClient.instance.getJson(
              '/api/v1/technician/missions/${Uri.encodeComponent(missionId)}/',
            ),
          );
        },
        AppRoutes.missionProposal: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return MissionProposalScreen(
            proposal:
                args is Map ? Map<String, dynamic>.from(args) : null,
          );
        },
        AppRoutes.missionExecution: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return MissionExecutionScreen(
            missionId: args is String && args.isNotEmpty ? args : null,
          );
        },
        AppRoutes.vehicleInspection: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return VehicleInspectionScreen(
            missionId: args is String && args.isNotEmpty ? args : null,
          );
        },
        AppRoutes.fieldPhotos: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return FieldPhotosScreen(
            missionId: args is String && args.isNotEmpty ? args : null,
          );
        },
        AppRoutes.qualityControl: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return QualityControlScreen(
            missionId: args is String && args.isNotEmpty ? args : null,
          );
        },
        AppRoutes.planning: (_) => PlanningScreen(),
        AppRoutes.finances: (_) => FinancesScreen(),
        AppRoutes.payoutRequest: (_) => PayoutRequestScreen(),
        AppRoutes.notifications: (_) => NotificationsScreen(),
        AppRoutes.documents: (_) => DocumentsScreen(),
      },
    );
  }
}
