import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/valo_gateway_client.dart';
import 'services/collection_repository.dart';
import 'src/binders/binder_widgets.dart';
import 'widgets/card_detail_view.dart';
import 'src/psa/psa_slabs_page.dart';

const bg = Color(0xFF080D17), panel = Color(0xFF111C30), panel2 = Color(0xFF17243A);
const line = Color(0xFF344A68), blue = Color(0xFF2868FF), muted = Color(0xFF91A2B8), gold = Color(0xFFE2C36C);

const supabaseUrl = 'https://ksfndiwercwftogfeqlm.supabase.co';
const supabasePublishableKey = 'sb_publishable_euJ--wLEXFc9VnNI3H_LLw_sJa6hiCg';

Future<Map<String, dynamic>> _cardWithValoPrice(
  ValoGatewayClient valo,
  Map<String, dynamic> card,
) async {
  final rawId = card['card_id'] ?? card['valo_card_id'] ?? card['id'];
  final id = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
  if (id == null || id <= 0) return card;
  try {
    final response = await valo.prices(id);
    final data = response['data'] is Map
        ? Map<String, dynamic>.from(response['data'] as Map)
        : response;
    final rawQuotes = data['prices'] ?? data['quotes'];
    if (rawQuotes is! List) return card;
    final quotes = rawQuotes.whereType<Map>()
        .map((quote) => Map<String, dynamic>.from(quote))
        .where((quote) => quote['status'] == 'available')
        .where((quote) => quote['currency'] == 'EUR' || quote['amount_eur'] is num)
        .where((quote) => quote['amount'] is num || quote['amount_eur'] is num)
        .toList();
    if (quotes.isEmpty) return card;
    int score(Map<String, dynamic> quote) {
      final source = quote['source']?.toString().toLowerCase();
      final metric = quote['metric']?.toString().toLowerCase();
      final sourceScore = source == 'cardmarket' ? 0 : 10;
      final metricScore = switch (metric) {
        'trend' => 0,
        'avg_30d' => 1,
        'market' => 2,
        'low' => 3,
        _ => 5,
      };
      return sourceScore + metricScore;
    }
    quotes.sort((a, b) => score(a).compareTo(score(b)));
    final chosen = quotes.first;
    // Valo may provide an explicit EUR conversion even when the quote's
    // native amount is absent. Prefer the native amount for EUR quotes, but
    // fall back to amount_eur rather than silently dropping a valid price.
    final amount = chosen['currency'] == 'EUR' && chosen['amount'] is num
        ? chosen['amount']
        : chosen['amount_eur'];
    if (amount is! num) return card;
    return {
      ...card,
      'price_eur': amount.toDouble(),
      'price_source': chosen['source']?.toString(),
      'price_metric': chosen['metric']?.toString(),
      'price_observed_at': chosen['observed_at']?.toString(),
    };
  } catch (_) {
    return card;
  }
}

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
    home: const _BrandSplash(),
  );
}



class _BrandSplash extends StatefulWidget {
  const _BrandSplash({super.key});
  @override
  State<_BrandSplash> createState() => _BrandSplashState();
}

