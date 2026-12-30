import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/psa_slab_repository.dart';
import '../../services/valo_gateway_client.dart';

const _psaBg = Color(0xFF080D17);
const _psaPanel = Color(0xFF111C30);
const _psaLine = Color(0xFF344A68);
const _psaMuted = Color(0xFF91A2B8);
const _psaGold = Color(0xFFE2C36C);

class PsaSlabsPage extends StatefulWidget {
  const PsaSlabsPage({super.key});
  @override
  State<PsaSlabsPage> createState() => _PsaSlabsPageState();
}

class _PsaSlabsPageState extends State<PsaSlabsPage> {
  final _repository = PsaSlabRepository();
  final _valo = ValoGatewayClient();
  late Future<List<Map<String, dynamic>>> _slabs;
  bool _saving = false;
  bool _scanning = false;
  final _picker = ImagePicker();
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  XFile? _scanPhoto;
  String _recognizedText = '';
  String? _detectedCert;
  double? _detectedGrade;
  Map<String, dynamic>? _valoCardMatch;
  String _psaScanGame = 'pokemon';
  String _searchQuery = '';
  String _gameFilter = 'Alle TCGs';
  String _sortMode = 'Nieuwste';
  String _valueFilter = 'Alle waarderingen';

  @override
  void initState() {
    super.initState();
    _slabs = _repository.getSlabs();
  }

  Future<void> _reload() async {
    final next = _repository.getSlabs();
    setState(() => _slabs = next);
    await next;
  }

  @override
  void dispose() { _recognizer.close(); super.dispose(); }

  Map<String, dynamic>? _extractValoCard(Map<String, dynamic> response) {
    final rawCandidates = response['candidates'];
    if (rawCandidates is! List) return null;
    for (final raw in rawCandidates) {
      if (raw is! Map) continue;
      final candidate = Map<String, dynamic>.from(raw);
      final rawCard = candidate['card'];
      if (rawCard is Map) return Map<String, dynamic>.from(rawCard);
      return candidate;
    }
    return null;
  }

  String _valoText(Map<String, dynamic>? card, List<String> keys) {
    if (card == null) return '';
    for (final key in keys) {
      final value = card[key];
      if (value != null && value.toString().trim().isNotEmpty) return value.toString().trim();
    }
    return '';
  }

