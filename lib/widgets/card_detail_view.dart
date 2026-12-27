import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _detailBg = Color(0xFF080D17);
const _detailPanel = Color(0xFF111C30);
const _detailLine = Color(0xFF344A68);
const _detailMuted = Color(0xFF91A2B8);
const _detailGold = Color(0xFFE2C36C);

class CardDetailView {
  static Future<void> show(BuildContext context, Map<String, dynamic> card, {String? game, String? priceLabel, List<Widget> actions = const []}) => showDialog<void>(
    context: context, barrierColor: Colors.black87,
    builder: (dialogContext) {
      final image = (card['image_url'] ?? card['image'] ?? card['image_small'] ?? '').toString();
      final name = (card['name'] ?? card['name_en'] ?? card['title'] ?? 'Onbekende kaart').toString();
      final set = _text(card['set_name'] ?? card['edition'] ?? card['set'] ?? card['expansion']);
      final number = card['card_number'] ?? card['number'] ?? card['collector_number'];
      final language = card['language'] ?? card['lang'];
      final variant = card['variant'] ?? card['finish'] ?? card['printing'];
      final quantity = (card['quantity'] as num?)?.toInt();
      final price = (card['price_eur'] as num?)?.toDouble();
      final euro = NumberFormat.currency(locale: 'nl_NL', symbol: '€');
      return Dialog(
        backgroundColor: _detailBg, insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: const BorderSide(color: _detailLine)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.of(dialogContext).size.height * .92),
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 15, 12, 8), child: Row(children: [
              const Expanded(child: Text('CARD DETAILS', style: TextStyle(color: _detailGold, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w900))),
              IconButton(onPressed: () => Navigator.pop(dialogContext), icon: const Icon(Icons.close, color: _detailMuted)),
            ])),
            Expanded(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  height: MediaQuery.of(dialogContext).size.height * .43, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C3152), Color(0xFF0D1524)]), border: Border.all(color: _detailLine), boxShadow: const [BoxShadow(color: Color(0x553C78D8), blurRadius: 28, spreadRadius: -10)]),
                  child: image.startsWith('http') ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.style, size: 74, color: _detailMuted)))) : const Center(child: Icon(Icons.style, size: 74, color: _detailMuted)),
                ),
                const SizedBox(height: 18),
                Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(game ?? _text(card['game']) ?? 'Trading Card', textAlign: TextAlign.center, style: const TextStyle(color: _detailGold, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: _detailPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _detailLine)),
                  child: Column(children: [
                    const Text('MARKTWAARDE', style: TextStyle(color: _detailMuted, fontSize: 10, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(priceLabel ?? (price == null ? 'Nog geen prijs beschikbaar' : euro.format(price)), textAlign: TextAlign.center, style: const TextStyle(color: _detailGold, fontSize: 27, fontWeight: FontWeight.w900)),
                    if (card['target_price_eur'] is num) ...[
                      const SizedBox(height: 8),
                      Text('Jouw doelprijs: ${euro.format((card['target_price_eur'] as num).toDouble())}', style: const TextStyle(color: _detailMuted, fontSize: 12)),
                      if (price != null)
                        Text(
                          price <= (card['target_price_eur'] as num).toDouble()
                              ? 'Onder je doelprijs — mooi moment om te kijken!'
                              : 'Nog ${euro.format(price - (card['target_price_eur'] as num).toDouble())} boven je doelprijs',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: price <= (card['target_price_eur'] as num).toDouble()
                                ? const Color(0xFF72D6A0)
                                : _detailMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                    ],
                    if (price != null && quantity != null) ...[
                      const SizedBox(height: 4),
                      Text('Totale waarde (${quantity}x): ${euro.format(price * quantity)}', style: const TextStyle(color: _detailMuted, fontSize: 11)),
                    ],
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('KAARTGEGEVENS', style: TextStyle(color: _detailGold, letterSpacing: 1.4, fontSize: 11, fontWeight: FontWeight.w900)),
                const SizedBox(height: 9),
                _row('Set / editie', set), _row('Kaartnummer', number?.toString()), _row('Taal', _text(language)),
                _row('Uitvoering', _text(variant)), _row('Conditie', _text(card['condition'])),
                _row('Aantal', quantity?.toString()), _row('Prijsbron', _text(card['price_source'])),
                _row('Prijs bijgewerkt', _text(card['price_observed_at'])),
                if (actions.isNotEmpty) ...[const SizedBox(height: 18), Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: actions)],
                const SizedBox(height: 10),
                const Text('Prijzen zijn indicatief en gebaseerd op de laatst beschikbare Valo.Data-notering. Geen gegarandeerde verkoopprijs.', textAlign: TextAlign.center, style: TextStyle(color: _detailMuted, fontSize: 10, height: 1.45)),
              ]),
            )),
          ]),
        ),
      );
    },
  );

  static String? _text(dynamic value) {
    if (value == null) return null;
    if (value is Map) return (value['name'] ?? value['label'] ?? value['value'] ?? value['title'])?.toString();
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static Widget _row(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 112, child: Text(label, style: const TextStyle(color: _detailMuted, fontSize: 12))),
      Expanded(child: Text(value ?? 'Niet beschikbaar', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
    ]),
  );
}
