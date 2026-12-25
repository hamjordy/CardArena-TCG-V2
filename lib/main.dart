import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/valo_gateway_client.dart';
import 'src/binders/binder_widgets.dart';

const bg = Color(0xFF080D17), panel = Color(0xFF111C30), panel2 = Color(0xFF17243A);
const line = Color(0xFF344A68), blue = Color(0xFF2868FF), muted = Color(0xFF91A2B8), gold = Color(0xFFE2C36C);

const supabaseUrl = 'https://ksfndiwercwftogfeqlm.supabase.co';
const supabasePublishableKey = 'sb_publishable_euJ--wLEXFc9VnNI3H_LLw_sJa6hiCg';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  runApp(const CardArenaApp());
}

class CardArenaApp extends StatelessWidget {
  const CardArenaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CardArena TCG', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark, surface: panel),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: panel, indicatorColor: blue.withValues(alpha: .18))),
    home: const _AuthGate(),
  );
}


class _AuthGate extends StatelessWidget {
  const _AuthGate();
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Supabase.instance.client.auth.onAuthStateChange,
    builder: (context, snapshot) {
      if (Supabase.instance.client.auth.currentSession != null) return const CollectorShell();
      return const _AuthPage();
    },
  );
}

class _AuthPage extends StatefulWidget {
  const _AuthPage();
  @override
  State<_AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<_AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool creating = false;
  bool busy = false;
  String? error;

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 8) {
      setState(() => error = 'Vul een e-mailadres en een wachtwoord van minimaal 8 tekens in.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final auth = Supabase.instance.client.auth;
      if (creating) {
        await auth.signUp(
          email: email.text.trim(),
          password: password.text,
          emailRedirectTo: 'com.cardarena.tcg://login-callback',
        );
      } else {
        await auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Inloggen is niet gelukt. Controleer je verbinding en probeer opnieuw.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.style, color: gold, size: 54),
            const SizedBox(height: 18),
            const Text('CARDARENA', textAlign: TextAlign.center, style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w900, fontSize: 13, color: gold)),
            const SizedBox(height: 8),
            const Text('Jouw collectie.\nVolledig in beeld.', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, height: 1.15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 30),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: const InputDecoration(labelText: 'E-mailadres', prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true, autofillHints: [creating ? AutofillHints.newPassword : AutofillHints.password], decoration: const InputDecoration(labelText: 'Wachtwoord', prefixIcon: Icon(Icons.lock_outline))),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: busy ? null : submit, child: Padding(
              padding: const EdgeInsets.all(13),
              child: Text(busy ? 'Even geduld…' : creating ? 'Account aanmaken' : 'Inloggen'),
            )),
            TextButton(onPressed: busy ? null : () => setState(() { creating = !creating; error = null; }),
              child: Text(creating ? 'Ik heb al een account — inloggen' : 'Nieuw bij CardArena? Account aanmaken')),
            const SizedBox(height: 12),
            const Text('Beveiligde verbinding via Supabase. Je ValoTCG API-sleutel blijft op de server.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12, height: 1.4)),
          ],
        ),
      ),
    ))),
  );
}

class CollectorShell extends StatefulWidget {
  const CollectorShell({super.key});
  @override
  State<CollectorShell> createState() => _CollectorShellState();
}
class _CollectorShellState extends State<CollectorShell> {
  int index = 0;
  static const pages = [_CatalogHome(), _ScannerPage(), BindersPage(), _PortfolioPage(), _WishlistPage()];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: IndexedStack(index: index, children: pages)),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.center_focus_weak), selectedIcon: Icon(Icons.center_focus_strong), label: 'Scannen'),
        NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'Binders'),
        NavigationDestination(icon: Icon(Icons.query_stats_outlined), selectedIcon: Icon(Icons.query_stats), label: 'Waarde'),
        NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Wishlist'),
      ]),
  );
}

