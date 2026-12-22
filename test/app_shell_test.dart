import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rl_auto_technician/routes.dart';
import 'package:rl_auto_technician/widgets/app_shell.dart';

void main() {
  testWidgets('affiche cinq destinations et relie le bouton central',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const AppShell(
          activeSection: NavSection.dashboard,
          child: Center(child: Text('Accueil destination')),
        ),
        routes: {
          AppRoutes.dashboard: (_) =>
              const Scaffold(body: Text('Accueil destination')),
          AppRoutes.finances: (_) =>
              const Scaffold(body: Text('Revenus destination')),
          AppRoutes.missions: (_) =>
              const Scaffold(body: Text('Missions destination')),
          AppRoutes.planning: (_) =>
              const Scaffold(body: Text('Planning destination')),
          AppRoutes.profile: (_) =>
              const Scaffold(body: Text('Profil destination')),
        },
      ),
    );

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Revenus'), findsOneWidget);
    expect(find.text('Planning'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.byTooltip('Mes missions'), findsOneWidget);

    await tester.tap(find.byTooltip('Mes missions'));
    await tester.pumpAndSettle();
    expect(find.text('Missions destination'), findsOneWidget);
  });

  testWidgets('Planning ouvre la destination planning', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const AppShell(
          activeSection: NavSection.dashboard,
          child: Center(child: Text('Accueil destination')),
        ),
        routes: {
          AppRoutes.planning: (_) =>
              const Scaffold(body: Text('Planning destination')),
        },
      ),
    );

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    expect(find.text('Planning destination'), findsOneWidget);
  });

  testWidgets('la navigation mobile tient sur un petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: AppShell(
          activeSection: NavSection.dashboard,
          child: Center(child: Text('Accueil')),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
