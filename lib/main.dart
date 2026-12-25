import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const CardArenaApp());

class CardArenaApp extends StatelessWidget {
  const CardArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const violet = Color(0xFF9B72FF);
    const cyan = Color(0xFF55DDF2);
    const surface = Color(0xFF121A2B);
    final scheme = ColorScheme.fromSeed(
      seedColor: violet,
      brightness: Brightness.dark,
      surface: surface,
    );

    return MaterialApp(
      title: 'CardArena TCG',
      debugShowCheckedModeBanner: false,
      supportedLocales: const [Locale('nl'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF090D18),
        cardColor: surface,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF090D18),
          foregroundColor: Colors.white,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: violet.withValues(alpha: 0.22),
          labelTextStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: const CollectorShell(),
    );
  }
}

class CollectorShell extends StatefulWidget {
  const CollectorShell({super.key});

  @override
  State<CollectorShell> createState() => _CollectorShellState();
}

class _CollectorShellState extends State<CollectorShell> {
  int _index = 0;

  static const _pages = [
    _DashboardPage(),
    _ScannerPage(),
    _BindersPage(),
    _PortfolioPage(),
    _WishlistPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF9B72FF)),
            SizedBox(width: 10),
            Text('CardArena', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profiel en instellingen',
            onPressed: () {},
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: SafeArea(child: IndexedStack(index: _index, children: _pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.center_focus_weak), selectedIcon: Icon(Icons.center_focus_strong), label: 'Scannen'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'Binders'),
          NavigationDestination(icon: Icon(Icons.query_stats_outlined), selectedIcon: Icon(Icons.query_stats), label: 'Waarde'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Wishlist'),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const _PremiumHero(),
        const SizedBox(height: 24),
        Text('Collectieoverzicht', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const Row(children: [
          Expanded(child: _StatTile(icon: Icons.style_outlined, label: 'Kaarten', value: '—')),
          SizedBox(width: 12),
          Expanded(child: _StatTile(icon: Icons.euro, label: 'Marktwaarde', value: '—')),
        ]),
        const SizedBox(height: 12),
        const Row(children: [
          Expanded(child: _StatTile(icon: Icons.grid_view_rounded, label: 'Sets', value: '—')),
          SizedBox(width: 12),
          Expanded(child: _StatTile(icon: Icons.inventory_2_outlined, label: 'Binders', value: '—')),
        ]),
        const SizedBox(height: 24),
        Text('Jouw verzamelingen', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const _FeatureRow(icon: Icons.auto_stories, title: 'Digitale binders', subtitle: 'Organiseer kaarten in jouw eigen stijl'),
        const _FeatureRow(icon: Icons.manage_search, title: 'Ontdek kaarten en sets', subtitle: 'Doorzoek historische catalogi en printvarianten'),
        const _FeatureRow(icon: Icons.swap_horiz, title: 'Ruilen en verlanglijst', subtitle: 'Houd bij wat je zoekt en wilt ruilen'),
      ],
    );
  }
}

class _PremiumHero extends StatelessWidget {
  const _PremiumHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF30204F), Color(0xFF132D42), Color(0xFF121A2B)]),
      border: Border.all(color: const Color(0xFF9B72FF).withValues(alpha: 0.38)),
      boxShadow: [BoxShadow(color: const Color(0xFF8055E8).withValues(alpha: 0.12), blurRadius: 28, offset: const Offset(0, 12))],
    ),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('THE COLLECTOR EXPERIENCE', style: TextStyle(color: Color(0xFF55DDF2), letterSpacing: 2, fontSize: 10, fontWeight: FontWeight.w800)),
      SizedBox(height: 16),
      Text('Jouw collectie.\nPerfect georganiseerd.', style: TextStyle(fontSize: 27, height: 1.12, fontWeight: FontWeight.w800)),
      SizedBox(height: 12),
      Text('Verzamel, beheer, ontdek en volg de waarde van jouw kaarten.', style: TextStyle(color: Colors.white70, height: 1.45)),
    ]),
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: Padding(padding: const EdgeInsets.all(17), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF55DDF2), size: 21),
      const SizedBox(height: 15),
      Text(value, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
    ])),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: Container(width: 46, height: 46,
      decoration: BoxDecoration(color: const Color(0xFF9B72FF).withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, color: const Color(0xFFB99BFF))),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
    trailing: const Icon(Icons.chevron_right, color: Colors.white38),
  );
}

class _ScannerPage extends StatelessWidget {
  const _ScannerPage();
  @override
  Widget build(BuildContext context) => const _FeaturePage(
    icon: Icons.center_focus_strong, title: 'AI-kaartscanner',
    description: 'Herken kaarten met Valo.Vision. Controleer de gevonden kaart en variant voordat je deze aan een binder toevoegt.',
    footnote: 'Live providerkoppeling volgt na validatie van de API.',
  );
}

class _BindersPage extends StatelessWidget {
  const _BindersPage();
  @override
  Widget build(BuildContext context) => const _FeaturePage(
    icon: Icons.auto_stories, title: 'Mijn binders',
    description: 'Maak meerdere digitale verzamelingen met eigen covers, mappen, filters, aantallen en setvoortgang.',
    footnote: 'De lokale database en binderfunctionaliteit worden hierna gebouwd.',
  );
}

class _PortfolioPage extends StatelessWidget {
  const _PortfolioPage();
  @override
  Widget build(BuildContext context) => const _FeaturePage(
    icon: Icons.query_stats, title: 'Collectiewaarde',
    description: 'Volg Europese Cardmarket-prijzen in EUR per kaart, set en binder, met bron en datum van de prijsupdate.',
    footnote: 'Prijsdata komt uitsluitend van PokéWallet; ontbrekende prijzen blijven onbekend.',
  );
}

class _WishlistPage extends StatelessWidget {
  const _WishlistPage();
  @override
  Widget build(BuildContext context) => const _FeaturePage(
    icon: Icons.favorite_border, title: 'Wishlist',
    description: 'Bewaar kaarten die je zoekt, houd ontbrekende setkaarten bij en organiseer jouw ruilverzameling.',
    footnote: 'Wishlist- en ruilbeheer worden in een volgende bouwfase geïmplementeerd.',
  );
}

class _FeaturePage extends StatelessWidget {
  const _FeaturePage({required this.icon, required this.title, required this.description, required this.footnote});
  final IconData icon;
  final String title;
  final String description;
  final String footnote;

  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 58, color: const Color(0xFF9B72FF)),
      const SizedBox(height: 20),
      Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      Text(description, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.5)),
      const SizedBox(height: 16),
      Text(footnote, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white38, fontSize: 12)),
    ]),
  ));
}