class _CatalogHome extends StatefulWidget {
  const _CatalogHome();
  @override
  State<_CatalogHome> createState() => _CatalogHomeState();
}
class _CatalogHomeState extends State<_CatalogHome> {
  String game = 'Pokémon', language = 'Nederlands', tab = 'Alle';
  final search = TextEditingController();
  @override
  void dispose() { search.dispose(); super.dispose(); }

  void chooseGame() => showModalBottomSheet<void>(context: context, backgroundColor: panel, showDragHandle: true,
    builder: (context) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Game', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
      const SizedBox(height: 18),
      for (final name in ['Pokémon', 'One Piece', 'Lorcana'])
        Padding(padding: const EdgeInsets.only(bottom: 10), child: ListTile(
          tileColor: game == name ? blue : panel2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          leading: const Icon(Icons.style_outlined), title: Text(name),
          trailing: game == name ? const Icon(Icons.check_circle) : null,
          onTap: () { setState(() => game = name); Navigator.pop(context); },
        )),
    ]))));

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [SliverPadding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
    sliver: SliverList(delegate: SliverChildListDelegate([
      Row(children: [
        _Pill(icon: Icons.style, label: game, onTap: chooseGame),
        const SizedBox(width: 8),
        _Pill(icon: Icons.language, label: language, onTap: () => setState(() => language = language == 'Nederlands' ? 'Engels' : 'Nederlands')),
        const Spacer(), IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border, size: 27)),
        const CircleAvatar(radius: 21, backgroundColor: blue, child: Text('C')),
      ]),
      const SizedBox(height: 28),
      Row(children: [for (final value in ['Alle', 'Kaarten', 'Sets', 'Sealed'])
        Expanded(child: InkWell(onTap: () => setState(() => tab = value), child: Column(children: [
          Text(value, style: TextStyle(color: tab == value ? const Color(0xFFF4EBD5) : muted, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14), Container(height: 4, decoration: BoxDecoration(color: tab == value ? blue : Colors.transparent, borderRadius: BorderRadius.circular(4))),
        ])))]),
      TextField(controller: search, decoration: InputDecoration(hintText: 'Zoek kaarten, sets, sealed...', hintStyle: const TextStyle(color: muted),
        prefixIcon: const Icon(Icons.search, color: muted), filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: line)))),
      const SizedBox(height: 26),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Alle sets', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        TextButton(onPressed: () => setState(() => tab = 'Sets'), child: const Text('Sets bekijken', style: TextStyle(color: Color(0xFF6D9BFF)))),
      ]),
      const SizedBox(height: 10),
      SizedBox(height: 168, child: ListView(scrollDirection: Axis.horizontal, children: const [
        _SetTile('Jouw sets', 'Setoverzicht', Color(0xFF9B704E), Icons.collections_bookmark_outlined),
        SizedBox(width: 12), _SetTile('Promokaarten', 'Speciale uitgaven', Color(0xFF7455A8), Icons.auto_awesome),
        SizedBox(width: 12), _SetTile('Uitbreidingen', 'Alle series', Color(0xFF286C91), Icons.layers_outlined),
      ])),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF192D50), Color(0xFF111B30)]), border: Border.all(color: line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('JOUW COLLECTIE', style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 11)),
          const SizedBox(height: 10), const Text('Alles op één plek.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7), Text('Beheer ${game}-kaarten, sets en speciale uitgaven in jouw eigen collectie.', style: const TextStyle(color: muted, height: 1.45)),
          const SizedBox(height: 18), const Row(children: [
            _Stat(label: 'Kaarten'), SizedBox(width: 24), _Stat(label: 'Sets'), SizedBox(width: 24), _Stat(label: 'Waarde'),
          ]),
        ])),
      const SizedBox(height: 24), const Text('Nieuwste sets', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: line)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Catalogus wordt gekoppeld', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          SizedBox(height: 6), Text('Setnamen, kaarten en afbeeldingen verschijnen zodra de Valo.Data-catalogus is gekoppeld. We tonen hier geen verzonnen sets.', style: TextStyle(color: muted, height: 1.45)),
        ])),
    ])),
  )]);

}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.onTap});
  final IconData icon; final String label; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(color: panel2, border: Border.all(color: line), borderRadius: BorderRadius.circular(14)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: gold), const SizedBox(width: 7), Text(label, style: const TextStyle(fontWeight: FontWeight.w600)), const Icon(Icons.keyboard_arrow_down, color: muted)])));
}
class _SetTile extends StatelessWidget {
  const _SetTile(this.title, this.subtitle, this.accent, this.icon);
  final String title, subtitle; final Color accent; final IconData icon;
  @override
  Widget build(BuildContext context) => Container(width: 176, padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(19), border: Border.all(color: line),
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [accent.withValues(alpha: .55), panel2, panel])),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 38), const SizedBox(height: 12), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5), Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
    ]));
}
class _Stat extends StatelessWidget {
  const _Stat({required this.label}); final String label;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('—', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(color: muted, fontSize: 12)),
  ]);
}

