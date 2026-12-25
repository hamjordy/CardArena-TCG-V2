import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
        await auth.signUp(email: email.text.trim(), password: password.text);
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

class _ScannerPage extends StatelessWidget {
  const _ScannerPage();
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 28), children: [
    Row(children: [
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Scansessie', style: TextStyle(color: gold, fontWeight: FontWeight.w700)),
        SizedBox(height: 4), Text('Deze sessie', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      ])),
      IconButton(onPressed: () {}, icon: const Icon(Icons.close, size: 28)),
    ]),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF17294A), Color(0xFF111C30)]), border: Border.all(color: line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: const [Expanded(child: Text('Sessiewaarde', style: TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.w700))),
          Icon(Icons.circle, color: Color(0xFF28B879), size: 10), SizedBox(width: 7), Text('Scanmodus', style: TextStyle(color: muted, fontWeight: FontWeight.w600))]),
        const SizedBox(height: 12), const Text('€ —', style: TextStyle(color: gold, fontSize: 48, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5), const Text('Nog geen kaarten gescand', style: TextStyle(color: Color(0xFFE7DEC9), fontSize: 17)),
        const Divider(height: 30, color: line),
        const Row(children: [Icon(Icons.auto_awesome, color: gold), SizedBox(width: 10), Expanded(child: Text('Nieuwe kaarten in je collectie', style: TextStyle(fontWeight: FontWeight.w700)))]),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _SessionChip(label: 'Controleren  0', selected: true),
          _SessionChip(label: 'Alles  0'),
          _SessionChip(label: 'In afwachting  0'),
        ]),
      ]),
    ),
    const SizedBox(height: 20),
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Expanded(child: Text('Foto’s van deze sessie', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))), Chip(label: Text('Lokaal'))]),
        const SizedBox(height: 12),
        Container(height: 92, width: double.infinity, decoration: BoxDecoration(color: panel2, borderRadius: BorderRadius.circular(14)),
          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.photo_library_outlined, color: muted, size: 28), SizedBox(height: 5), Text('Je scans verschijnen hier', style: TextStyle(color: muted))])),
        const SizedBox(height: 12),
        const Text('Sessiebeelden blijven lokaal op dit toestel totdat je ze bewust opslaat.', style: TextStyle(color: muted, height: 1.4)),
      ]),
    ),
    const SizedBox(height: 20),
    const Text('Scanresultaten', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
    const SizedBox(height: 10),
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: line)),
      child: const Row(children: [Icon(Icons.check_circle_outline, color: muted), SizedBox(width: 12), Expanded(child: Text('Nog geen resultaten. Start een scan om herkende kaarten hier te controleren.', style: TextStyle(color: muted, height: 1.4)))])),
    const SizedBox(height: 20),
    OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.center_focus_strong), label: const Text('Doorgaan met scannen')),
    const SizedBox(height: 8),
    OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.refresh), label: const Text('Nieuwe sessie')),
    const SizedBox(height: 12),
    const Text('Valo.Vision wordt de herkenningsengine. De camera- en beveiligde Valo.Vision API-koppeling zijn nog niet actief.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
  ]);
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
