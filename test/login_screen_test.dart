import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rl_auto_technician/screens/login/login_screen.dart';

void main() {
  testWidgets('affiche le formulaire, valide et permet de voir le mot de passe',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );

    expect(find.text('Bienvenue chez ELT LAVE-AUTO'), findsOneWidget);
    expect(find.text('Courriel professionnel'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isTrue);

    await tester.tap(find.byTooltip('Afficher le mot de passe'));
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isFalse);
    expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);

    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    expect(find.text('Courriel requis.'), findsOneWidget);
    expect(find.text('Mot de passe requis.'), findsOneWidget);
  });

  testWidgets('supporte une taille de fenêtre temporairement nulle',
      (tester) async {
    await tester.pumpWidget(
      const SizedBox(
        width: 0,
        height: 0,
        child: MaterialApp(home: LoginScreen()),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'petit écran, grande police, navigation boutons/gestes et clavier sans overflow',
      (tester) async {
    Future<void> pumpVariant({
      required Size size,
      required EdgeInsets padding,
      required EdgeInsets viewInsets,
      required double textScale,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = FakeViewPadding(
        top: padding.top,
        bottom: padding.bottom,
        left: padding.left,
        right: padding.right,
      );
      tester.view.viewInsets = FakeViewPadding(
        top: viewInsets.top,
        bottom: viewInsets.bottom,
        left: viewInsets.left,
        right: viewInsets.right,
      );
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: padding,
            viewInsets: viewInsets,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    await pumpVariant(
      size: const Size(320, 568),
      padding: const EdgeInsets.only(top: 24, bottom: 48),
      viewInsets: EdgeInsets.zero,
      textScale: 1.6,
    );
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);

    await pumpVariant(
      size: const Size(360, 640),
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      viewInsets: const EdgeInsets.only(bottom: 280),
      textScale: 1.3,
    );
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
