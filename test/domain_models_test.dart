import 'package:cardarena_tcg_v2/src/market/european_price.dart';
import 'package:cardarena_tcg_v2/src/scanner/scan_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScanResult', () {
    test('only one matched candidate can be confirmed directly', () {
      const candidate = ScanCandidate(providerCardId: 'p-1', name: 'Example',
        setName: 'Set', cardNumber: '1/100', confidence: 0.98);
      const result = ScanResult(status: ScanStatus.matched, candidates: [candidate]);
      expect(result.canConfirmSingleMatch, isTrue);
      expect(result.requiresUserChoice, isFalse);
    });

    test('ambiguous result requires user choice', () {
      const result = ScanResult(status: ScanStatus.ambiguous);
      expect(result.requiresUserChoice, isTrue);
      expect(result.canConfirmSingleMatch, isFalse);
    });

    test('no match differs from provider failure', () {
      expect(const ScanResult(status: ScanStatus.noMatch).status,
          isNot(const ScanResult(status: ScanStatus.unavailable).status));
    });
  });

  group('EuropeanCardmarketPrice', () {
    test('missing prices are null, never zero euros', () {
      final price = EuropeanCardmarketPrice(currency: 'EUR', source: 'Cardmarket',
          updatedAt: DateTime.utc(2026, 12, 25));
      expect(price.hasAnyPrice, isFalse);
      expect(price.average, isNull);
    });

    test('retains explicit Cardmarket values and variant', () {
      final price = EuropeanCardmarketPrice(currency: 'EUR', source: 'Cardmarket',
          updatedAt: DateTime.utc(2026, 12, 25), average: 12.50, variant: 'holo');
      expect(price.hasAnyPrice, isTrue);
      expect(price.average, 12.50);
      expect(price.currency, 'EUR');
      expect(price.variant, 'holo');
    });
  });
}
