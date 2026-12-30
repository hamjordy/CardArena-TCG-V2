import 'dart:ui' show Size;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cardarena_tcg_v2/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
      httpClient: MockClient((request) async => http.Response(
        '[]',
        200,
        headers: const {'content-type': 'application/json'},
      )),
    );
  });

  testWidgets('shows reference-led catalog without gameplay tools', (tester) async {
    tester.view.physicalSize = const Size(864, 1920);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: CollectorShell()));
    await tester.pump();
    expect(find.text('Pokémon'), findsOneWidget);
    expect(find.text('Alle talen'), findsAtLeastNWidgets(1));
    for (final label in ['Alle', 'Kaarten', 'Sets', 'Sealed']) {
      expect(find.text(label), findsAtLeastNWidgets(1));
    }
    expect(find.text('Zoek kaartnaam of kaartnummer…'), findsOneWidget);
    expect(find.text('Wedstrijden'), findsNothing);
    expect(find.text('Counter'), findsNothing);
    expect(find.text('Toernooien'), findsNothing);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('opens scanner, binders and portfolio sections', (tester) async {
    tester.view.physicalSize = const Size(864, 1920);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: CollectorShell()));
    await tester.pump();
    await tester.tap(find.text('Scannen'));
    await tester.pumpAndSettle();
    expect(find.text('Scansessie'), findsOneWidget);
    await tester.tap(find.text('Binders'));
    await tester.pumpAndSettle();
    expect(find.text('Mijn binders'), findsOneWidget);
    await tester.tap(find.text('Waarde'));
    await tester.pumpAndSettle();
    expect(find.text('Collectiewaarde'), findsOneWidget);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
