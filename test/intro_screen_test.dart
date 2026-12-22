import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rl_auto_technician/routes.dart';
import 'package:rl_auto_technician/screens/intro_screen.dart';
import 'package:rl_auto_technician/screens/login_screen.dart';
import 'package:rl_auto_technician/theme/app_theme.dart';

void main() {
  testWidgets('affiche la page introductive et navigue vers login via Suivant',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.intro,
        routes: {
          AppRoutes.intro: (_) => const IntroScreen(),
          AppRoutes.login: (_) => const LoginScreen(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue chez ELT LAVE-AUTO'), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Interventions guidées étape par étape'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Commencer'), findsOneWidget);

    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('permet de passer directement à la connexion sans overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.5),
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.intro,
          routes: {
            AppRoutes.intro: (_) => const IntroScreen(),
            AppRoutes.login: (_) => const LoginScreen(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
