import 'package:cardarena_tcg_v2/src/scanner/valo_vision_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a matched Valo Vision candidate', () {
    final result = ValoVisionScanResult.fromJson({
      'status': 'matched',
      'finish_confidence': 'high',
      'latency_ms': 842,
      'candidates': [{
        'rank': 1,
        'score': 0.97,
        'card': {
          'card_id': 28246,
          'name': 'Charizard ex',
          'name_en': 'Charizard ex',
          'number': '199',
          'language': 'en',
          'edition': {'name': '151'},
          'image_url': 'https://example.invalid/card.webp',
        }
      }]
    });
    expect(result.status, ValoVisionStatus.matched);
    expect(result.candidates.single.cardId, 28246);
    expect(result.candidates.single.edition, '151');
    expect(result.requiresHumanChoice, isFalse);
    expect(result.latencyMs, 842);
  });

  test('ambiguous result always requires a human choice', () {
    final result = ValoVisionScanResult.fromJson({
      'status': 'ambiguous',
      'candidates': [
        {'rank': 1, 'score': 0.7, 'card': {'card_id': 1, 'name': 'Card A'}},
        {'rank': 2, 'score': 0.6, 'card': {'card_id': 2, 'name': 'Card B'}},
      ],
    });
    expect(result.requiresHumanChoice, isTrue);
    expect(result.candidates, hasLength(2));
  });

  test('no_match is not an API failure and has no candidates', () {
    final result = ValoVisionScanResult.fromJson({'status': 'no_match'});
    expect(result.status, ValoVisionStatus.noMatch);
    expect(result.candidates, isEmpty);
  });

  test('unknown provider statuses fail explicitly', () {
    expect(
      () => ValoVisionScanResult.fromJson({'status': 'unknown'}),
      throwsFormatException,
    );
  });

  test('ignores malformed candidates while retaining valid matches', () {
    final result = ValoVisionScanResult.fromJson({
      'status': 'ambiguous',
      'candidates': [
        {'rank': 1, 'card': {'card_id': 'not-an-id', 'name': 'Broken'}},
        {'rank': 2, 'card': {'card_id': '42', 'name': 'Valid card', 'edition': 'Set X'}},
      ],
    });
    expect(result.candidates, hasLength(1));
    expect(result.candidates.single.cardId, 42);
    expect(result.candidates.single.edition, 'Set X');
  });

  test('rejects a response without a string status', () {
    expect(
      () => ValoVisionScanResult.fromJson({'candidates': []}),
      throwsFormatException,
    );
  });
}