  Future<void> _scanPsaLabel(ImageSource source) async {
    if (_scanning) return;
    try {
      final photo = await _picker.pickImage(source: source, imageQuality: 90, maxWidth: 2000);
      if (photo == null || !mounted) return;
      setState(() { _scanning = true; _scanPhoto = photo; _recognizedText = ''; _detectedCert = null; _detectedGrade = null; _valoCardMatch = null; });

      // Read the PSA label locally, then send the same full-slab photo through
      // the existing Valo.Vision gateway to identify the card behind the slab.
      final ocrFuture = _recognizer.processImage(InputImage.fromFilePath(photo.path));
      Map<String, dynamic>? cardMatch;
      String? valoError;
      try {
        final scan = await _valo.scan(image: photo, game: _psaScanGame);
        cardMatch = _extractValoCard(scan);
        if (cardMatch == null) valoError = 'Valo.Vision heeft geen kaartmatch teruggegeven.';
      } on ValoGatewayException catch (error) {
        valoError = error.message;
      } catch (error) {
        valoError = error.toString();
      }
      final result = await ocrFuture;
      final text = result.text;
      final normalized = text.toUpperCase().replaceAll('\n', ' ');
      final certMatch = RegExp(r'\b\d{7,10}\b').firstMatch(normalized);
      final gradeMatch = RegExp(r'\b(?:GEM\s*MT|GEM\s*MINT|MINT|NM-MT|NM|EX-MT|EX|VG-EX|VG)?\s*(10|9\.5|9|8\.5|8|7\.5|7|6|5|4|3|2|1)\b').firstMatch(normalized);
      final parsedGrade = gradeMatch == null ? null : double.tryParse(gradeMatch.group(1)!);
      if (!mounted) return;
      setState(() { _recognizedText = text; _detectedCert = certMatch?.group(0); _detectedGrade = parsedGrade; _valoCardMatch = cardMatch; _scanning = false; });
      final cardLabel = cardMatch == null ? 'Geen kaartmatch via Valo.Vision.' : 'Kaart herkend via Valo.Vision.';
      final label = certMatch == null ? 'Certificaatnummer handmatig controleren.' : 'PSA-label gelezen.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$cardLabel $label${valoError == null ? '' : ' $valoError'}')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _scanning = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PSA-scan mislukt: ' + error.toString())));
    }
  }

  Future<void> _addSlab() async {
    List<Map<String, dynamic>> collectionCards;
    try {
      collectionCards = await _repository.getCollectionCards();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Collectiekaarten laden mislukt: $error')),
      );
      return;
    }
    String? linkedCollectionCardId;
    final name = TextEditingController(text: _valoText(_valoCardMatch, ['name', 'card_name', 'title']));
    final cert = TextEditingController(text: _detectedCert ?? '');
    final set = TextEditingController(text: _valoText(_valoCardMatch, ['set_name', 'edition_name', 'set']));
    final number = TextEditingController(text: _valoText(_valoCardMatch, ['card_number', 'number', 'collector_number']));
    final language = TextEditingController(text: _valoText(_valoCardMatch, ['language', 'lang']).isEmpty ? 'English' : _valoText(_valoCardMatch, ['language', 'lang']));
    final year = TextEditingController();
    const games = ['Pokémon', 'One Piece', 'Lorcana', 'Yu-Gi-Oh!', 'Magic: The Gathering'];
    const grades = [10.0, 9.5, 9.0, 8.5, 8.0, 7.5, 7.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0];
    String game = switch (_psaScanGame) {
      'onepiece' => 'One Piece',
      'lorcana' => 'Lorcana',
      'yugioh' => 'Yu-Gi-Oh!',
      'magic' => 'Magic: The Gathering',
      _ => 'Pokémon',
    };
    double grade = _detectedGrade ?? 10;
    if (!grades.contains(grade)) grade = 10;
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refreshDialog) => AlertDialog(
          backgroundColor: _psaPanel,
          title: const Text('PSA-slab toevoegen'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Kaartnaam *'),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Vul de kaartnaam in.' : null),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: game, decoration: const InputDecoration(labelText: 'TCG'),
                    items: games.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                    onChanged: (value) => refreshDialog(() => game = value ?? game),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<double>(
                    value: grade, decoration: const InputDecoration(labelText: 'PSA-grade'),
                    items: grades.map((value) => DropdownMenuItem(value: value,
                      child: Text(value == value.roundToDouble() ? value.toInt().toString() : value.toString()))).toList(),
                    onChanged: (value) => refreshDialog(() => grade = value ?? grade),
                  ),
                  const SizedBox(height: 12),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: linkedCollectionCardId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Koppel aan kaart in je collectie (optioneel)'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Niet gekoppeld')),
                      ...collectionCards.map((card) => DropdownMenuItem<String?>(
                        value: card['id'].toString(),
                        child: Text(
                          [
                            card['name']?.toString() ?? 'Onbekende kaart',
                            card['game']?.toString() ?? '',
                            if ((card['set_name'] ?? '').toString().isNotEmpty) card['set_name'].toString(),
                          ].where((part) => part.isNotEmpty).join(' · '),
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                    ],
                    onChanged: (value) => refreshDialog(() => linkedCollectionCardId = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(controller: cert, decoration: const InputDecoration(labelText: 'PSA-certificaatnummer')),
                  const SizedBox(height: 12),
                  TextFormField(controller: set, decoration: const InputDecoration(labelText: 'Set / editie')),
                  const SizedBox(height: 12),
                  TextFormField(controller: number, decoration: const InputDecoration(labelText: 'Kaartnummer')),
                  const SizedBox(height: 12),
                  TextFormField(controller: language, decoration: const InputDecoration(labelText: 'Taal')),
                  const SizedBox(height: 12),
                  TextFormField(controller: year, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Jaar (optioneel)')),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuleren')),
            FilledButton(onPressed: () {
              if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true);
            }, child: const Text('Opslaan in PSA-binder')),
          ],
        ),
      ),
    );
    if (accepted != true || !mounted) {
      name.dispose(); cert.dispose(); set.dispose(); number.dispose(); language.dispose(); year.dispose();
      return;
    }
    setState(() => _saving = true);
    try {
      await _repository.addSlab(cardName: name.text, game: game, grade: grade, certNumber: cert.text,
        setName: set.text, cardNumber: number.text, language: language.text, yearLabel: year.text, slabPhotoPath: _scanPhoto?.path, collectionCardId: linkedCollectionCardId, recognitionData: {'ocr_text': _recognizedText, 'ocr_used': _recognizedText.isNotEmpty, 'valo_card_match': _valoCardMatch, 'valo_scan_game': _psaScanGame});
      if (!mounted) return;
      setState(() { _slabs = _repository.getSlabs(); _saving = false; _scanPhoto = null; _recognizedText = ''; _detectedCert = null; _detectedGrade = null; _valoCardMatch = null; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PSA-slab opgeslagen in je PSA-binder.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Opslaan mislukt: ' + error.toString())));
    } finally {
      name.dispose(); cert.dispose(); set.dispose(); number.dispose(); language.dispose(); year.dispose();
    }
  }

  Future<void> _editSlabValue(Map<String, dynamic> slab) async {
    final current = slab['estimated_value_eur'];
    final value = TextEditingController(text: current == null ? '' : current.toString());
    final source = TextEditingController(text: (slab['price_source'] ?? '').toString());
    final key = GlobalKey<FormState>();
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: _psaPanel,
          title: const Text('PSA-waarde bijwerken'),
          content: Form(
            key: key,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Geschatte marktwaarde (€)', prefixText: '€ '),
                validator: (text) {
                  if (text == null || text.trim().isEmpty) return null;
                  final parsed = double.tryParse(text.trim().replaceAll(',', '.'));
                  if (parsed == null || !parsed.isFinite || parsed < 0) return 'Vul een geldig bedrag in.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: source,
                decoration: const InputDecoration(labelText: 'Prijsbron (bijv. PSA Price Guide)'),
                validator: (text) => value.text.trim().isNotEmpty && (text == null || text.trim().isEmpty)
                    ? 'Vermeld de bron van deze waardering.' : null,
              ),
              const SizedBox(height: 8),
              const Text('Vul alleen een waarde in die je zelf bij een betrouwbare bron hebt gecontroleerd. De bron en controledatum worden bewaard.', style: TextStyle(color: _psaMuted, fontSize: 12)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuleren')),
            FilledButton(onPressed: () { if (key.currentState?.validate() ?? false) Navigator.pop(dialogContext, true); }, child: const Text('Waarde opslaan')),
          ],
        ),
      );
      if (accepted == true && mounted) {
        final raw = value.text.trim().replaceAll(',', '.');
        await _repository.updateSlabValue(
          id: slab['id'].toString(),
          valueEur: raw.isEmpty ? null : double.parse(raw),
          source: source.text,
        );
        await _reload();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PSA-waardering bijgewerkt.')),
        );
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PSA-waardering opslaan mislukt: $error')),
      );
    } finally {
      value.dispose();
      source.dispose();
    }
  }

  Future<void> _editSlabDetails(Map<String, dynamic> slab) async {
    final name = TextEditingController(text: (slab['card_name'] ?? '').toString());
    final cert = TextEditingController(text: (slab['cert_number'] ?? '').toString());
    final setName = TextEditingController(text: (slab['set_name'] ?? '').toString());
    final cardNumber = TextEditingController(text: (slab['card_number'] ?? '').toString());
    final language = TextEditingController(text: (slab['language'] ?? '').toString());
    final year = TextEditingController(text: (slab['year_label'] ?? '').toString());
    const games = ['Pokémon', 'One Piece', 'Lorcana', 'Yu-Gi-Oh!', 'Magic: The Gathering'];
    const grades = [10.0, 9.5, 9.0, 8.5, 8.0, 7.5, 7.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0];
    var game = (slab['game'] ?? games.first).toString();
    if (!games.contains(game)) game = games.first;
    var grade = double.tryParse((slab['grade'] ?? '').toString()) ?? 10.0;
    if (!grades.contains(grade)) grade = 10.0;
    final formKey = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refreshDialog) => AlertDialog(
          backgroundColor: _psaPanel,
          title: const Text('PSA-slab bewerken'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Kaartnaam *'),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Vul de kaartnaam in.' : null),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: game, decoration: const InputDecoration(labelText: 'TCG'),
                    items: games.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                    onChanged: (value) => refreshDialog(() => game = value ?? game),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<double>(
                    value: grade, decoration: const InputDecoration(labelText: 'PSA-grade'),
                    items: grades.map((item) => DropdownMenuItem(value: item,
                      child: Text(item == item.roundToDouble() ? item.toInt().toString() : item.toString()))).toList(),
                    onChanged: (value) => refreshDialog(() => grade = value ?? grade),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(controller: cert, decoration: const InputDecoration(labelText: 'PSA-certificaatnummer')),
                  const SizedBox(height: 10),
                  TextFormField(controller: setName, decoration: const InputDecoration(labelText: 'Set / editie')),
                  const SizedBox(height: 10),
                  TextFormField(controller: cardNumber, decoration: const InputDecoration(labelText: 'Kaartnummer')),
                  const SizedBox(height: 10),
                  TextFormField(controller: language, decoration: const InputDecoration(labelText: 'Taal')),
                  const SizedBox(height: 10),
                  TextFormField(controller: year, keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jaar')),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuleren')),
            FilledButton(onPressed: () {
              if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true);
            }, child: const Text('Wijzigingen opslaan')),
          ],
        ),
      ),
    );
    try {
      if (accepted == true) {
        await _repository.updateSlabDetails(
          id: slab['id'].toString(), cardName: name.text, game: game, grade: grade,
          certNumber: cert.text, setName: setName.text, cardNumber: cardNumber.text,
          language: language.text, yearLabel: year.text,
        );
        await _reload();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PSA-slabgegevens bijgewerkt.')),
        );
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bewerken mislukt: $error')),
      );
    } finally {
      name.dispose(); cert.dispose(); setName.dispose(); cardNumber.dispose();
      language.dispose(); year.dispose();
    }
  }

  Future<void> _showSlabDetails(Map<String, dynamic> slab) async {
    final cert = (slab['cert_number'] ?? '').toString().trim();
    final photoUrl = (slab['slab_photo_signed_url'] ?? '').toString();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: _psaPanel,
        insetPadding: const EdgeInsets.all(18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _psaLine),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Expanded(child: Text('PSA GRADED CARD',
                    style: TextStyle(color: _psaGold, fontSize: 11,
                      letterSpacing: 1.6, fontWeight: FontWeight.w900))),
                  IconButton(onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close)),
                ]),
                const SizedBox(height: 8),
                if (photoUrl.startsWith('http'))
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(photoUrl, width: double.infinity,
                      height: 330, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => _slabPhotoPlaceholder()),
                  )
                else
                  SizedBox(width: double.infinity, height: 220,
                    child: _slabPhotoPlaceholder()),
                const SizedBox(height: 18),
                Text(slab['card_name']?.toString() ?? 'PSA-kaart',
                  style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: _psaGold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _psaGold.withValues(alpha: .55))),
                    child: Text('PSA ${slab['grade']}',
                      style: const TextStyle(color: _psaGold, fontSize: 18, fontWeight: FontWeight.w900))),
                  const SizedBox(width: 10),
                  if (cert.isNotEmpty) Expanded(child: Text('Cert. $cert',
                    style: const TextStyle(color: _psaMuted, fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 18),
                const Divider(color: _psaLine),
                _detailRow('TCG', slab['game']),
                _detailRow('Set / editie', slab['set_name']),
                _detailRow('Kaartnummer', slab['card_number']),
                _detailRow('Taal', slab['language']),
                _detailRow('Jaar', slab['year_label']),
                _detailRow('Collectiekoppeling',
                  (slab['collection_card_id'] ?? '').toString().isEmpty ? 'Geen' : 'Gekoppeld'),
                _detailRow('Geschatte waarde', slab['estimated_value_eur'] == null ? 'Nog niet ingevuld' : '€ ' + (double.tryParse(slab['estimated_value_eur'].toString())?.toStringAsFixed(2) ?? slab['estimated_value_eur'].toString())),
                _detailRow('Prijsbron', slab['price_source']),
                _detailRow('Laatste prijscontrole', slab['price_observed_at'] == null ? null : DateTime.tryParse(slab['price_observed_at'].toString())?.toLocal().toString().split('.').first),
                const SizedBox(height: 18),
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async { await _editSlabDetails(slab); if (mounted) Navigator.pop(dialogContext); },
                    icon: const Icon(Icons.edit_outlined), label: const Text('Slabgegevens bewerken'),
                  )),
                const SizedBox(height: 8),
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async { await _editSlabValue(slab); if (mounted) Navigator.pop(dialogContext); },
                    icon: const Icon(Icons.euro), label: const Text('PSA-waardering invoeren / wijzigen'),
                  )),
                const SizedBox(height: 8),
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.https('www.psacard.com', '/priceguide'), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.open_in_new), label: const Text('Open officiële PSA Price Guide'),
                  )),
                const SizedBox(height: 8),
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.https('www.psacard.com', '/auctionprices'), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.show_chart), label: const Text('Bekijk PSA Auction Prices'),
                  )),
                const SizedBox(height: 8),
                if (cert.isNotEmpty)
                  SizedBox(width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final uri = Uri.https('www.psacard.com', '/cert/$cert');
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      },
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('Bekijk certificaat bij PSA'),
                    )),
                const SizedBox(height: 10),
                const Text(
                  'PSA toont de gegevens die bij dit certificaatnummer horen. Vergelijk kaart, set, kaartnummer en grade met de slab. Een overeenkomend nummer bewijst niet dat de fysieke slab echt is.',
                  style: TextStyle(color: _psaMuted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _slabPhotoPlaceholder() => Container(
    decoration: BoxDecoration(color: const Color(0xFF182944),
      borderRadius: BorderRadius.circular(16), border: Border.all(color: _psaLine)),
    child: const Center(child: Icon(Icons.workspace_premium, color: _psaGold, size: 72)),
  );

  Widget _detailRow(String label, Object? value) {
    final text = (value ?? '').toString().trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 125, child: Text(label, style: const TextStyle(color: _psaMuted))),
        Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]),
    );
  }

  String _csvCell(Object? value) {
    final text = (value ?? '').toString().replaceAll('"', '""');
    return '"$text"';
  }

  Future<void> _exportPsaBinder() async {
    try {
      final slabs = await _repository.getSlabs();
      if (slabs.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Je PSA-binder bevat nog geen slabs om te exporteren.')),
        );
        return;
      }
      const headers = [
        'Kaartnaam', 'TCG', 'PSA-grade', 'Certificaatnummer', 'Set / editie',
        'Kaartnummer', 'Taal', 'Jaar', 'Geschatte waarde EUR', 'Prijsbron',
        'Prijs gecontroleerd op', 'Collectiekaart-ID', 'Aangemaakt op',
      ];
      final rows = <String>[
        headers.map(_csvCell).join(','),
        ...slabs.map((slab) => [
          slab['card_name'], slab['game'], slab['grade'], slab['cert_number'],
          slab['set_name'], slab['card_number'], slab['language'],
          slab['year_label'], slab['estimated_value_eur'], slab['price_source'],
          slab['price_observed_at'], slab['collection_card_id'], slab['created_at'],
        ].map(_csvCell).join(',')),
      ];
      final csv = '\uFEFF' + rows.join('\r\n');
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(csv)),
            mimeType: 'text/csv',
            name: 'cardarena-psa-binder.csv',
          ),
        ],
        subject: 'CardArena PSA-binder export',
        text: 'Export van ${slabs.length} PSA-slabs uit CardArena.',
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PSA-export mislukt: $error')),
      );
    }
  }

  Future<void> _deleteSlab(Map<String, dynamic> slab) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _psaPanel,
        title: const Text('PSA-slab verwijderen?'),
        content: Text('Weet je zeker dat je ' + (slab['card_name']?.toString() ?? 'deze kaart') + ' uit je PSA-binder wilt verwijderen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuleren')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Verwijderen')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteSlab(slab['id'].toString());
      if (!mounted) return;
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PSA-slab verwijderd.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verwijderen mislukt: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    color: _psaBg,
    child: FutureBuilder<List<Map<String, dynamic>>>(
      future: _slabs,
      builder: (context, snapshot) {
        final slabs = snapshot.data ?? const <Map<String, dynamic>>[];
        final games = ['Alle TCGs', ...{
          for (final slab in slabs)
            if ((slab['game'] ?? '').toString().trim().isNotEmpty)
              slab['game'].toString().trim(),
        }];
        final visibleSlabs = slabs.where((slab) {
          final query = _searchQuery.trim().toLowerCase();
          final name = (slab['card_name'] ?? '').toString().toLowerCase();
          final cert = (slab['cert_number'] ?? '').toString().toLowerCase();
          final matchesSearch = query.isEmpty || name.contains(query) || cert.contains(query);
          final matchesGame = _gameFilter == 'Alle TCGs' || slab['game']?.toString() == _gameFilter;
          final hasValue = slab['estimated_value_eur'] != null;
          final matchesValue = _valueFilter == 'Alle waarderingen' ||
              (_valueFilter == 'Met waardering' && hasValue) ||
              (_valueFilter == 'Zonder waardering' && !hasValue);
          return matchesSearch && matchesGame && matchesValue;
        }).toList();
        if (_sortMode == 'Hoogste PSA-grade') {
          visibleSlabs.sort((a, b) => (double.tryParse((b['grade'] ?? '').toString()) ?? 0)
              .compareTo(double.tryParse((a['grade'] ?? '').toString()) ?? 0));
        } else if (_sortMode == 'Laagste PSA-grade') {
          visibleSlabs.sort((a, b) => (double.tryParse((a['grade'] ?? '').toString()) ?? 0)
              .compareTo(double.tryParse((b['grade'] ?? '').toString()) ?? 0));
        } else if (_sortMode == 'Hoogste waarde') {
          visibleSlabs.sort((a, b) => (double.tryParse((b['estimated_value_eur'] ?? '').toString()) ?? -1)
              .compareTo(double.tryParse((a['estimated_value_eur'] ?? '').toString()) ?? -1));
        } else if (_sortMode == 'Laagste waarde') {
          visibleSlabs.sort((a, b) => (double.tryParse((a['estimated_value_eur'] ?? '').toString()) ?? double.infinity)
              .compareTo(double.tryParse((b['estimated_value_eur'] ?? '').toString()) ?? double.infinity));
        }
        final totalEstimatedValue = slabs.fold<double>(0, (total, slab) {
          final parsed = double.tryParse((slab['estimated_value_eur'] ?? '').toString());
          return total + (parsed ?? 0);
        });
        final valuedSlabCount = slabs.where((slab) => slab['estimated_value_eur'] != null).length;
        final totalValueLabel = '€ ' + totalEstimatedValue.toStringAsFixed(2).replaceAll('.', ',');
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              Row(children: [
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('GRADED COLLECTION', style: TextStyle(color: _psaGold, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Mijn PSA-binder', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900)),
                ])),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _exportPsaBinder,
                      icon: const Icon(Icons.ios_share),
                      label: const Text('Export'),
                    ),
                    FilledButton.icon(onPressed: _saving ? null : _addSlab,
                      icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add),
                      label: const Text('Toevoegen')),
                  ],
                ),
              ]),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _psaPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _psaLine)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('PSA-label scanner', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 5),
                  const Text('Fotografeer de volledige PSA-slab. Valo.Vision probeert de kaart te herkennen en OCR leest het PSA-label. Controleer alle gegevens voordat je opslaat; een scan is geen echtheidscontrole.', style: TextStyle(color: _psaMuted, height: 1.4)),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _psaScanGame,
                    decoration: const InputDecoration(labelText: 'TCG voor Valo.Vision-kaartscan'),
                    items: const [
                      DropdownMenuItem(value: 'pokemon', child: Text('Pokémon')),
                      DropdownMenuItem(value: 'onepiece', child: Text('One Piece')),
                      DropdownMenuItem(value: 'lorcana', child: Text('Lorcana')),
                      DropdownMenuItem(value: 'yugioh', child: Text('Yu-Gi-Oh!')),
                      DropdownMenuItem(value: 'magic', child: Text('Magic: The Gathering')),
                    ],
                    onChanged: _scanning ? null : (value) => setState(() => _psaScanGame = value ?? 'pokemon'),
                  ),
                  if (_valoCardMatch != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFF182944), borderRadius: BorderRadius.circular(12), border: Border.all(color: _psaGold.withValues(alpha: .45))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('KAARTMATCH VIA VALO.VISION', style: TextStyle(color: _psaGold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                        const SizedBox(height: 5),
                        Text(_valoText(_valoCardMatch, ['name', 'card_name', 'title']).isEmpty ? 'Kaart gevonden — controleer de details in het formulier.' : _valoText(_valoCardMatch, ['name', 'card_name', 'title']), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('Controleer de kaartmatch; de slabgegevens worden niet automatisch als geverifieerd beschouwd.', style: const TextStyle(color: _psaMuted, fontSize: 11)),
                      ]),
                    ),
                  ],
                  if (_scanPhoto != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(_scanPhoto!.path), height: 170, width: double.infinity, fit: BoxFit.contain)),
                  ],
                  if (_detectedCert != null || _detectedGrade != null) ...[
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if (_detectedCert != null) Chip(label: Text('Cert: ' + _detectedCert!)),
                      if (_detectedGrade != null) Chip(label: Text('Grade: ' + _detectedGrade.toString())),
                    ]),
                  ],
                  if (_recognizedText.isNotEmpty) ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('Alle herkende tekst bekijken'), children: [SelectableText(_recognizedText)]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(onPressed: _scanning ? null : () => _scanPsaLabel(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined), label: const Text('Label fotograferen'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: _scanning ? null : () => _scanPsaLabel(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Galerij'))),
                  ]),
                  if (_scanning) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
                  if (_scanPhoto != null) Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: _scanning ? null : _addSlab, icon: const Icon(Icons.add_circle_outline), label: const Text('Gegevens controleren en toevoegen'))),
                ]),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _psaPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _psaLine)),
                child: Row(children: [
                  const Icon(Icons.workspace_premium, color: _psaGold, size: 34),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('PSA graded collectie', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(slabs.length.toString() + ' slabs opgeslagen', style: const TextStyle(color: _psaMuted, fontSize: 12)),
                    const SizedBox(height: 5),
                    Text(totalValueLabel + ' geschatte totaalwaarde', style: const TextStyle(color: _psaGold, fontSize: 17, fontWeight: FontWeight.w900)),
                    Text(valuedSlabCount.toString() + ' van ' + slabs.length.toString() + ' slabs met een ingevoerde waardering', style: const TextStyle(color: _psaMuted, fontSize: 11)),
                  ])),
                ]),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Zoek kaartnaam of PSA-certificaatnummer',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: _psaPanel,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _psaLine)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _psaLine)),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: DropdownButtonFormField<String>(
                  value: games.contains(_gameFilter) ? _gameFilter : 'Alle TCGs',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'TCG-filter'),
                  items: games.map((game) => DropdownMenuItem(value: game, child: Text(game,
                    overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (value) => setState(() => _gameFilter = value ?? 'Alle TCGs'),
                )),
                const SizedBox(width: 10),
                Expanded(child: DropdownButtonFormField<String>(
                  value: _sortMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Sorteren'),
                  items: const [
                    'Nieuwste', 'Hoogste PSA-grade', 'Laagste PSA-grade',
                    'Hoogste waarde', 'Laagste waarde',
                  ].map((mode) => DropdownMenuItem(value: mode, child: Text(mode,
                    overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (value) => setState(() => _sortMode = value ?? 'Nieuwste'),
                )),
              ]),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _valueFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Waarderingsfilter'),
                items: const ['Alle waarderingen', 'Met waardering', 'Zonder waardering']
                    .map((mode) => DropdownMenuItem(value: mode, child: Text(mode)))
                    .toList(),
                onChanged: (value) => setState(() => _valueFilter = value ?? 'Alle waarderingen'),
              ),
              const SizedBox(height: 12),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
              else if (snapshot.hasError)
                Text('PSA-binder laden mislukt: ' + snapshot.error.toString())
              else if (slabs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(color: _psaPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _psaLine)),
                  child: const Column(children: [
                    Icon(Icons.workspace_premium, color: _psaGold, size: 54),
                    SizedBox(height: 12),
                    Text('Je PSA-binder is nog leeg', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    SizedBox(height: 7),
                    Text('Bewaar je PSA-kaarten apart van je raw collectie. Scan het label en controleer de herkende gegevens voordat je opslaat.',
                      textAlign: TextAlign.center, style: TextStyle(color: _psaMuted, height: 1.45)),
                  ]),
                )
              else if (visibleSlabs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Geen PSA-slabs gevonden met deze zoekopdracht of filter.',
                    textAlign: TextAlign.center, style: TextStyle(color: _psaMuted))),
                )
              else
                ...visibleSlabs.map((slab) => Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: Container(
                    decoration: BoxDecoration(color: _psaPanel, borderRadius: BorderRadius.circular(16), border: Border.all(color: _psaLine)),
                    child: ListTile(
                      onTap: () => _showSlabDetails(slab),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                      leading: Container(width: 52, height: 68,
                        decoration: BoxDecoration(color: const Color(0xFF182944), borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: _psaGold.withValues(alpha: .7))),
                        child: (slab['slab_photo_signed_url'] is String) ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(slab['slab_photo_signed_url'] as String, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.workspace_premium, color: _psaGold, size: 28))) : const Icon(Icons.workspace_premium, color: _psaGold, size: 28)),
                      title: Text(slab['card_name']?.toString() ?? 'PSA-kaart', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text([
                        slab['game']?.toString() ?? '',
                        if ((slab['set_name'] ?? '').toString().isNotEmpty) slab['set_name'].toString(),
                        if ((slab['cert_number'] ?? '').toString().isNotEmpty) 'Cert. ' + slab['cert_number'].toString(),
                        if (slab['estimated_value_eur'] != null) '€ ' + (double.tryParse(slab['estimated_value_eur'].toString())?.toStringAsFixed(2) ?? slab['estimated_value_eur'].toString()),
                        if ((slab['collection_card_id'] ?? '').toString().isNotEmpty) 'Gekoppeld aan collectie',
                      ].join(' · '), style: const TextStyle(color: _psaMuted, fontSize: 11)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if ((slab['cert_number'] ?? '').toString().trim().isNotEmpty)
                          IconButton(
                            tooltip: 'Controleer certificaat bij PSA',
                            icon: const Icon(Icons.verified_outlined, color: _psaGold),
                            onPressed: () async {
                              final certNumber = (slab['cert_number'] ?? '').toString().trim();
                              final uri = Uri.https('www.psacard.com', '/cert/$certNumber');
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                          ),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(color: _psaGold.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
                          child: Text('PSA ' + slab['grade'].toString(), style: const TextStyle(color: _psaGold, fontWeight: FontWeight.w900))),
                        PopupMenuButton<String>(
                          onSelected: (value) { if (value == 'delete') _deleteSlab(slab); },
                          itemBuilder: (context) => const [PopupMenuItem(value: 'delete', child: Text('Verwijderen'))],
                        ),
                      ]),
                    ),
                  ),
                )),
            ],
          ),
        );
      },
    ),
  );
}