class _BrandSplashState extends State<_BrandSplash> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2600), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            pageBuilder: (_, __, ___) => const _AuthGate(),
            transitionDuration: const Duration(milliseconds: 650),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
              child: child,
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF030817),
    body: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.15),
              radius: 0.95,
              colors: [const Color(0xFF123B78).withValues(alpha: .72), const Color(0xFF030817), const Color(0xFF01040C)],
              stops: const [0, .62, 1],
            ),
          ),
        ),
        Positioned(
          top: 0, left: 0, right: 0, height: 190,
          child: IgnorePointer(child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [const Color(0xFF2388FF).withValues(alpha: .22), Colors.transparent],
              ),
            ),
          )),
        ),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .78, end: 1),
            duration: const Duration(milliseconds: 1500),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(34),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF2D83FF).withValues(alpha: .28), blurRadius: 70, spreadRadius: 8),
                      BoxShadow(color: gold.withValues(alpha: .12), blurRadius: 28, spreadRadius: 2),
                    ],
                  ),
                  child: Image.asset('assets/cardarena_logo.png', width: 310, height: 310, fit: BoxFit.contain),
                ),
                const SizedBox(height: 22),
                const Text('THE COLLECTOR ARENA', style: TextStyle(
                  color: Color(0xFFFFD978), fontSize: 12, letterSpacing: 4.2, fontWeight: FontWeight.w800,
                )),
                const SizedBox(height: 24),
                SizedBox(width: 92, child: LinearProgressIndicator(
                  minHeight: 2, backgroundColor: Colors.white12, color: gold,
                )),
              ],
            ),
          ),
        ),
        const Positioned(
          bottom: 34, left: 0, right: 0,
          child: Text('CARDARENA TCG', textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8DA8D0), letterSpacing: 3, fontSize: 10, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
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
  bool confirmationPending = false;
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
        if (mounted) {
          setState(() {
            confirmationPending = true;
            error = 'Account aangemaakt. Controleer je inbox en spammap om je e-mailadres te bevestigen.';
          });
        }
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

  Future<void> resendConfirmation() async {
    final address = email.text.trim();
    if (address.isEmpty) {
      setState(() => error = 'Vul eerst het e-mailadres in waarmee je het account hebt aangemaakt.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await Supabase.instance.client.auth.resend(
        type: OtpType.signup,
        email: address,
        emailRedirectTo: 'com.cardarena.tcg://login-callback',
      );
      if (mounted) {
        setState(() {
          confirmationPending = true;
          error = 'Als dit account nog niet bevestigd is, is een nieuwe bevestigingsmail aangevraagd. Controleer ook je spammap.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Opnieuw versturen is niet gelukt. Controleer je verbinding en probeer later opnieuw.');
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
            Image.asset('assets/cardarena_logo.png', height: 190, fit: BoxFit.contain),
            const SizedBox(height: 18),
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
            if (creating) ...[
              TextButton(
                onPressed: busy ? null : resendConfirmation,
                child: const Text('Bevestigingsmail opnieuw versturen'),
              ),
              if (confirmationPending)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Je kunt hier opnieuw een bevestigingsmail aanvragen. Wacht bij voorkeur minstens 60 seconden tussen aanvragen.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                  ),
                ),
            ],
            TextButton(onPressed: busy ? null : () => setState(() {
              creating = !creating;
              confirmationPending = false;
              error = null;
            }),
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
  static const pages = [_CatalogHome(), _ScannerPage(), BindersPage(), PsaSlabsPage(), _PortfolioPage(), _WishlistPage()];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: bg,
      titleSpacing: 16,
      title: Row(mainAxisSize: MainAxisSize.min, children: [
        Image.asset('assets/cardarena_logo.png', width: 38, height: 38, fit: BoxFit.contain),
        const SizedBox(width: 10),
        const Text('CARDARENA TCG', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: gold)),
      ]),
    ),
    body: SafeArea(child: IndexedStack(index: index, children: pages)),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.center_focus_weak), selectedIcon: Icon(Icons.center_focus_strong), label: 'Scannen'),
        NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'Binders'),
        NavigationDestination(icon: Icon(Icons.workspace_premium_outlined), selectedIcon: Icon(Icons.workspace_premium), label: 'PSA'),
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
  String game = 'Pokémon', language = 'Alle talen', tab = 'Alle';
  final search = TextEditingController();
  final _valo = ValoGatewayClient();
  final _collection = CollectionRepository();
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _supportedGames = [];
  bool _gamesBusy = false;
  String? _gamesError;
  bool _searchBusy = false;
  bool _loadingMore = false;
  String? _searchError;
  String? _nextCursor;
  bool _hasSearched = false;
  String _setFilter = 'Alle sets';
  String _languageFilter = 'Alle talen';
  List<Map<String, dynamic>> _editions = [];
  List<Map<String, dynamic>> _ownedCards = [];
  bool _editionsBusy = false;
  String? _editionsError;
  String _editionSearch = '';
  String _editionSort = 'Naam A-Z';

  static const _fallbackGameIds = {
    'Pokémon': 'pokemon',
    'One Piece': 'onepiece',
    'Lorcana': 'lorcana',
    'Yu-Gi-Oh!': 'yugioh',
    'Magic: The Gathering': 'magic',
  };

  @override
  void initState() {
    super.initState();
    _loadSupportedGames();
    _loadEditions();
  }

  String _gameSlugForName(String name) {
    for (final item in _supportedGames) {
      if ((item['name'] ?? '').toString() == name) {
        return (item['slug'] ?? '').toString();
      }
    }
    return _fallbackGameIds[name] ?? 'pokemon';
  }

  Future<void> _loadSupportedGames() async {
    if (mounted) setState(() { _gamesBusy = true; _gamesError = null; });
    try {
      final games = await _valo.games();
      final valid = games.where((item) =>
        item['slug'] is String && (item['slug'] as String).isNotEmpty &&
        item['name'] is String && (item['name'] as String).isNotEmpty
      ).toList();
      if (valid.isEmpty) throw const ValoGatewayException('Valo.Data heeft geen ondersteunde TCG’s teruggegeven.');
      if (!mounted) return;
      setState(() {
        _supportedGames = valid;
        if (!valid.any((item) => item['name'] == game)) {
          game = (valid.first['name'] ?? 'Pokémon').toString();
        }
      });
      await _loadEditions();
    } catch (error) {
      if (mounted) setState(() => _gamesError = 'TCG-lijst kon niet worden vernieuwd. De laatst bekende keuzes blijven beschikbaar.');
    } finally {
      if (mounted) setState(() => _gamesBusy = false);
    }
  }

  Future<void> _loadEditions() async {
    if (mounted) setState(() { _editionsBusy = true; _editionsError = null; });
    try {
      final results = await Future.wait([
        _valo.editions(game: _gameSlugForName(game)),
        _collection.getCards(),
      ]);
      final rows = results[0] as List<Map<String, dynamic>>;
      final owned = results[1] as List<Map<String, dynamic>>;
      rows.sort((a, b) => (a['name'] ?? '').toString().toLowerCase()
          .compareTo((b['name'] ?? '').toString().toLowerCase()));
      if (mounted) setState(() { _editions = rows; _ownedCards = owned; });
    } on ValoGatewayException catch (error) {
      if (mounted) setState(() { _editions = []; _editionsError = error.message; });
    } catch (error) {
      if (mounted) setState(() { _editions = []; _editionsError = 'Sets laden mislukt: $error'; });
    } finally {
      if (mounted) setState(() => _editionsBusy = false);
    }
  }

  int _ownedCountForEdition(String editionName) {
    // Set completion counts distinct owned printings, not duplicate copies.
    return _ownedCards.where((card) =>
      (card['game'] ?? '').toString() == game &&
      (card['set_name'] ?? '').toString().trim().toLowerCase() == editionName.trim().toLowerCase()
    ).map((card) => (card['valo_card_id'] ?? '').toString())
      .where((id) => id.isNotEmpty).toSet().length;
  }

  String _catalogSetName(Map<String, dynamic> item) {
    final raw = item['edition'] ?? item['set'] ?? item['set_name'];
    if (raw is Map) return (raw['name'] ?? raw['title'] ?? '').toString().trim();
    return (raw ?? '').toString().trim();
  }

  String _catalogLanguage(Map<String, dynamic> item) =>
      (item['language'] ?? item['lang'] ?? item['locale'] ?? '').toString().trim();

  // Valo.Data accepts these printed-language filters. Japanese card names are
  // not documented as free-text search terms: search by card number or its
  // English/French name, then select 日本語 to find Japanese printings.
  static const _catalogLanguages = <String, String?>{
    'Alle talen': null,
    'English': 'en',
    'Français': 'fr',
    '日本語': 'ja',
    '中文': 'zh',
    'Deutsch': 'de',
    'Español': 'es',
    'Italiano': 'it',
    'Português': 'pt',
  };
  String? get _providerCatalogLanguage => _catalogLanguages[language];

  void _chooseCatalogLanguage() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text('Zoektaal van de kaart', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            for (final option in _catalogLanguages.keys)
              ListTile(
                title: Text(option),
                trailing: language == option ? const Icon(Icons.check_circle, color: gold) : null,
                onTap: () {
                  setState(() => language = option);
                  Navigator.pop(sheetContext);
                  if (_hasSearched) _searchCatalog();
                },
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Text('Tip: Valo zoekt kaartnamen op basis van Engelse of Franse namen en kaartnummers. Kies 日本語 om Japanse kaartuitgaven te filteren.', style: TextStyle(color: muted, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _searchCatalog() async {
    final query = search.text.trim();
    if (query.length < 2) {
      setState(() { _searchError = 'Typ minimaal 2 tekens om te zoeken.'; _hasSearched = false; });
      return;
    }
    setState(() {
      _searchBusy = true;
      _searchError = null;
      _hasSearched = true;
      _nextCursor = null;
      _searchResults = [];
      _setFilter = 'Alle sets';
      _languageFilter = 'Alle talen';
    });
    try {
      final response = await _valo.searchCards(
        game: _gameSlugForName(game),
        query: query,
        language: _providerCatalogLanguage,
        pageSize: 100,
      );
      final raw = response['items'] ?? response['cards'] ?? response['results'];
      final rows = raw is List
          ? raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
          : <Map<String, dynamic>>[];
      if (mounted) {
        setState(() {
          _searchResults = rows;
          _nextCursor = response['next_cursor']?.toString();
          if (_nextCursor?.isEmpty == true) _nextCursor = null;
        });
      }
    } on ValoGatewayException catch (error) {
      if (mounted) setState(() { _searchError = error.message; _searchResults = []; _nextCursor = null; });
    } catch (error) {
      if (mounted) setState(() { _searchError = 'Zoeken is mislukt: $error'; _searchResults = []; _nextCursor = null; });
    } finally {
      if (mounted) setState(() => _searchBusy = false);
    }
  }

  Future<void> _loadMoreCatalog() async {
    final cursor = _nextCursor;
    if (cursor == null || cursor.isEmpty || _loadingMore || _searchBusy) return;
    setState(() { _loadingMore = true; _searchError = null; });
    try {
      final response = await _valo.searchCards(
        game: _gameSlugForName(game),
        query: search.text.trim(),
        language: _providerCatalogLanguage,
        pageSize: 100,
        cursor: cursor,
      );
      final raw = response['items'] ?? response['cards'] ?? response['results'];
      final rows = raw is List
          ? raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
          : <Map<String, dynamic>>[];
      if (mounted) {
        final knownIds = _searchResults
            .map((item) => (item['card_id'] ?? item['id']).toString())
            .toSet();
        setState(() {
          _searchResults = [
            ..._searchResults,
            ...rows.where((item) =>
                !knownIds.contains((item['card_id'] ?? item['id']).toString())),
          ];
          _nextCursor = response['next_cursor']?.toString();
          if (_nextCursor?.isEmpty == true) _nextCursor = null;
        });
      }
    } on ValoGatewayException catch (error) {
      if (mounted) setState(() => _searchError = error.message);
    } catch (error) {
      if (mounted) setState(() => _searchError = 'Meer resultaten laden mislukt: $error');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _addCatalogCardToWishlist(Map<String, dynamic> item) async {
    final rawId = item['card_id'] ?? item['id'];
    final id = rawId?.toString();
    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deze cataloguskaart heeft geen geldig Valo-kaart-ID.')));
      return;
    }
    final rawImage = item['image_url'] ?? item['image'] ?? item['image_small'];
    final imageUrl = rawImage is String && rawImage.startsWith('http') ? rawImage : null;
    final rawSet = item['edition'] ?? item['set'] ?? item['set_name'];
    final setName = rawSet is Map ? (rawSet['name'] ?? rawSet['title'])?.toString() : rawSet?.toString();
    final rawNumber = item['number'] ?? item['card_number'] ?? item['collector_number'];
    try {
      final added = await _collection.addToWishlist(
        valoCardId: id,
        game: game,
        name: (item['name'] ?? item['title'] ?? 'Onbekende kaart').toString(),
        setName: setName,
        cardNumber: rawNumber?.toString(),
        language: (item['language'] ?? '').toString().isEmpty ? null : item['language'].toString(),
        imageUrl: imageUrl,
        cardData: item,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(added
              ? 'Kaart toegevoegd aan je wishlist.'
              : 'Deze kaart staat al op je wishlist.'),
        ));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Toevoegen aan wishlist mislukt: $error')));
    }
  }

  Future<void> _addCatalogCard(Map<String, dynamic> item) async {
    final pricedItem = await _cardWithValoPrice(_valo, item);
    final rawId = pricedItem['card_id'] ?? pricedItem['id'];
    final id = rawId?.toString();
    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deze cataloguskaart heeft geen geldig Valo-kaart-ID.')));
      return;
    }
    final rawImage = pricedItem['image_url'] ?? pricedItem['image'] ?? pricedItem['image_small'];
    final imageUrl = rawImage is String && rawImage.startsWith('http') ? rawImage : null;
    final rawSet = pricedItem['edition'] ?? pricedItem['set'] ?? pricedItem['set_name'];
    final setName = rawSet is Map ? (rawSet['name'] ?? rawSet['title'])?.toString() : rawSet?.toString();
    final rawNumber = pricedItem['number'] ?? pricedItem['card_number'] ?? pricedItem['collector_number'];
    try {
      await _collection.addCard(
        valoCardId: id,
        game: game,
        name: (pricedItem['name'] ?? pricedItem['title'] ?? 'Onbekende kaart').toString(),
        setName: setName,
        cardNumber: rawNumber?.toString(),
        language: (pricedItem['language'] ?? '').toString().isEmpty ? null : pricedItem['language'].toString(),
        variant: (pricedItem['variant'] ?? pricedItem['finish'] ?? '').toString().isEmpty ? null : (pricedItem['variant'] ?? pricedItem['finish']).toString(),
        imageUrl: imageUrl,
        priceEur: (pricedItem['price_eur'] as num?)?.toDouble(),
        priceSource: pricedItem['price_source']?.toString(),
        priceObservedAt: pricedItem['price_observed_at']?.toString(),
        cardData: pricedItem,
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kaart toegevoegd aan je collectie.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Toevoegen mislukt: $error')));
    }
  }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  void chooseGame() {
    final gameSearch = TextEditingController();
    showModalBottomSheet<void>(
      context: context, backgroundColor: panel, showDragHandle: true, isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refreshSheet) {
        final sourceGames = _supportedGames.isEmpty
            ? _fallbackGameIds.keys.map((name) => {'name': name}).toList()
            : _supportedGames;
        final options = sourceGames
            .map((item) => (item['name'] ?? '').toString())
            .where((name) => name.toLowerCase().contains(gameSearch.text.trim().toLowerCase()))
            .toList();
        return SafeArea(child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_gamesBusy) const LinearProgressIndicator(),
            if (_gamesError != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_gamesError!, style: const TextStyle(color: muted, fontSize: 12))),
            const Text('Zoek een game', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: gameSearch, onChanged: (_) => refreshSheet(() {}),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Pokémon, One Piece, Magic…')),
            const SizedBox(height: 12),
            for (final name in options) ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.style_outlined),
              title: Text(name),
              trailing: game == name ? const Icon(Icons.check_circle, color: gold) : null,
              onTap: () {
                setState(() {
                  game = name;
                  _searchResults = [];
                  _nextCursor = null;
                  _hasSearched = false;
                });
                Navigator.pop(sheetContext);
                _loadEditions();
              },
            ),
            if (options.isEmpty) const Text('Geen game gevonden.', style: TextStyle(color: muted)),
          ]),
        ));
      }),
    ).whenComplete(gameSearch.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final editionQuery = _editionSearch.trim().toLowerCase();
    final visibleEditions = _editions.where((edition) {
      final name = (edition['name'] ?? edition['title'] ?? '').toString().toLowerCase();
      return editionQuery.isEmpty || name.contains(editionQuery);
    }).toList();
    visibleEditions.sort((a, b) {
      final nameA = (a['name'] ?? a['title'] ?? '').toString();
      final nameB = (b['name'] ?? b['title'] ?? '').toString();
      final countA = (a['card_count'] as num?)?.toInt();
      final countB = (b['card_count'] as num?)?.toInt();
      final progressA = countA != null && countA > 0 ? _ownedCountForEdition(nameA) / countA : -1.0;
      final progressB = countB != null && countB > 0 ? _ownedCountForEdition(nameB) / countB : -1.0;
      if (_editionSort == 'Voortgang hoog-laag') return progressB.compareTo(progressA);
      if (_editionSort == 'Nieuwste eerst') {
        final dateA = DateTime.tryParse((a['release_date'] ?? a['released_at'] ?? '').toString());
        final dateB = DateTime.tryParse((b['release_date'] ?? b['released_at'] ?? '').toString());
        if (dateA == null) return dateB == null ? nameA.compareTo(nameB) : 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      }
      return nameA.toLowerCase().compareTo(nameB.toLowerCase());
    });
    final availableSets = _searchResults.map(_catalogSetName).where((v) => v.isNotEmpty).toSet().toList()..sort();
    final availableLanguages = _searchResults.map(_catalogLanguage).where((v) => v.isNotEmpty).toSet().toList()..sort();
    final filteredResults = _searchResults.where((item) {
      final setMatches = _setFilter == 'Alle sets' || _catalogSetName(item) == _setFilter;
      final languageMatches = _languageFilter == 'Alle talen' || _catalogLanguage(item) == _languageFilter;
      return setMatches && languageMatches;
    }).toList();
    return CustomScrollView(slivers: [SliverPadding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
    sliver: SliverList(delegate: SliverChildListDelegate([
      Row(children: [
        _Pill(icon: Icons.style, label: game, onTap: chooseGame),
        const SizedBox(width: 8),
        _Pill(
          icon: Icons.language,
          label: language,
          onTap: _chooseCatalogLanguage,
        ),
        const Spacer(), IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border, size: 27)),
        const CircleAvatar(radius: 21, backgroundColor: blue, child: Text('C')),
      ]),
      const SizedBox(height: 28),
      Row(children: [for (final value in ['Alle', 'Kaarten', 'Sets', 'Sealed'])
        Expanded(child: InkWell(onTap: () => setState(() => tab = value), child: Column(children: [
          Text(value, style: TextStyle(color: tab == value ? const Color(0xFFF4EBD5) : muted, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14), Container(height: 4, decoration: BoxDecoration(color: tab == value ? blue : Colors.transparent, borderRadius: BorderRadius.circular(4))),
        ])))]),
      Row(children: [
        Expanded(child: TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchCatalog(),
          decoration: InputDecoration(hintText: 'Zoek kaartnaam of kaartnummer…', hintStyle: const TextStyle(color: muted),
            prefixIcon: const Icon(Icons.search, color: muted), filled: true, fillColor: panel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: line)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: line))),
        )),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: _searchBusy ? null : _searchCatalog,
          icon: _searchBusy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search),
          tooltip: 'Zoeken'),
      ]),
      if (tab == 'Sets') ...[
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(child: Text('Setbibliotheek', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          IconButton(onPressed: _editionsBusy ? null : _loadEditions, icon: const Icon(Icons.refresh), tooltip: 'Sets vernieuwen'),
        ]),
        Text('Setgegevens uit Valo.Data voor $game.', style: const TextStyle(color: muted)),
        const SizedBox(height: 10),
        if (_editionsBusy) const LinearProgressIndicator(),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Zoek een set…', isDense: true),
          onChanged: (value) => setState(() => _editionSearch = value),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _editionSort,
          decoration: const InputDecoration(labelText: 'Sets sorteren op', isDense: true),
          items: const ['Naam A-Z', 'Nieuwste eerst', 'Voortgang hoog-laag']
              .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
          onChanged: (value) => setState(() => _editionSort = value ?? 'Naam A-Z'),
        ),
        if (_editionsError != null) Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(_editionsError!, style: const TextStyle(color: Colors.redAccent)),
        ),
        if (!_editionsBusy && _editions.isEmpty && _editionsError == null)
          const Text('Valo.Data heeft nog geen sets voor deze game teruggegeven.', style: TextStyle(color: muted)),
        if (visibleEditions.isEmpty && _editions.isNotEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('Geen sets gevonden met deze zoekterm.', style: TextStyle(color: muted))),
        ...visibleEditions.map((edition) {
          final name = (edition['name'] ?? edition['title'] ?? 'Onbekende set').toString();
          final count = (edition['card_count'] as num?)?.toInt();
          final release = (edition['release_date'] ?? edition['released_at'] ?? '').toString();
          final owned = _ownedCountForEdition(name);
          final progress = count != null && count > 0 ? (owned / count).clamp(0.0, 1.0) : 0.0;
          return Card(
            color: panel,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.collections_bookmark_outlined, color: gold),
                  const SizedBox(width: 10),
                  Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
                  if (count != null) Text('$owned/$count', style: const TextStyle(color: muted)),
                ]),
                if (release.isNotEmpty) Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text('Uitgebracht: $release', style: const TextStyle(color: muted, fontSize: 12)),
                ),
                if (count != null && count > 0) ...[
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: progress, minHeight: 7),
                  ),
                  const SizedBox(height: 4),
                  Text('${(progress * 100).round()}% verzameld', style: const TextStyle(color: muted, fontSize: 12)),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Kaartaantal niet beschikbaar bij Valo.Data.', style: TextStyle(color: muted, fontSize: 12)),
                  ),
              ]),
            ),
          );
        }),
      ],
      if (_searchError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_searchError!, style: const TextStyle(color: Colors.redAccent))),
      if (_hasSearched && !_searchBusy && _searchError == null) ...[
        const SizedBox(height: 12),
        Text('${filteredResults.length} van ${_searchResults.length} resultaten voor "${search.text.trim()}"', style: const TextStyle(color: muted)),
        if (availableSets.isNotEmpty || availableLanguages.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(children: [
            if (availableSets.isNotEmpty) Expanded(child: DropdownButtonFormField<String>(
              value: availableSets.contains(_setFilter) ? _setFilter : 'Alle sets',
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Set', isDense: true, filled: true, fillColor: panel),
              items: ['Alle sets', ...availableSets].map((value) => DropdownMenuItem(value: value, child: Text(value, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (value) => setState(() => _setFilter = value ?? 'Alle sets'),
            )),
            if (availableSets.isNotEmpty && availableLanguages.isNotEmpty) const SizedBox(width: 10),
            if (availableLanguages.isNotEmpty) Expanded(child: DropdownButtonFormField<String>(
              value: availableLanguages.contains(_languageFilter) ? _languageFilter : 'Alle talen',
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Taal', isDense: true, filled: true, fillColor: panel),
              items: ['Alle talen', ...availableLanguages].map((value) => DropdownMenuItem(value: value, child: Text(value, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (value) => setState(() => _languageFilter = value ?? 'Alle talen'),
            )),
          ]),
        ],
        if (filteredResults.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_searchResults.isEmpty ? 'Geen kaarten gevonden. Probeer een andere zoekterm of game.' : 'Geen kaarten binnen deze set- en taalselectie.', style: const TextStyle(color: muted))),
        ...filteredResults.map((item) {
          final rawImage = item['image_url'] ?? item['image'] ?? item['image_small'];
          final imageUrl = rawImage is String && rawImage.startsWith('http') ? rawImage : null;
          final rawSet = item['edition'] ?? item['set'] ?? item['set_name'];
          final setName = rawSet is Map ? (rawSet['name'] ?? rawSet['title'])?.toString() : rawSet?.toString();
          final number = item['number'] ?? item['card_number'] ?? item['collector_number'];
          return Card(color: panel, child: ListTile(
            leading: imageUrl == null ? const Icon(Icons.style, color: gold) : Image.network(imageUrl, width: 48, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.style, color: gold)),
            title: Text((item['name'] ?? item['title'] ?? 'Onbekende kaart').toString()),
            subtitle: Text([if (setName != null && setName.isNotEmpty) setName, if (number != null) '#${number}'].join(' · '), style: const TextStyle(color: muted)),
            onTap: () async {
              final priced = await _cardWithValoPrice(_valo, item);
              if (!mounted) return;
              await CardDetailView.show(context, priced, game: game);
            },
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                onPressed: () => _addCatalogCardToWishlist(item),
                icon: const Icon(Icons.favorite_border, color: gold),
                tooltip: 'Toevoegen aan wishlist',
              ),
              IconButton(
                onPressed: () => _addCatalogCard(item),
                icon: const Icon(Icons.add_circle_outline, color: gold),
                tooltip: 'Toevoegen aan collectie',
              ),
            ]),
          ));
        }),
        if (_nextCursor != null) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            onPressed: _loadingMore ? null : _loadMoreCatalog,
            icon: _loadingMore
                ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.expand_more),
            label: Text(_loadingMore ? 'Resultaten laden…' : 'Meer resultaten laden'),
          ),
        ),
      ],
      if (_searchError != null && _hasSearched) Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(_searchError!, style: const TextStyle(color: Colors.redAccent)),
      ),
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
  // Valo.Vision language coverage differs by TCG. Keep the picker honest:
  // unsupported language/game combinations must not be sent to the scanner.
  final _languagesByGame = const {
    'pokemon': {
      'Automatisch': '', 'English': 'en', 'Français': 'fr', '日本語': 'ja',
      '中文': 'zh', 'Deutsch': 'de', 'Español': 'es', 'Italiano': 'it',
    },
    'onepiece': {
      'Automatisch': '', 'English': 'en', 'Français': 'fr', '日本語': 'ja',
    },
    'lorcana': {
      'Automatisch': '', 'English': 'en', 'Français': 'fr',
    },
    'yugioh': {
      'Automatisch': '', 'English': 'en', 'Français': 'fr', '日本語': 'ja',
    },
    'magic': {
      'Automatisch': '', 'English': 'en', 'Français': 'fr',
    },
  };
  Map<String, String> get _availableLanguages =>
      _languagesByGame[_game] ?? const {'Automatisch': ''};
  String _game = 'pokemon';
  String _language = '';
  XFile? _photo;
  Map<String, dynamic>? _result;
  Map<String, dynamic>? _prices;
  String? _error;
  bool _busy = false;
  bool _loadingPrices = false;
  bool _savingCard = false;
  bool _savingWishlist = false;
  Map<String, dynamic>? _selectedCandidate;
  final _collection = CollectionRepository();

  List<Map<String, dynamic>> get _candidates {
    final raw = _result?['candidates'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> _choose(ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 92, maxWidth: 2400);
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
        // Automatic mode lets Valo.Vision identify the printed language.
        // An explicit Japanese selection is sent only when the user chooses it.
        language: _language.isEmpty ? null : _language,
      );
      if (mounted) setState(() => _result = result);
      if (mounted && result['status'] == 'no_match') {
        setState(() => _error = _language == 'ja'
            ? 'Geen Japanse kaartmatch. Controleer of de volledige kaart scherp en zonder schittering op de foto staat. Probeer eventueel Automatisch bij Kaarttaal.'
            : 'Geen kaartmatch. Maak een scherpe foto van de volledige kaart of kies Automatisch bij Kaarttaal.');
      }
    } on ValoGatewayException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Scannen is mislukt: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCandidateDetails(Map<String, dynamic> candidate) async {
    final rawCard = candidate['card'];
    final card = rawCard is Map
        ? Map<String, dynamic>.from(rawCard)
        : Map<String, dynamic>.from(candidate);
    final priced = await _cardWithValoPrice(_valo, card);
    if (!mounted) return;
    await CardDetailView.show(context, priced, game: _games[_game] ?? _game);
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
    setState(() { _loadingPrices = true; _error = null; _prices = null; _selectedCandidate = candidate; });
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

  String? _metadataText(List<dynamic> values) {
    dynamic decode(dynamic value) {
      if (value is String) {
        final text = value.trim();
        if ((text.startsWith('{') && text.endsWith('}')) ||
            (text.startsWith('[') && text.endsWith(']'))) {
          try { return jsonDecode(text); } catch (_) {}
        }
      }
      return value;
    }

    String? extract(dynamic value, [int depth = 0]) {
      if (value == null || depth > 7) return null;
      value = decode(value);
      if (value is Map) {
        for (final key in const ['name', 'label', 'value', 'code', 'title']) {
          final candidate = value[key];
          if (candidate != null && candidate is! Map && candidate is! List &&
              candidate.toString().trim().isNotEmpty) {
            return candidate.toString().trim();
          }
        }
        // Check common metadata keys before recursively walking Valo envelopes.
        for (final key in const [
          'set_name', 'edition', 'edition_name', 'set', 'expansion',
          'card_number', 'number', 'collector_number', 'collectorNumber',
          'language', 'lang', 'locale', 'variant', 'finish', 'printing',
          'rarity_variant',
        ]) {
          if (value.containsKey(key)) {
            final found = extract(value[key], depth + 1);
            if (found != null) return found;
          }
        }
        for (final nested in value.values) {
          final found = extract(nested, depth + 1);
          if (found != null) return found;
        }
      } else if (value is List) {
        for (final nested in value) {
          final found = extract(nested, depth + 1);
          if (found != null) return found;
        }
      } else if (value is String || value is num) {
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
      return null;
    }

    for (final value in values) {
      final found = extract(value);
      if (found != null) return found;
    }
    return null;
  }

  Future<void> _saveSelectedCard() async {
    final candidate = _selectedCandidate;
    if (candidate == null || _savingCard) return;
    final rawCard = candidate['card'];
    final card = rawCard is Map ? Map<String, dynamic>.from(rawCard) : candidate;
    final rawId = card['card_id'] ?? card['id'] ?? candidate['card_id'] ?? candidate['id'];
    final id = rawId?.toString();
    if (id == null || id.isEmpty) {
      setState(() => _error = 'Deze Valo-match heeft geen kaart-ID en kan niet worden opgeslagen.');
      return;
    }
    final edition = _metadataText([
      card['edition'], card['edition_name'], card['set_name'], card['set'], card['expansion'],
      candidate['edition'], candidate['edition_name'], candidate['set_name'], candidate['set'], candidate['expansion'],
      candidate['metadata'], candidate['data'], candidate,
    ]);
    final cardNumber = _metadataText([
      card['number'], card['card_number'], card['collector_number'], card['collectorNumber'],
      candidate['number'], candidate['card_number'], candidate['collector_number'],
      candidate['metadata'], candidate['data'], candidate,
    ]);
    final language = _metadataText([
      card['language'], card['lang'], card['locale'],
      candidate['language'], candidate['lang'], candidate['locale'],
      candidate['metadata'], candidate['data'], candidate,
    ]) ?? (_language.isEmpty ? null : _language);
    final variant = _metadataText([
      card['finish'], card['variant'], card['printing'], card['rarity_variant'],
      candidate['finish'], candidate['variant'], candidate['printing'], candidate['rarity_variant'],
      candidate['metadata'], candidate['data'], candidate,
    ]);
    final name = (card['name_en'] ?? card['name'] ?? candidate['name_en'] ?? candidate['name'] ?? 'Onbekende kaart').toString();
    final prices = _availablePrices;
    Map<String, dynamic>? chosenPrice;
    for (final price in prices) {
      if (price['source']?.toString().toLowerCase().contains('cardmarket') == true &&
          (price['currency']?.toString() == 'EUR' || price['amount_eur'] is num)) {
        chosenPrice = price;
        break;
      }
    }
    chosenPrice ??= prices.isEmpty ? null : prices.first;
    double? amount;
    if (chosenPrice != null) {
      final useEur = chosenPrice['amount_eur'] is num &&
          chosenPrice['currency']?.toString() != 'EUR';
      final rawAmount = useEur ? chosenPrice['amount_eur'] : chosenPrice['amount'];
      if (rawAmount is num) amount = rawAmount.toDouble();
    }
    setState(() { _savingCard = true; _error = null; });
    try {
      await _collection.addCard(
        valoCardId: id,
        game: _game,
        name: name,
        setName: edition,
        cardNumber: cardNumber,
        language: language,
        variant: variant,
        imageUrl: card['image_url']?.toString(),
        priceEur: amount,
        priceSource: chosenPrice?['source']?.toString(),
        priceObservedAt: chosenPrice?['observed_at']?.toString(),
        cardData: {'candidate': candidate, 'prices': _prices ?? <String, dynamic>{}},
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name is opgeslagen in je collectie.')));
    } catch (e) {
      if (mounted) setState(() => _error = 'Opslaan is niet gelukt: $e');
    } finally {
      if (mounted) setState(() => _savingCard = false);
    }
  }

  Future<void> _saveSelectedToWishlist() async {
    final candidate = _selectedCandidate;
    if (candidate == null || _savingWishlist) return;
    final rawCard = candidate['card'];
    final card = rawCard is Map ? Map<String, dynamic>.from(rawCard) : candidate;
    final rawId = card['card_id'] ?? card['id'] ?? candidate['card_id'] ?? candidate['id'];
    final id = rawId?.toString();
    if (id == null || id.isEmpty) {
      setState(() => _error = 'Deze Valo-match heeft geen kaart-ID en kan niet op de wishlist.');
      return;
    }
    final rawEdition = card['edition'];
    final edition = rawEdition is Map ? rawEdition['name']?.toString() : rawEdition?.toString();
    final name = (card['name_en'] ?? card['name'] ?? 'Onbekende kaart').toString();
    setState(() { _savingWishlist = true; _error = null; });
    try {
      await _collection.addToWishlist(
        valoCardId: id,
        game: _game,
        name: name,
        setName: edition,
        cardNumber: card['number']?.toString(),
        language: card['language']?.toString() ?? (_language.isEmpty ? null : _language),
        imageUrl: card['image_url']?.toString(),
        cardData: {'candidate': candidate, 'prices': _prices ?? <String, dynamic>{}},
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name is toegevoegd aan je wishlist.')));
    } catch (e) {
      if (mounted) setState(() => _error = 'Toevoegen aan wishlist is niet gelukt: $e');
    } finally {
      if (mounted) setState(() => _savingWishlist = false);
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
        onChanged: _busy ? null : (value) => setState(() {
          _game = value ?? _game;
          if (!_availableLanguages.values.contains(_language)) _language = '';
          _result = null;
          _prices = null;
        }),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _language,
        decoration: const InputDecoration(labelText: 'Kaarttaal'),
        items: _availableLanguages.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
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
            onTap: () => _openCandidateDetails(candidate),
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
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _savingCard ? null : _saveSelectedCard,
            icon: _savingCard
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.library_add),
            label: Text(_savingCard ? 'Opslaan…' : 'Voeg bevestigde kaart toe aan collectie'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _savingWishlist ? null : _saveSelectedToWishlist,
            icon: _savingWishlist
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.favorite_border),
            label: Text(_savingWishlist ? 'Toevoegen…' : 'Bewaar op wishlist'),
          ),
        ),
        const SizedBox(height: 6),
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
  const _CandidateTile({required this.candidate, required this.title, required this.onConfirm, this.onTap});
  final Map<String, dynamic> candidate;
  final String title;
  final VoidCallback? onConfirm;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = candidate['card'] is Map ? Map<String, dynamic>.from(candidate['card'] as Map) : <String, dynamic>{};
    final edition = card['edition'] is Map ? (card['edition'] as Map)['name']?.toString() : null;
    final imageUrl = card['image_url']?.toString();
    final score = candidate['score']?.toString();
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Container(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(12),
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
      ])));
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
class _PortfolioPage extends StatefulWidget {
  const _PortfolioPage();
  @override
  State<_PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<_PortfolioPage> {
  late Future<List<Map<String, dynamic>>> _cardsFuture;
  String _gameFilter = 'Alle';
  String _setFilter = 'Alle';
  String _languageFilter = 'Alle';
  String _variantFilter = 'Alle';
  String _conditionFilter = 'Alle';
  String _searchQuery = '';
  String _sortOrder = 'recent';
  bool _priceRefreshBusy = false;

  @override
  void initState() {
    super.initState();
    _cardsFuture = CollectionRepository().getCards();
  }

  Future<void> _refresh() async {
    final future = CollectionRepository().getCards();
    setState(() => _cardsFuture = future);
    await future;
  }

  String _csvCell(Object? value) {
    var text = value?.toString() ?? '';
    if (text.startsWith(RegExp(r'^[=+@\\-]'))) text = "'"+text;
    return '"'+text.replaceAll('"', '""')+'"';
  }

  Future<void> _copyCollectionCsv(List<Map<String, dynamic>> cards) async {
    const headers = [
      'Kaartnaam', 'TCG', 'Set', 'Kaartnummer', 'Taal', 'Uitvoering',
      'Conditie', 'Aantal', 'Waarde per kaart (EUR)', 'Totale waarde (EUR)',
      'Prijsbron', 'Prijs bijgewerkt op',
    ];
    final rows = <String>[headers.map(_csvCell).join(';')];
    for (final card in cards) {
      final rawPrice = card['price_eur'];
      final price = rawPrice is num ? rawPrice.toDouble() : null;
      final quantityValue = card['quantity'];
      final quantity = quantityValue is num ? quantityValue.toInt() : 1;
      final data = card['card_data'];
      final sourceData = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      final values = [
        card['name'] ?? card['card_name'],
        _gameLabel(card['game']?.toString() ?? ''),
        card['set_name'] ?? card['set'],
        card['card_number'] ?? card['number'],
        card['language'],
        card['variant'] ?? card['finish'],
        card['condition'],
        quantity,
        price?.toStringAsFixed(2) ?? '',
        price == null ? '' : (price * quantity).toStringAsFixed(2),
        card['price_source'] ?? sourceData['price_source'],
        card['price_observed_at'] ?? sourceData['price_observed_at'],
      ];
      rows.add(values.map(_csvCell).join(';'));
    }
    await Clipboard.setData(ClipboardData(text: '\\uFEFF'+rows.join('\\r\\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('CSV van ${cards.length} collectiekaarten gekopieerd. Plak deze in Excel of Google Sheets.'),
    ));
  }

  Future<void> _refreshCollectionPrices(
    List<Map<String, dynamic>> cards, {bool onlyMissing = false}) async {
    final targets = onlyMissing ? cards.where((card) {
      // The collection coverage and value summaries use the persisted top-level
      // price_eur field, so the missing-only refresh must use the same source.
      // A stale nested cache must not cause a visibly unpriced card to be skipped.
      return card['price_eur'] is! num;
    }).toList() : cards;
    if (_priceRefreshBusy || targets.isEmpty) return;
    setState(() => _priceRefreshBusy = true);
    var updated = 0;
    var unavailable = 0;
    final repository = CollectionRepository();
    final valo = ValoGatewayClient();
    try {
      for (final card in targets) {
        try {
          final priced = await _cardWithValoPrice(valo, card);
          final price = priced['price_eur'];
          if (price is! num) {
            unavailable++;
            continue;
          }
          final rawData = card['card_data'];
          final previousData = rawData is Map
              ? Map<String, dynamic>.from(rawData)
              : <String, dynamic>{};
          final oldRawPrice = card['price_eur'] ?? previousData['price_eur'];
          final oldPrice = oldRawPrice is num ? oldRawPrice.toDouble() : null;
          final history = previousData['price_history'] is List
              ? List<dynamic>.from(previousData['price_history'] as List)
              : <dynamic>[];
          if (oldPrice != null && (oldPrice - price.toDouble()).abs() >= 0.0001) {
            history.add({
              'price_eur': oldPrice,
              'recorded_at': DateTime.now().toUtc().toIso8601String(),
            });
          }
          final updatedCardData = <String, dynamic>{
            ...priced,
            'price_history': history.length > 30
                ? history.sublist(history.length - 30)
                : history,
          };
          await repository.updateCollectionPriceData(
            card['id'].toString(),
            priceEur: price.toDouble(),
            priceSource: priced['price_source']?.toString(),
            priceMetric: priced['price_metric']?.toString(),
            priceObservedAt: priced['price_observed_at']?.toString(),
            cardData: updatedCardData,
          );
          updated++;
        } catch (_) {
          unavailable++;
        }
      }
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(updated.toString() + ' van ' + targets.length.toString() +
              ' collectiekaarten bijgewerkt; ' + unavailable.toString() +
              ' zonder nieuwe EUR-prijs of niet bijgewerkt.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _priceRefreshBusy = false);
    }
  }

  String _gameLabel(String slug) {
    switch (slug.toLowerCase()) {
      case 'pokemon': return 'Pokémon';
      case 'onepiece': case 'one_piece': return 'One Piece';
      case 'yugioh': case 'yu-gi-oh': return 'Yu-Gi-Oh!';
      case 'magic': case 'mtg': return 'Magic: The Gathering';
      case 'lorcana': return 'Disney Lorcana';
      case 'dragonball': case 'dragon_ball': return 'Dragon Ball';
      default: return slug.isEmpty ? 'Onbekend' : slug;
    }
  }

  dynamic _storedCardField(Map<String, dynamic> row, String field) {
    final aliases = switch (field) {
      'set_name' => ['set_name', 'edition', 'edition_name', 'set', 'expansion'],
      'card_number' => ['card_number', 'number', 'collector_number', 'collectorNumber'],
      'language' => ['language', 'lang', 'locale'],
      'variant' => ['variant', 'finish', 'printing', 'rarity_variant'],
      'condition' => ['condition'],
      _ => [field],
    };

    dynamic decode(dynamic value) {
      if (value is String) {
        final trimmed = value.trim();
        if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
            (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
          try { return jsonDecode(trimmed); } catch (_) {}
        }
      }
      return value;
    }

    dynamic find(dynamic node, [int depth = 0]) {
      if (node == null || depth > 7) return null;
      node = decode(node);
      if (node is Map) {
        // Prefer exact metadata keys at this level before descending.
        for (final key in aliases) {
          final value = decode(node[key]);
          if (value == null) continue;
          if (value is Map) {
            final label = value['name'] ?? value['label'] ?? value['value'] ??
                value['code'] ?? value['title'];
            if (label != null && label.toString().trim().isNotEmpty) return label;
          } else if (value is! List && value.toString().trim().isNotEmpty) {
            return value;
          }
        }
        // Valo responses may wrap the card in candidate/card/data/metadata,
        // or add another envelope. Search nested maps and lists as well.
        for (final value in node.values) {
          final found = find(value, depth + 1);
          if (found != null && found.toString().trim().isNotEmpty) return found;
        }
      } else if (node is List) {
        for (final value in node) {
          final found = find(value, depth + 1);
          if (found != null && found.toString().trim().isNotEmpty) return found;
        }
      }
      return null;
    }

    if (field == 'condition') {
      final condition = row['condition'];
      return condition == null || condition.toString().trim().isEmpty
          ? 'Near Mint' : condition;
    }
    final direct = row[field];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      final normalized = decode(direct);
      if (normalized is! Map && normalized is! List) return normalized;
      final label = find(normalized);
      if (label != null) return label;
    }
    return find(row);
  }

  String _storedText(Map<String, dynamic> row, String field, {String fallback = ''}) {
    final value = _storedCardField(row, field);
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _euro(double value) => NumberFormat.currency(locale: 'nl_NL', symbol: '€').format(value);
  Future<void> _adjustCollectionQuantity(Map<String, dynamic> card, int delta) async {
    final current = (card['quantity'] as num?)?.toInt() ?? 1;
    final next = current + delta;
    if (next < 1) return;
    try {
      await CollectionRepository().updateCollectionCard(
        cardId: card['id'].toString(),
        quantity: next,
        condition: (card['condition'] ?? 'Near Mint').toString(),
        language: (card['language'] ?? '').toString().trim().isEmpty ? null : card['language'].toString(),
        variant: (card['variant'] ?? '').toString().trim().isEmpty ? null : card['variant'].toString(),
        setName: (card['set_name'] ?? '').toString().trim().isEmpty ? null : card['set_name'].toString(),
        cardNumber: (card['card_number'] ?? '').toString().trim().isEmpty ? null : card['card_number'].toString(),
      );
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aantal bijgewerkt: ${next} ${next == 1 ? 'exemplaar' : 'exemplaren'}.')),
        );
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aantal aanpassen mislukt: $error')),
      );
    }
  }

  Future<void> _showCardDetails(Map<String, dynamic> card) async {
    final priced = await _cardWithValoPrice(ValoGatewayClient(), card);
    if (!mounted) return;
    await CardDetailView.show(
      context,
      priced,
      game: _gameLabel((card['game'] ?? '').toString()),
      actions: [
        OutlinedButton(
          onPressed: ((card['quantity'] as num?)?.toInt() ?? 1) <= 1 ? null : () {
            Navigator.pop(context);
            _adjustCollectionQuantity(card, -1);
          },
          child: const Text('−1'),
        ),
        OutlinedButton(
          onPressed: () {
            Navigator.pop(context);
            _adjustCollectionQuantity(card, 1);
          },
          child: const Text('+1'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            _editCollectionCard(card);
          },
          child: const Text('Gegevens wijzigen'),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 112, child: Text(label, style: const TextStyle(color: muted, fontSize: 12))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );

  Future<void> _editCollectionCard(Map<String, dynamic> card) async {
    final quantityController = TextEditingController(text: ((card['quantity'] as num?)?.toInt() ?? 1).toString());
    final languageController = TextEditingController(text: (card['language'] ?? '').toString());
    final variantController = TextEditingController(text: (card['variant'] ?? '').toString());
    final setController = TextEditingController(text: (card['set_name'] ?? '').toString());
    final numberController = TextEditingController(text: (card['card_number'] ?? '').toString());
    const conditions = ['Near Mint', 'Lightly Played', 'Moderately Played', 'Heavily Played', 'Damaged'];
    var condition = conditions.contains(card['condition']) ? card['condition'].toString() : 'Near Mint';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Kaart / uitvoering wijzigen'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: quantityController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Aantal', hintText: 'Minimaal 1')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: condition,
            decoration: const InputDecoration(labelText: 'Conditie'),
            items: conditions.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => condition = value); },
          ),
          const SizedBox(height: 10),
          TextField(controller: languageController, decoration: const InputDecoration(labelText: 'Taal', hintText: 'Bijv. English, Japanese')),
          const SizedBox(height: 10),
          TextField(controller: variantController, decoration: const InputDecoration(labelText: 'Uitvoering / afwerking', hintText: 'Bijv. Holo, Reverse Holo, First Edition')),
          const SizedBox(height: 10),
          TextField(controller: setController, decoration: const InputDecoration(labelText: 'Set')),
          const SizedBox(height: 10),
          TextField(controller: numberController, decoration: const InputDecoration(labelText: 'Kaartnummer')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuleren')),
          FilledButton(onPressed: () {
            final quantity = int.tryParse(quantityController.text.trim());
            if (quantity == null || quantity < 1) return;
            Navigator.pop(dialogContext, {
              'quantity': quantity,
              'condition': condition,
              'language': languageController.text.trim(),
              'variant': variantController.text.trim(),
              'set_name': setController.text.trim(),
              'card_number': numberController.text.trim(),
            });
          }, child: const Text('Opslaan')),
        ],
      )),
    );
    quantityController.dispose();
    languageController.dispose();
    variantController.dispose();
    setController.dispose();
    numberController.dispose();
    if (result == null || !mounted) return;
    try {
      await CollectionRepository().updateCollectionCard(
        cardId: card['id'].toString(),
        quantity: result['quantity'] as int,
        condition: result['condition'] as String,
        language: (result['language'] as String).isEmpty ? null : result['language'] as String,
        variant: (result['variant'] as String).isEmpty ? null : result['variant'] as String,
        setName: (result['set_name'] as String).isEmpty ? null : result['set_name'] as String,
        cardNumber: (result['card_number'] as String).isEmpty ? null : result['card_number'] as String,
      );
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kaartuitvoering bijgewerkt.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Wijzigen mislukt: $error')));
    }
  }

  Future<void> _removeCollectionCard(Map<String, dynamic> card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kaart verwijderen?'),
        content: Text('Wil je ${card['name'] ?? 'deze kaart'} volledig uit je collectie verwijderen? De kaart wordt ook uit eventuele binders verwijderd als de database-relatie dat toestaat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuleren')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Verwijderen')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      // Read the currently displayed list before deleting so the UI can be
      // updated deterministically without relying on a FutureBuilder refresh.
      final currentCards = await _cardsFuture;
      final cardId = card['id'].toString();
      await CollectionRepository().removeCollectionCard(cardId);
      if (!mounted) return;
      final remainingCards = currentCards
          .where((item) => item['id'].toString() != cardId)
          .toList(growable: false);
      setState(() => _cardsFuture = Future.value(remainingCards));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kaart uit je collectie verwijderd.')),
      );
      // Verify against the server in the background; keep the immediate UI
      // update even if a subsequent refresh is temporarily unavailable.
      CollectionRepository().getCards().then((serverCards) {
        if (mounted) setState(() => _cardsFuture = Future.value(serverCards));
      }).catchError((Object error) {
        debugPrint('Collectiecontrole na verwijderen mislukt: $error');
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verwijderen mislukt: $error')),
      );
    }
  }


  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _cardsFuture,
    builder: (context, snapshot) {
      final allCards = snapshot.data ?? const <Map<String, dynamic>>[];
      final games = <String>{
        'pokemon',
        'onepiece',
        'lorcana',
        'yugioh',
        'magic',
        ...allCards.map((c) => (c['game'] ?? '').toString().trim().toLowerCase()).where((g) => g.isNotEmpty),
      }.toList()..sort();
      final query = _searchQuery.trim().toLowerCase();
      final cardsForGame = allCards.where((card) =>
          _gameFilter == 'Alle' || (card['game'] ?? '').toString() == _gameFilter).toList();
      final availableSets = cardsForGame.map((card) => _storedText(card, 'set_name'))
          .where((value) => value.isNotEmpty).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final availableLanguages = cardsForGame.map((card) => _storedText(card, 'language'))
          .where((value) => value.isNotEmpty).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final availableVariants = cardsForGame.map((card) => _storedText(card, 'variant'))
          .where((value) => value.isNotEmpty).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final availableConditions = cardsForGame.map((card) => _storedText(card, 'condition', fallback: 'Near Mint'))
          .where((value) => value.isNotEmpty).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final filtered = allCards.where((card) {
        final gameMatches = _gameFilter == 'Alle' || (card['game'] ?? '').toString() == _gameFilter;
        final cardSet = _storedText(card, 'set_name');
        final cardLanguage = _storedText(card, 'language');
        final setMatches = _setFilter == 'Alle' || cardSet.toLowerCase() == _setFilter.toLowerCase();
        final languageMatches = _languageFilter == 'Alle' || cardLanguage.toLowerCase() == _languageFilter.toLowerCase();
        final cardVariant = _storedText(card, 'variant');
        final cardCondition = _storedText(card, 'condition', fallback: 'Near Mint');
        final variantMatches = _variantFilter == 'Alle' || cardVariant.toLowerCase() == _variantFilter.toLowerCase();
        final conditionMatches = _conditionFilter == 'Alle' || cardCondition.toLowerCase() == _conditionFilter.toLowerCase();
        final searchable = [card['name'], _storedText(card, 'set_name'), _storedText(card, 'card_number'), _storedText(card, 'language'), _storedText(card, 'variant'), card['game']]
            .where((value) => value != null).join(' ').toLowerCase();
        return gameMatches && setMatches && languageMatches && variantMatches && conditionMatches && (query.isEmpty || searchable.contains(query));
      }).toList();
      filtered.sort((a, b) {
        switch (_sortOrder) {
          case 'name':
            return (a['name'] ?? '').toString().toLowerCase().compareTo((b['name'] ?? '').toString().toLowerCase());
          case 'value_high':
            return ((b['price_eur'] as num?)?.toDouble() ?? -1).compareTo((a['price_eur'] as num?)?.toDouble() ?? -1);
          case 'value_low':
            return ((a['price_eur'] as num?)?.toDouble() ?? double.infinity).compareTo((b['price_eur'] as num?)?.toDouble() ?? double.infinity);
          case 'quantity':
            return ((b['quantity'] as num?)?.toInt() ?? 1).compareTo((a['quantity'] as num?)?.toInt() ?? 1);
          default:
            return (b['created_at'] ?? '').toString().compareTo((a['created_at'] ?? '').toString());
        }
      });
      final filteredGames = filtered.map((c) => (c['game'] ?? '').toString()).where((g) => g.isNotEmpty).toSet().toList()..sort();
      final knownValue = filtered.fold<double>(0, (sum, card) {
        final price = card['price_eur'];
        final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
        return sum + (price is num ? price.toDouble() * quantity : 0);
      });
      final pricedRegistrations = filtered.where((c) => c['price_eur'] is num).length;
      final missingPrices = filtered.length - pricedRegistrations;
      final priceCoverage = filtered.isEmpty ? 0.0 : pricedRegistrations / filtered.length;
      final quantityTotal = filtered.fold<int>(0, (sum, c) => sum + ((c['quantity'] as num?)?.toInt() ?? 1));
      final setGroups = <String, List<Map<String, dynamic>>>{};
      for (final card in filtered) {
        final game = (card['game'] ?? '').toString();
        final setName = (card['set_name'] ?? '').toString().trim();
        if (game.isEmpty || setName.isEmpty) continue;
        final language = (card['language'] ?? '').toString().trim().toLowerCase();
        final key = '$game::$setName::$language';
        setGroups.putIfAbsent(key, () => <Map<String, dynamic>>[]).add(card);
      }
      final sortedSetKeys = setGroups.keys.toList()
        ..sort((a, b) => a.split('::').last.toLowerCase().compareTo(b.split('::').last.toLowerCase()));
      final cardsWithSet = filtered.where((card) => (card['set_name'] ?? '').toString().trim().isNotEmpty).length;
      final uniqueSetCards = setGroups.values
          .expand((rows) => rows)
          .map((card) => '${card['game']}|${card['set_name']}|${card['language']}|${card['valo_card_id']}')
          .toSet().length;
      final cardsWithoutSet = filtered.length - cardsWithSet;
      final setValueRanking = setGroups.entries.map((entry) {
        final rows = entry.value;
        final value = rows.fold<double>(0, (sum, card) {
          final price = card['price_eur'];
          final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
          return sum + (price is num ? price.toDouble() * quantity : 0);
        });
        final known = rows.where((card) => card['price_eur'] is num).length;
        final copies = rows.fold<int>(0, (sum, card) =>
            sum + ((card['quantity'] as num?)?.toInt() ?? 1));
        return <String, dynamic>{
          'key': entry.key,
          'value': value,
          'known': known,
          'rows': rows.length,
          'copies': copies,
        };
      }).toList()
        ..sort((a, b) => (b['value'] as double).compareTo(a['value'] as double));

      final gameValueRanking = <String, List<Map<String, dynamic>>>{};
      for (final card in filtered) {
        final game = (card['game'] ?? '').toString();
        if (game.isEmpty) continue;
        gameValueRanking.putIfAbsent(game, () => <Map<String, dynamic>>[]).add(card);
      }
      final sortedGameValues = gameValueRanking.entries.map((entry) {
        final rows = entry.value;
        final value = rows.fold<double>(0, (sum, card) {
          final price = card['price_eur'];
          final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
          return sum + (price is num ? price.toDouble() * quantity : 0);
        });
        final known = rows.where((card) => card['price_eur'] is num).length;
        final copies = rows.fold<int>(0, (sum, card) =>
            sum + ((card['quantity'] as num?)?.toInt() ?? 1));
        return <String, dynamic>{
          'game': entry.key,
          'value': value,
          'known': known,
          'rows': rows.length,
          'copies': copies,
        };
      }).toList()
        ..sort((a, b) => (b['value'] as double).compareTo(a['value'] as double));

      final conditionGroups = <String, int>{};
      for (final card in filtered) {
        final condition = (card['condition'] ?? 'Onbekend').toString();
        final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
        conditionGroups[condition] = (conditionGroups[condition] ?? 0) + quantity;
      }
      final sortedConditions = conditionGroups.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topValuedCards = filtered.where((card) => card['price_eur'] is num).toList()
        ..sort((a, b) {
          final aValue = (a['price_eur'] as num).toDouble() * ((a['quantity'] as num?)?.toInt() ?? 1);
          final bValue = (b['price_eur'] as num).toDouble() * ((b['quantity'] as num?)?.toInt() ?? 1);
          return bValue.compareTo(aValue);
        });
      if (snapshot.hasError) return ListView(padding: const EdgeInsets.all(20), children: [
        const Text('JOUW COLLECTIE', style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 11)),
        const SizedBox(height: 6),
        const Text('Collectiewaarde', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Text('Collectie laden mislukt: ${snapshot.error}', style: const TextStyle(color: muted)),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Opnieuw proberen')),
      ]);
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('JOUW COLLECTIE', style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 11)),
          const SizedBox(height: 6),
          const Text('Collectiewaarde', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _priceRefreshBusy || filtered.isEmpty
                ? null
                : () => _refreshCollectionPrices(filtered),
            icon: _priceRefreshBusy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.currency_exchange),
            label: Text(_priceRefreshBusy ? 'Collectieprijzen controleren…' : 'Ververs alle collectieprijzen'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _priceRefreshBusy || filtered.isEmpty
                ? null
                : () => _refreshCollectionPrices(filtered, onlyMissing: true),
            icon: const Icon(Icons.price_check_outlined),
            label: const Text('Ververs alleen ontbrekende prijzen'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: filtered.isEmpty ? null : () => _copyCollectionCsv(filtered),
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Exporteer gefilterde collectie als CSV'),
          ),
          const SizedBox(height: 12),
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator(),
          DropdownButtonFormField<String>(
            value: _gameFilter,
            decoration: const InputDecoration(labelText: 'Filter op TCG', filled: true),
            items: [
              const DropdownMenuItem(value: 'Alle', child: Text('Alle TCG’s')),
              ...games.map((game) => DropdownMenuItem(value: game, child: Text(_gameLabel(game)))),
            ],
            onChanged: (value) => setState(() {
              _gameFilter = value ?? 'Alle';
              _setFilter = 'Alle';
              _languageFilter = 'Alle';
              _variantFilter = 'Alle';
              _conditionFilter = 'Alle';
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: availableSets.contains(_setFilter) ? _setFilter : 'Alle',
            decoration: const InputDecoration(labelText: 'Filter op set', filled: true),
            items: [
              const DropdownMenuItem(value: 'Alle', child: Text('Alle sets')),
              ...availableSets.map((setName) => DropdownMenuItem(value: setName, child: Text(setName, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: (value) => setState(() => _setFilter = value ?? 'Alle'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: availableLanguages.contains(_languageFilter) ? _languageFilter : 'Alle',
            decoration: const InputDecoration(labelText: 'Filter op taal', filled: true),
            items: [
              const DropdownMenuItem(value: 'Alle', child: Text('Alle talen')),
              ...availableLanguages.map((language) => DropdownMenuItem(value: language, child: Text(language))),
            ],
            onChanged: (value) => setState(() => _languageFilter = value ?? 'Alle'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: availableVariants.contains(_variantFilter) ? _variantFilter : 'Alle',
            decoration: const InputDecoration(labelText: 'Filter op uitvoering', filled: true),
            items: [
              const DropdownMenuItem(value: 'Alle', child: Text('Alle uitvoeringen')),
              ...availableVariants.map((variant) => DropdownMenuItem(value: variant, child: Text(variant, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: (value) => setState(() => _variantFilter = value ?? 'Alle'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: availableConditions.contains(_conditionFilter) ? _conditionFilter : 'Alle',
            decoration: const InputDecoration(labelText: 'Filter op conditie', filled: true),
            items: [
              const DropdownMenuItem(value: 'Alle', child: Text('Alle condities')),
              ...availableConditions.map((condition) => DropdownMenuItem(value: condition, child: Text(condition))),
            ],
            onChanged: (value) => setState(() => _conditionFilter = value ?? 'Alle'),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: const InputDecoration(labelText: 'Zoek in je collectie', hintText: 'Kaartnaam, set, kaartnummer, taal…', prefixIcon: Icon(Icons.search), filled: true),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _sortOrder,
            decoration: const InputDecoration(labelText: 'Sorteren op', filled: true),
            items: const [
              DropdownMenuItem(value: 'recent', child: Text('Nieuwste eerst')),
              DropdownMenuItem(value: 'name', child: Text('Kaartnaam A–Z')),
              DropdownMenuItem(value: 'value_high', child: Text('Waarde: hoog naar laag')),
              DropdownMenuItem(value: 'value_low', child: Text('Waarde: laag naar hoog')),
              DropdownMenuItem(value: 'quantity', child: Text('Aantal: hoog naar laag')),
            ],
            onChanged: (value) => setState(() => _sortOrder = value ?? 'recent'),
          ),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Bekende marktwaarde', style: TextStyle(color: muted)),
              const SizedBox(height: 5),
              Text(_euro(knownValue), style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w900, color: gold)),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$quantityTotal', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const Text('kaarten incl. aantallen', style: TextStyle(color: muted, fontSize: 11)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${filtered.length}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const Text('unieke registraties', style: TextStyle(color: muted, fontSize: 11)),
                ]),
              ]),
            ])),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel2, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
            child: Row(children: [
              const Icon(Icons.info_outline, color: gold),
              const SizedBox(width: 10),
              Expanded(child: Text(missingPrices == 0
                ? 'Voor alle getoonde registraties is een EUR-prijs opgeslagen.'
                : '$missingPrices' + ' registraties hebben geen bekende EUR-prijs. Deze tellen niet mee als €0.', style: const TextStyle(color: muted, height: 1.4))),
            ])),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Prijsdekking collectie', style: TextStyle(fontWeight: FontWeight.w800)),
                Text('${(priceCoverage * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(color: gold, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: priceCoverage,
                  minHeight: 9,
                  backgroundColor: panel2,
                  valueColor: const AlwaysStoppedAnimation<Color>(gold),
                ),
              ),
              const SizedBox(height: 8),
              Text('$pricedRegistrations van ${filtered.length} registraties met bekende EUR-prijs · $missingPrices zonder prijs',
                  style: const TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 4),
              const Text('Gebaseerd op opgeslagen Valo.Data-prijzen; ververs de prijzen om de dekking bij te werken.',
                  style: TextStyle(color: muted, fontSize: 10, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Collectie per TCG', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (games.isEmpty)
            const Text('Je collectie is nog leeg. Scan een kaart en voeg hem toe om je waardeoverzicht op te bouwen.', style: TextStyle(color: muted, height: 1.5))
          else ...filteredGames.map((game) {
            final rows = filtered.where((c) => (c['game'] ?? '').toString() == game).toList();
            final value = rows.fold<double>(0, (sum, c) => sum + ((c['price_eur'] as num?)?.toDouble() ?? 0) * ((c['quantity'] as num?)?.toInt() ?? 1));
            final count = rows.fold<int>(0, (sum, c) => sum + ((c['quantity'] as num?)?.toInt() ?? 1));
            final unknown = rows.where((c) => c['price_eur'] == null).length;
            return Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_gameLabel(game), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('$count kaarten · $unknown zonder prijs', style: const TextStyle(color: muted, fontSize: 11)),
                ])),
                Text(_euro(value), style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
              ]));
          }),
          const SizedBox(height: 18),
          const Text('Collectiewaarde per TCG', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (sortedGameValues.isEmpty)
                const Text('Nog geen TCG-waardes beschikbaar.', style: TextStyle(color: muted))
              else ...sortedGameValues.map((data) {
                final known = data['known'] as int;
                final rows = data['rows'] as int;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_gameLabel(data['game'] as String), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${data['copies']} exemplaren · $known van $rows registraties met prijs',
                          style: const TextStyle(color: muted, fontSize: 10)),
                    ])),
                    Text(_euro(data['value'] as double),
                        style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
                  ]),
                );
              }),
              const SizedBox(height: 4),
              const Text('Waarde op basis van opgeslagen EUR-prijzen × aantal. Onbekende prijzen worden apart gehouden.',
                  style: TextStyle(color: muted, fontSize: 10, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Collectiewaarde per set', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (setValueRanking.isEmpty)
                const Text('Voeg kaarten met een bekende setnaam toe om de setwaardes te zien.', style: TextStyle(color: muted))
              else ...setValueRanking.take(10).toList().asMap().entries.map((entry) {
                final data = entry.value;
                final parts = (data['key'] as String).split('::');
                final setGame = parts.first;
                final setName = parts.length > 1 ? parts[1] : 'Onbekende set';
                final language = parts.length > 2 && parts[2].isNotEmpty ? parts[2] : 'Taal onbekend';
                final known = data['known'] as int;
                final rows = data['rows'] as int;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(setName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(_gameLabel(setGame) + ' · ' + language + ' · ' +
                            data['copies'].toString() + ' kaarten',
                            style: const TextStyle(color: muted, fontSize: 10)),
                      ])),
                      const SizedBox(width: 8),
                      Text(_euro(data['value'] as double),
                          style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 4),
                    Text(known.toString() + ' van ' + rows.toString() +
                        ' registraties met bekende prijs',
                        style: const TextStyle(color: muted, fontSize: 10)),
                  ]),
                );
              }),
              const SizedBox(height: 4),
              const Text('Top 10 sets op basis van opgeslagen EUR-prijzen × aantal. Sets zonder prijsinformatie tellen niet mee als €0.',
                  style: TextStyle(color: muted, fontSize: 10, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Prijsveranderingen', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Builder(builder: (context) {
            final movements = filtered.where((card) {
              final data = card['card_data'];
              return data is Map && data['price_history'] is List &&
                  (data['price_history'] as List).isNotEmpty;
            }).map((card) {
              final data = Map<String, dynamic>.from(card['card_data'] as Map);
              final history = List<dynamic>.from(data['price_history'] as List);
              final previous = history.last;
              final oldValue = previous is Map ? previous['price_eur'] : null;
              final current = card['price_eur'];
              if (oldValue is! num || current is! num) return null;
              final difference = current.toDouble() - oldValue.toDouble();
              final percent = oldValue.toDouble() > 0
                  ? difference / oldValue.toDouble() * 100
                  : null;
              return <String, dynamic>{
                'name': (card['name'] ?? card['card_name'] ?? 'Onbekende kaart').toString(),
                'old': oldValue.toDouble(),
                'current': current.toDouble(),
                'difference': difference,
                'percent': percent,
              };
            }).whereType<Map<String, dynamic>>().toList()
              ..sort((a, b) => (b['difference'] as double).abs()
                  .compareTo((a['difference'] as double).abs()));
            if (movements.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
                child: const Text('Nog geen prijsveranderingen geregistreerd. Na een volgende prijscontrole worden verschillen hier bijgehouden.', style: TextStyle(color: muted, height: 1.4)),
              );
            }
            final netChange = movements.fold<double>(
              0, (total, movement) => total + (movement['difference'] as double));
            final rising = movements.where((movement) =>
                (movement['difference'] as double) > 0).length;
            final falling = movements.where((movement) =>
                (movement['difference'] as double) < 0).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Netto prijsverschil van gevolgde kaarten', style: TextStyle(color: muted, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text('${netChange > 0 ? '+' : ''}${_euro(netChange)}',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900,
                      color: netChange > 0 ? Colors.greenAccent : netChange < 0 ? Colors.redAccent : muted)),
                  const SizedBox(height: 4),
                  Text('${rising} gestegen · ${falling} gedaald · ${movements.length} met prijsverandering',
                    style: const TextStyle(color: muted, fontSize: 11)),
                ]),
              ),
              ...movements.take(10).map((movement) {
              final difference = movement['difference'] as double;
              final up = difference > 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(13), border: Border.all(color: line)),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(movement['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${_euro(movement['old'] as double)} → ${_euro(movement['current'] as double)}', style: const TextStyle(color: muted, fontSize: 11)),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${up ? '+' : ''}${_euro(difference)}', style: TextStyle(color: up ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.w800)),
                    if (movement['percent'] is num)
                      Text('${up ? '+' : ''}${(movement['percent'] as num).toStringAsFixed(1).replaceAll('.', ',')}%', style: TextStyle(color: up ? Colors.greenAccent : Colors.redAccent, fontSize: 11)),
                  ]),
                ]),
              );
            }),
            ]);
          }),
          const SizedBox(height: 18),
          const Text('Collectie-analytics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Conditieverdeling', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (sortedConditions.isEmpty)
                const Text('Nog geen conditiegegevens beschikbaar.', style: TextStyle(color: muted))
              else ...sortedConditions.map((entry) {
                final share = quantityTotal == 0 ? 0.0 : entry.value / quantityTotal;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 12))),
                      Text('${entry.value} · ${(share * 100).toStringAsFixed(1)}%', style: const TextStyle(color: muted, fontSize: 11)),
                    ]),
                    const SizedBox(height: 4),
                    ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(
                      value: share, minHeight: 5, backgroundColor: line, color: blue,
                    )),
                  ]),
                );
              }),
            ]),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Waardevolste kaarten', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (topValuedCards.isEmpty)
                const Text('Er zijn nog geen bekende kaartprijzen om te rangschikken.', style: TextStyle(color: muted))
              else ...topValuedCards.take(5).toList().asMap().entries.map((entry) {
                final card = entry.value;
                final price = (card['price_eur'] as num).toDouble();
                final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
                final totalCardValue = price * quantity;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(children: [
                    SizedBox(width: 24, child: Text('${entry.key + 1}.', style: const TextStyle(color: gold, fontWeight: FontWeight.w800))),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((card['name'] ?? 'Onbekende kaart').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      Text('${_gameLabel((card['game'] ?? '').toString())} · ${quantity}x · ${_euro(price)} per stuk', style: const TextStyle(color: muted, fontSize: 10)),
                    ])),
                    const SizedBox(width: 8),
                    Text(_euro(totalCardValue), style: const TextStyle(color: gold, fontWeight: FontWeight.w800, fontSize: 12)),
                  ]),
                );
              }),
              const SizedBox(height: 4),
              const Text('Rangschikking op opgeslagen EUR-prijs × aantal. Dit is een indicatie op basis van de laatst opgeslagen prijs, geen actuele verkoopgarantie.', style: TextStyle(color: muted, fontSize: 10, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Setvoortgang', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel2, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _SetProgressStat(value: '${sortedSetKeys.length}', label: 'sets'),
                _SetProgressStat(value: '$uniqueSetCards', label: 'unieke kaarten'),
                _SetProgressStat(value: '$cardsWithSet', label: 'registraties met set'),
              ]),
              if (cardsWithoutSet > 0) ...[
                const SizedBox(height: 10),
                Text('$cardsWithoutSet registraties hebben nog geen setnaam; die tellen niet mee in het setoverzicht.', style: const TextStyle(color: muted, fontSize: 11, height: 1.4)),
              ],
              const SizedBox(height: 8),
              const Text('Dit overzicht telt alleen kaarten die je zelf hebt toegevoegd. Per set wordt de officiële omvang bij Valo.Data opgehaald; ontbrekende setgegevens blijven onbekend.', style: TextStyle(color: muted, fontSize: 11, height: 1.4)),
            ])),
          const SizedBox(height: 12),
          const Text('Sets in je collectie', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (sortedSetKeys.isEmpty)
            const Text('Zodra je kaarten met een bekende setnaam opslaat, verschijnen je sets hier.', style: TextStyle(color: muted, height: 1.45))
          else ...sortedSetKeys.map((key) {
            final rows = setGroups[key]!;
            final distinctCards = rows.map((card) => card['valo_card_id'].toString()).toSet().length;
            final copies = rows.fold<int>(0, (sum, card) => sum + ((card['quantity'] as num?)?.toInt() ?? 1));
            final parts = key.split('::');
            final setGame = parts[0];
            final setName = parts[1];
            final setLanguage = parts.length > 2 && parts[2].isNotEmpty ? parts[2] : null;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.collections_bookmark_outlined, color: gold),
                title: Text(setName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_gameLabel(setGame)}${setLanguage == null ? '' : ' · ${setLanguage.toUpperCase()}'} · $distinctCards unieke kaarten · $copies incl. aantallen', style: const TextStyle(color: muted, fontSize: 11)),
                  const SizedBox(height: 5),
                  FutureBuilder<Map<String, dynamic>?>(
                    future: ValoGatewayClient().editionInfo(game: setGame, name: setName, language: setLanguage),
                    builder: (context, editionSnapshot) {
                      if (editionSnapshot.connectionState == ConnectionState.waiting) {
                        return const Text('Setomvang ophalen…', style: TextStyle(color: muted, fontSize: 10));
                      }
                      final total = (editionSnapshot.data?['card_count'] as num?)?.toInt();
                      if (total == null || total <= 0) {
                        return const Text('Officiële setomvang niet beschikbaar', style: TextStyle(color: muted, fontSize: 10));
                      }
                      final percent = (distinctCards / total * 100).clamp(0, 100).toDouble();
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('$distinctCards / $total kaarten · ${percent.toStringAsFixed(1)}%', style: const TextStyle(color: gold, fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: percent / 100, minHeight: 5, backgroundColor: line, color: gold)),
                      ]);
                    },
                  ),
                ]),
                trailing: const Icon(Icons.chevron_right, color: muted),
                onTap: () {
                  setState(() {
                    _gameFilter = setGame;
                    _searchQuery = setName;
                  });
                },
              ),
            );
          }),
          const SizedBox(height: 12),
          if (filtered.isNotEmpty) ...[
            Text('Kaarten in je collectie (${filtered.length})', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...filtered.map((card) => InkWell(
              onTap: () => _showCardDetails(card),
              borderRadius: BorderRadius.circular(15),
              child: Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
              child: Row(children: [
                if ((card['image_url'] ?? '').toString().startsWith('https://'))
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(card['image_url'], width: 54, height: 74, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(width: 54, height: 74, child: Icon(Icons.style))))
                else const SizedBox(width: 54, height: 74, child: Icon(Icons.style, color: muted)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(card['name']?.toString() ?? 'Onbekende kaart', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${_gameLabel((card['game'] ?? '').toString())} · ${card['set_name'] ?? 'Set onbekend'} · ${card['card_number'] ?? '—'}', style: const TextStyle(color: muted, fontSize: 11)),
                  Text('Conditie: ${card['condition'] ?? 'Near Mint'} · Aantal: ${card['quantity'] ?? 1}', style: const TextStyle(color: muted, fontSize: 11)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 5, runSpacing: 5, children: [
                    if ((card['language'] ?? '').toString().trim().isNotEmpty)
                      _CollectionTag(label: (card['language']).toString(), icon: Icons.language),
                    if ((card['variant'] ?? '').toString().trim().isNotEmpty)
                      _CollectionTag(label: (card['variant']).toString(), icon: Icons.auto_awesome, accent: gold),
                    if ((card['condition'] ?? '').toString().trim().isNotEmpty)
                      _CollectionTag(label: (card['condition']).toString(), icon: Icons.verified_outlined),
                  ]),
                  const SizedBox(height: 4),
                  Text(card['price_observed_at'] == null ? 'Prijsdatum onbekend' : 'Prijs bijgewerkt: ${card['price_observed_at']}', style: const TextStyle(color: muted, fontSize: 10)),
                ])),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(card['price_eur'] == null ? '—' : _euro((card['price_eur'] as num).toDouble()), style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
                  PopupMenuButton<String>(
                    tooltip: 'Kaart beheren',
                    onSelected: (action) {
                      if (action == 'edit') _editCollectionCard(card);
                      if (action == 'remove') _removeCollectionCard(card);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Aantal / conditie wijzigen')),
                      PopupMenuItem(value: 'remove', child: Text('Uit collectie verwijderen')),
                    ],
                  ),
                ]),
              ]),
            )),
            ),
          ],
          if (filtered.isEmpty && allCards.isNotEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('Geen kaarten gevonden. Pas je zoekterm of filters aan.', style: TextStyle(color: muted))),
          const SizedBox(height: 8),
          const Text('Prijsbron: Valo.Data. Alleen bekende EUR-noteringen tellen mee; ontbrekende prijzen blijven onbekend.', style: TextStyle(color: muted, fontSize: 11)),
        ]),
      );
    },
  );
}