class _ScannerPage extends StatefulWidget {
  const _ScannerPage();
  @override
  State<_ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<_ScannerPage> {
  final _picker = ImagePicker();
  ValoGatewayClient get _valo => ValoGatewayClient();
  final _games = const {
    'Pokémon': 'pokemon',
    'One Piece': 'onepiece',
    'Lorcana': 'lorcana',
    'Yu-Gi-Oh!': 'yugioh',
    'Magic: The Gathering': 'magic',
  };
  final _languages = const {
    'Automatisch': '',
    'English': 'en',
    'Français': 'fr',
    '日本語': 'ja',
    '中文': 'zh',
    'Deutsch': 'de',
    'Español': 'es',
    'Italiano': 'it',
    'Português': 'pt',
  };
  String _game = 'pokemon';
  String _language = '';
  XFile? _photo;
  Map<String, dynamic>? _result;
  Map<String, dynamic>? _prices;
  String? _error;
  bool _busy = false;
  bool _loadingPrices = false;

  List<Map<String, dynamic>> get _candidates {
    final raw = _result?['candidates'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> _choose(ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 80, maxWidth: 1600);
      if (image == null || !mounted) return;
      final bytes = await image.length();
      if (bytes > 8 * 1024 * 1024) {
        setState(() => _error = 'Deze foto is groter dan 8 MB. Kies een kleinere foto.');
        return;
      }
      setState(() {
        _photo = image;
        _result = null;
        _prices = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Foto openen is niet gelukt: $e');
    }
  }

  Future<void> _scan() async {
    final photo = _photo;
    if (photo == null || _busy) return;
    setState(() { _busy = true; _error = null; _result = null; _prices = null; });
    try {
      final result = await _valo.scan(
        image: photo,
        game: _game,
        language: _language.isEmpty ? null : _language,
      );
      if (mounted) setState(() => _result = result);
    } on ValoGatewayException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Scannen is mislukt: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadPrices(Map<String, dynamic> candidate) async {
    final rawCard = candidate['card'];
    final card = rawCard is Map ? Map<String, dynamic>.from(rawCard) : candidate;
    final rawId = card['card_id'] ?? card['id'] ?? candidate['card_id'] ?? candidate['id'];
    final id = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
    if (id == null || id <= 0) {
      setState(() => _error = 'ValoTCG gaf geen geldig kaart-ID terug. Controleer de scanmatch.');
      return;
    }
    setState(() { _loadingPrices = true; _error = null; _prices = null; });
    try {
      final data = await _valo.prices(id);
      if (mounted) setState(() => _prices = data);
    } on ValoGatewayException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Prijzen ophalen is mislukt: $e');
    } finally {
      if (mounted) setState(() => _loadingPrices = false);
    }
  }

  String _cardText(Map<String, dynamic> candidate, String key) {
    final card = candidate['card'];
    if (card is! Map) return '—';
    final value = card[key];
    return value?.toString() ?? '—';
  }

  List<Map<String, dynamic>> get _availablePrices {
    final root = _prices;
    if (root == null) return const [];
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    final raw = data['prices'] ?? data['quotes'];
    if (raw is! List) return const [];
    return raw.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((item) => item['status'] == 'available' &&
            (item['amount'] is num || item['amount_eur'] is num))
        .toList();
  }

  String _money(Map<String, dynamic> price) {
    final useEur = price['amount_eur'] is num && price['currency']?.toString() != 'EUR';
    final amount = ((useEur ? price['amount_eur'] : price['amount']) as num).toDouble();
    final currency = useEur ? 'EUR' : (price['currency']?.toString() ?? '');
    return NumberFormat.currency(locale: 'nl_NL', name: currency, symbol: currency == 'EUR' ? '€' : currency).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final status = _result?['status']?.toString();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 28), children: [
      const Text('Scansessie', style: TextStyle(color: gold, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Text('Valo.Vision scanner', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Maak een scherpe foto van één kaart. Valo zoekt mogelijke catalogusmatches; jij bevestigt de juiste druk.', style: TextStyle(color: muted, height: 1.4)),
      const SizedBox(height: 20),
      DropdownButtonFormField<String>(
        value: _game,
        decoration: const InputDecoration(labelText: 'TCG', filled: true),
        items: _games.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
        onChanged: _busy ? null : (value) => setState(() { _game = value ?? _game; _result = null; _prices = null; }),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _language,
        decoration: const InputDecoration(labelText: 'Kaarttaal'),
        items: _languages.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
        onChanged: _busy ? null : (value) => setState(() { _language = value ?? ''; _result = null; _prices = null; }),
      ),
      const SizedBox(height: 18),
      if (_photo != null)
        ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(File(_photo!.path), height: 250, fit: BoxFit.contain))
      else
        Container(height: 190, decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: line)),
          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add_a_photo_outlined, size: 42, color: muted),
            SizedBox(height: 10), Text('Nog geen kaartfoto gekozen', style: TextStyle(color: muted)),
          ])),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _choose(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined), label: const Text('Camera'))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _choose(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Galerij'))),
      ]),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: _photo == null || _busy ? null : _scan,
        icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.center_focus_strong),
        label: Text(_busy ? 'Valo.Vision analyseert…' : 'Kaart herkennen'),
      ),
      if (_error != null) ...[
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF421F2A), borderRadius: BorderRadius.circular(14)),
          child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB8C2)))),
      ],
      if (_result != null) ...[
        const SizedBox(height: 22),
        Text('Resultaat: ${status ?? 'onbekend'}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(status == 'matched'
          ? 'Valo heeft een sterke match gevonden. Controleer de kaart en bevestig.'
          : status == 'ambiguous'
            ? 'Er zijn meerdere mogelijke matches. Kies zelf de juiste kaart.'
            : 'Geen kaart herkend. Probeer een scherpere foto zonder reflectie.',
          style: const TextStyle(color: muted, height: 1.4)),
        if (_result?['finish_confidence'] == 'low')
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Let op: controleer de afwerking/variant handmatig.', style: TextStyle(color: gold))),
        for (final candidate in _candidates)
          _CandidateTile(
            candidate: candidate,
            title: _cardText(candidate, 'name_en') == '—' ? _cardText(candidate, 'name') : _cardText(candidate, 'name_en'),
            onConfirm: _loadingPrices ? null : () => _loadPrices(candidate),
          ),
        if (_candidates.isEmpty && status == 'no_match')
          const Padding(padding: EdgeInsets.only(top: 12), child: Text('Probeer een foto met minder schittering en de volledige kaart in beeld.', style: TextStyle(color: muted))),
      ],
      if (_loadingPrices) const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
      if (_prices != null) ...[
        const SizedBox(height: 18),
        const Text('Prijsgegevens', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_availablePrices.isEmpty)
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
            child: Text(
              _prices?['prices'] is List || (_prices?['data'] is Map && (_prices!['data'] as Map)['prices'] is List)
                  ? 'ValoTCG heeft de prijsgegevens teruggegeven, maar er zijn geen actuele noteringen met een beschikbaar bedrag.'
                  : 'De prijsaanvraag is gelukt, maar ValoTCG stuurde een onverwachte prijsstructuur terug. Probeer het opnieuw of controleer later.',
              style: const TextStyle(color: muted),
            ))
        else
          ..._availablePrices.map((price) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${price['source']} · ${price['metric']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Variant: ${price['variant'] ?? 'default'} · ${price['observed_at'] ?? 'Datum onbekend'}', style: const TextStyle(color: muted, fontSize: 11)),
              ])),
              Text(_money(price), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: gold)),
            ]),
          )),
        Align(alignment: Alignment.centerLeft, child: TextButton(
          onPressed: () => launchUrl(Uri.parse('https://valotcg.com')),
          child: const Text('Data: ValoTCG ↗'),
        )),
      ],
      const SizedBox(height: 14),
      const Text('Scores zijn visuele overeenkomsten, geen betrouwbaarheidspercentages. De scanner controleert geen echtheid, conditie of grading. Foto’s worden via de beveiligde gateway verwerkt.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12, height: 1.45)),
    ]);
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({required this.candidate, required this.title, required this.onConfirm});
  final Map<String, dynamic> candidate;
  final String title;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final card = candidate['card'] is Map ? Map<String, dynamic>.from(candidate['card'] as Map) : <String, dynamic>{};
    final edition = card['edition'] is Map ? (card['edition'] as Map)['name']?.toString() : null;
    final imageUrl = card['image_url']?.toString();
    final score = candidate['score']?.toString();
    return Container(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
      child: Row(children: [
        if (imageUrl != null && imageUrl.startsWith('https://'))
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imageUrl, width: 66, height: 92, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox(width: 66, height: 92, child: Icon(Icons.style, color: muted))))
        else
          const SizedBox(width: 66, height: 92, child: Icon(Icons.style, color: muted)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text('Nr. ${card['number'] ?? '—'} · ${edition ?? 'Set onbekend'}', style: const TextStyle(color: muted, fontSize: 12)),
          Text('Taal: ${card['language'] ?? '—'} · Score: ${score ?? '—'}', style: const TextStyle(color: muted, fontSize: 11)),
          const SizedBox(height: 6),
          TextButton(
            onPressed: onConfirm,
            child: Text(onConfirm == null ? 'Prijzen ophalen…' : 'Bevestig kaart & haal prijzen op'),
          ),
        ])),
      ]));
  }
}

