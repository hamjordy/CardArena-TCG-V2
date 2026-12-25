import 'package:cardarena_tcg_v2/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows collector navigation without gameplay tools', (tester) async {
    await tester.pumpWidget(const CardArenaApp());
    expect(find.text('CardArena'), findsOneWidget);
    expect(find.text('Collectieoverzicht'), findsOneWidget);
    for (final label in ['Home', 'Scannen', 'Binders', 'Waarde', 'Wishlist']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Wedstrijden'), findsNothing);
    expect(find.text('Counter'), findsNothing);
    expect(find.text('Toernooien'), findsNothing);
  });

  testWidgets('opens scanner, binders and portfolio sections', (tester) async {
    await tester.pumpWidget(const CardArenaApp());
    await tester.tap(find.text('Scannen'));
    await tester.pumpAndSettle();
    expect(find.text('AI-kaartscanner'), findsOneWidget);
    await tester.tap(find.text('Binders'));
    await tester.pumpAndSettle();
    expect(find.text('Mijn binders'), findsOneWidget);
    await tester.tap(find.text('Waarde'));
    await tester.pumpAndSettle();
    expect(find.text('Collectiewaarde'), findsOneWidget);
  });
}
