import 'package:flutter/material.dart';
import 'dart:ui' show Size;
import 'package:cardarena_tcg_v2/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows reference-led catalog without gameplay tools', (tester) async {
    tester.view.physicalSize = const Size(864, 1920);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: CollectorShell()));
    expect(find.text('Pokémon'), findsOneWidget);
    expect(find.text('Nederlands'), findsOneWidget);
    for (final label in ['Alle', 'Kaarten', 'Sets', 'Sealed']) {
      // "Kaarten" is also used by the collection-stat label.
      expect(find.text(label), findsAtLeastNWidgets(1));
    }
    expect(find.text('Zoek kaarten, sets, sealed...'), findsOneWidget);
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
