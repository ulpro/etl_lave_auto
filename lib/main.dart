import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'screens/intro_screen.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/missions_screen.dart';
import 'screens/marketplace_screen.dart';
import 'screens/mission_detail_screen.dart';
import 'screens/mission_execution_screen.dart'
    show
        MissionExecutionScreen,
        VehicleInspectionScreen,
        FieldPhotosScreen,
        QualityControlScreen,
        NotificationsScreen;
import 'screens/backend_data_screens.dart'
    show
        PlanningScreen,
        DispatchProposalsScreen,
        FinancesScreen,
        PayoutRequestScreen;
import 'screens/documents_screen.dart';
import 'screens/profile_screen.dart';
import 'services/api_client.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUiOverlayStyle);
  runApp(const RlAutoTechnicianApp());
}

class RlAutoTechnicianApp extends StatelessWidget {
  const RlAutoTechnicianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
        AppRoutes.missionProposal: (_) => DispatchProposalsScreen(),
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