class _CollectionTag extends StatelessWidget {
  const _CollectionTag({required this.label, required this.icon, this.accent = muted});
  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: accent.withValues(alpha: .38)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 11, color: accent),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w700)),
    ]),
  );
}

class _SetProgressStat extends StatelessWidget {
  const _SetProgressStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: gold)),
    Text(label, style: const TextStyle(color: muted, fontSize: 10)),
  ]);
}

class _WishlistPage extends StatefulWidget {
  const _WishlistPage();
  @override
  State<_WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<_WishlistPage> {
  String _searchQuery = '';
  String _gameFilter = 'Alle';
  String _sortOrder = 'Naam A-Z';
  bool _priceRefreshBusy = false;
  final Map<String, double> _liveWishlistPrices = {};
  late Future<List<Map<String, dynamic>>> _wishlist;
  String _euro(double value) => NumberFormat.currency(locale: 'nl_NL', symbol: '€').format(value);
  final _repository = CollectionRepository();

  @override
  void initState() {
    super.initState();
    _wishlist = _repository.getWishlist();
  }

  Future<void> _refresh() async {
    final next = _repository.getWishlist();
    setState(() => _wishlist = next);
    await next;
  }

  Future<void> _refreshWishlistPrices(List<Map<String, dynamic>> cards) async {
    if (_priceRefreshBusy || cards.isEmpty) return;
    setState(() => _priceRefreshBusy = true);
    var updated = 0;
    final nextPrices = <String, double>{};
    final valo = ValoGatewayClient();
    for (final card in cards) {
      final rawData = card['card_data'];
      final detailCard = <String, dynamic>{
        if (rawData is Map) ...Map<String, dynamic>.from(rawData),
        ...card,
      };
      final priced = await _cardWithValoPrice(valo, detailCard);
      final value = priced['price_eur'];
      if (value is num) {
        nextPrices[card['id'].toString()] = value.toDouble();
        final mergedData = <String, dynamic>{
          if (rawData is Map) ...Map<String, dynamic>.from(rawData),
          'price_eur': value.toDouble(),
          'price_source': priced['price_source'],
          'price_metric': priced['price_metric'],
          'price_observed_at': priced['price_observed_at'],
        };
        try {
          await _repository.updateWishlistPriceData(
            card['id'].toString(),
            mergedData,
          );
          updated++;
        } catch (_) {
          // Keep the live result visible even if its cache cannot be saved.
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _liveWishlistPrices..clear()..addAll(nextPrices);
      _priceRefreshBusy = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$updated van ${cards.length} wishlistkaarten hebben een actuele EUR-prijs.'),
    ));
  }

  String _wishlistCsvCell(Object? value) {
    var text = value?.toString() ?? '';
    if (text.startsWith(RegExp(r'^[=+@\\-]'))) text = "'"+text;
    return '"'+text.replaceAll('"', '""')+'"';
  }

  Future<void> _copyWishlistCsv(List<Map<String, dynamic>> cards) async {
    const headers = [
      'Kaartnaam', 'TCG', 'Set', 'Kaartnummer', 'Taal',
      'Doelprijs (EUR)', 'Marktprijs (EUR)', 'Prijsbron', 'Prijs bijgewerkt op',
    ];
    final rows = <String>[headers.map(_wishlistCsvCell).join(';')];
    for (final card in cards) {
      final rawData = card['card_data'];
      final data = rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{};
      final live = _liveWishlistPrices[card['id'].toString()];
      final cached = data['price_eur'];
      final market = live ?? (cached is num ? cached.toDouble() : null);
      final target = card['target_price_eur'];
      final values = [
        card['name'],
        card['game'],
        card['set_name'],
        card['card_number'],
        card['language'],
        target is num ? target.toStringAsFixed(2) : '',
        market?.toStringAsFixed(2) ?? '',
        data['price_source'],
        data['price_observed_at'],
      ];
      rows.add(values.map(_wishlistCsvCell).join(';'));
    }
    await Clipboard.setData(ClipboardData(text: '\\uFEFF'+rows.join('\\r\\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('CSV van ${cards.length} wishlistkaarten gekopieerd. Plak deze in Excel of Google Sheets.'),
    ));
  }

  String _wishlistPriceLabel(Map<String, dynamic> card) {
    final rawData = card['card_data'];
    final cached = rawData is Map ? rawData['price_eur'] : null;
    final price = _liveWishlistPrices[card['id'].toString()] ?? (cached is num ? cached.toDouble() : null);
    if (price == null) return 'Marktprijs: nog niet ververst';
    final target = (card['target_price_eur'] as num?)?.toDouble();
    if (target == null) return 'Marktprijs: ${_euro(price)}';
    final difference = (price - target).abs();
    final percent = target > 0 ? (difference / target * 100) : null;
    final comparison = price <= target
        ? ' ${_euro(difference)} onder doelprijs'
        : ' ${_euro(difference)} boven doelprijs';
    final percentLabel = percent == null
        ? ''
        : ' (${percent.toStringAsFixed(1).replaceAll('.', ',')}%)';
    return 'Marktprijs: ${_euro(price)} ·${comparison}${percentLabel}';
  }
  Future<void> _setTargetPrice(Map<String, dynamic> card) async {
    final controller = TextEditingController(
      text: card['target_price_eur'] == null ? '' : (card['target_price_eur'] as num).toStringAsFixed(2),
    );
    final value = await showDialog<double?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Doelprijs instellen'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Doelprijs in euro', prefixText: '€ ', hintText: 'Bijvoorbeeld 12,50'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuleren')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, -1), child: const Text('Wissen')),
          FilledButton(onPressed: () {
            final parsed = double.tryParse(controller.text.trim().replaceAll(',', '.'));
            if (controller.text.trim().isNotEmpty && (parsed == null || parsed < 0)) return;
            Navigator.pop(dialogContext, parsed);
          }, child: const Text('Opslaan')),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    try {
      await _repository.updateWishlistTargetPrice(card['id'].toString(), value < 0 ? null : value);
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doelprijs bijgewerkt.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Doelprijs opslaan mislukt: $error')));
    }
  }

  Future<void> _openWishlistCard(Map<String, dynamic> card) async {
    final rawData = card['card_data'];
    final detailCard = <String, dynamic>{
      if (rawData is Map) ...Map<String, dynamic>.from(rawData),
      ...card,
      'name': card['name'] ?? (rawData is Map ? rawData['name'] : null),
      'game': card['game'],
      'set_name': card['set_name'],
      'card_number': card['card_number'],
      'image_url': card['image_url'],
      'language': card['language'],
      'target_price_eur': card['target_price_eur'],
    };
    final pricedCard = await _cardWithValoPrice(ValoGatewayClient(), detailCard);
    if (!mounted) return;
    await CardDetailView.show(
      context,
      pricedCard,
      game: card['game']?.toString(),
    );
  }

  Future<void> _remove(Map<String, dynamic> card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kaart verwijderen?'),
        content: Text('Wil je ${card['name'] ?? 'deze kaart'} uit je wishlist verwijderen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuleren')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Verwijderen')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _repository.removeFromWishlist(card['id'].toString());
      if (!mounted) return;
      setState(() => _wishlist = _repository.getWishlist());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kaart uit wishlist verwijderd.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Verwijderen mislukt: $error')));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _wishlist,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Wishlist laden mislukt: ${snapshot.error}'),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Opnieuw proberen')),
      ]));
      final cards = snapshot.data ?? const <Map<String, dynamic>>[];
      final games = cards.map((card) => (card['game'] ?? '').toString())
          .where((game) => game.trim().isNotEmpty).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final query = _searchQuery.trim().toLowerCase();
      final visibleCards = cards.where((card) {
        final game = (card['game'] ?? '').toString();
        final searchable = [card['name'], card['set_name'], card['card_number'], game]
            .where((value) => value != null).join(' ').toLowerCase();
        return (_gameFilter == 'Alle' || game == _gameFilter) &&
            (query.isEmpty || searchable.contains(query));
      }).toList();
      visibleCards.sort((a, b) {
        final nameA = (a['name'] ?? '').toString().toLowerCase();
        final nameB = (b['name'] ?? '').toString().toLowerCase();
        final priceA = (a['target_price_eur'] as num?)?.toDouble();
        final priceB = (b['target_price_eur'] as num?)?.toDouble();
        final dataA = a['card_data'];
        final dataB = b['card_data'];
        final cachedA = dataA is Map ? dataA['price_eur'] : null;
        final cachedB = dataB is Map ? dataB['price_eur'] : null;
        final marketA = _liveWishlistPrices[a['id'].toString()] ??
            (cachedA is num ? cachedA.toDouble() : null);
        final marketB = _liveWishlistPrices[b['id'].toString()] ??
            (cachedB is num ? cachedB.toDouble() : null);
        switch (_sortOrder) {
          case 'Doelprijs laag-hoog':
            if (priceA == null) return priceB == null ? nameA.compareTo(nameB) : 1;
            if (priceB == null) return -1;
            return priceA.compareTo(priceB);
          case 'Doelprijs hoog-laag':
            if (priceA == null) return priceB == null ? nameA.compareTo(nameB) : 1;
            if (priceB == null) return -1;
            return priceB.compareTo(priceA);
          case 'Marktprijs hoog-laag':
            if (marketA == null) return marketB == null ? nameA.compareTo(nameB) : 1;
            if (marketB == null) return -1;
            return marketB.compareTo(marketA);
          case 'Marktprijs laag-hoog':
            if (marketA == null) return marketB == null ? nameA.compareTo(nameB) : 1;
            if (marketB == null) return -1;
            return marketA.compareTo(marketB);
          default:
            return nameA.compareTo(nameB);
        }
      });
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('JOUW VERLANGENLIJST', style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 11)),
          const SizedBox(height: 6),
          const Text('Wishlist', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('${cards.length} gezochte kaarten', style: const TextStyle(color: muted)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _priceRefreshBusy || cards.isEmpty ? null : () => _refreshWishlistPrices(cards),
            icon: _priceRefreshBusy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.currency_exchange),
            label: Text(_priceRefreshBusy ? 'Prijzen controleren…' : 'Ververs alle marktprijzen'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: visibleCards.isEmpty ? null : () => _copyWishlistCsv(visibleCards),
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Exporteer gefilterde wishlist als CSV'),
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Zoek op kaart, set of kaartnummer',
              isDense: true,
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: games.contains(_gameFilter) || _gameFilter == 'Alle' ? _gameFilter : 'Alle',
            decoration: const InputDecoration(labelText: 'Filter op TCG', isDense: true),
            items: ['Alle', ...games].map((game) => DropdownMenuItem(
              value: game,
              child: Text(game == 'Alle' ? 'Alle TCG’s' : game),
            )).toList(),
            onChanged: (value) => setState(() => _gameFilter = value ?? 'Alle'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _sortOrder,
            decoration: const InputDecoration(labelText: 'Sorteren op', isDense: true),
            items: const [
              'Naam A-Z',
              'Doelprijs laag-hoog',
              'Doelprijs hoog-laag',
              'Marktprijs hoog-laag',
              'Marktprijs laag-hoog',
            ]
                .map((order) => DropdownMenuItem(value: order, child: Text(order)))
                .toList(),
            onChanged: (value) => setState(() => _sortOrder = value ?? 'Naam A-Z'),
          ),
          const SizedBox(height: 16),
          if (cards.isEmpty) const Text('Je wishlist is nog leeg. Scan een kaart en voeg hem toe via de scanner.', style: TextStyle(color: muted, height: 1.5))
          else if (visibleCards.isEmpty) const Text('Geen wishlistkaarten gevonden met deze zoekopdracht of filter.', style: TextStyle(color: muted, height: 1.5))
          else ...visibleCards.map((card) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              onTap: () => _openWishlistCard(card),
              leading: (card['image_url'] ?? '').toString().startsWith('https://')
                ? ClipRRect(borderRadius: BorderRadius.circular(7), child: Image.network(card['image_url'], width: 48, height: 66, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.style, color: muted)))
                : const Icon(Icons.favorite, color: gold),
              title: Text(card['name']?.toString() ?? 'Onbekende kaart', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${card['game']} · ${card['set_name'] ?? 'Set onbekend'}\nDoelprijs: ${card['target_price_eur'] == null ? 'Niet ingesteld' : _euro((card['target_price_eur'] as num).toDouble())}\n${_wishlistPriceLabel(card)}', style: const TextStyle(color: muted, height: 1.5)),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'price') _setTargetPrice(card);
                  if (action == 'remove') _remove(card);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'price', child: Text('Doelprijs instellen')),
                  PopupMenuItem(value: 'remove', child: Text('Verwijderen')),
                ],
              ),
            ),
          )),
        ]),
      );
    },
  );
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