class _SessionChip extends StatelessWidget {
  const _SessionChip({required this.label, this.selected = false});
  final String label; final bool selected;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(color: selected ? blue : panel2, borderRadius: BorderRadius.circular(13), border: Border.all(color: line)),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)));
}
class _PortfolioPage extends StatelessWidget {
  const _PortfolioPage();
  @override
  Widget build(BuildContext context) => const _InfoPage(icon: Icons.query_stats, title: 'Collectiewaarde',
    description: 'Bekijk beschikbare Valo.Data-marktprijzen, waaronder Cardmarket EUR, per kaart, set en binder, met prijsbron en update-datum.',
    note: 'Catalogus- en prijsdata komt uitsluitend van Valo.Data binnen het ValoTCG-platform. Ontbrekende prijzen blijven onbekend, nooit € 0,00.');
}
class _WishlistPage extends StatelessWidget {
  const _WishlistPage();
  @override
  Widget build(BuildContext context) => const _InfoPage(icon: Icons.favorite_border, title: 'Wishlist',
    description: 'Bewaar kaarten die je zoekt, volg ontbrekende kaarten en organiseer jouw ruilverzameling.', note: 'Wishlist- en ruilbeheer worden nog gebouwd.');
}
class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.icon, required this.title, required this.description, required this.note});
  final IconData icon; final String title, description, note;
  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 58, color: const Color(0xFF6D9BFF)), const SizedBox(height: 20),
    Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
    const SizedBox(height: 12), Text(description, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.5)),
    const SizedBox(height: 16), Text(note, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 12, height: 1.4)),
  ])));
}
