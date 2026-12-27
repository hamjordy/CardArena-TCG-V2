import 'package:flutter/material.dart';
import '../../services/collection_repository.dart';
import '../../widgets/card_detail_view.dart';

const _binderPanel = Color(0xFF111C30);
const _binderLine = Color(0xFF344A68);
const _binderMuted = Color(0xFF91A2B8);
const _binderGold = Color(0xFFE2C36C);

String _gameSlug(String value) {
  switch (value.trim().toLowerCase()) {
    case 'pokémon':
    case 'pokemon': return 'pokemon';
    case 'one piece':
    case 'onepiece': return 'onepiece';
    case 'lorcana': return 'lorcana';
    case 'yu-gi-oh!':
    case 'yu-gi-oh':
    case 'yugioh': return 'yugioh';
    case 'magic: the gathering':
    case 'magic': return 'magic';
    case 'dragon ball':
    case 'dragonball': return 'dragonball';
    default: return value.trim().toLowerCase();
  }
}

String _gameLabel(String value) {
  switch (_gameSlug(value)) {
    case 'pokemon': return 'Pokémon';
    case 'onepiece': return 'One Piece';
    case 'lorcana': return 'Lorcana';
    case 'yugioh': return 'Yu-Gi-Oh!';
    case 'magic': return 'Magic: The Gathering';
    case 'dragonball': return 'Dragon Ball';
    default: return value;
  }
}

class BindersPage extends StatefulWidget {
  const BindersPage({super.key});
  @override
  State<BindersPage> createState() => _BindersPageState();
}

class _BindersPageState extends State<BindersPage> {
  final _repo = CollectionRepository();
  late Future<List<Map<String, dynamic>>> _binders;
  String _filter = 'Alle';
  bool _creatingBinder = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _binders = _repo.getBinders();

  Future<void> _createBinder() async {
    if (_creatingBinder) return;
    final name = TextEditingController();
    String game = 'Pokémon';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        backgroundColor: _binderPanel,
        title: const Text('Nieuwe binder'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Naam van je binder')),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: game,
            decoration: const InputDecoration(labelText: 'Kaartspel'),
            items: const ['Pokémon', 'One Piece', 'Lorcana', 'Yu-Gi-Oh!', 'Magic: The Gathering', 'Dragon Ball']
                .map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
            onChanged: (value) => refresh(() => game = value ?? game),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuleren')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              Navigator.pop(context, true);
            },
            child: const Text('Binder maken'),
          ),
        ],
      )),
    );
    if (result != true || !mounted) { name.dispose(); return; }
    setState(() => _creatingBinder = true);
    var saved = false;
    try {
      await _repo.createBinder(name: name.text.trim(), game: _gameSlug(game));
      saved = true;
    } catch (e) {
      if (mounted) {
        final detail = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Binder opslaan mislukt: $detail')),
        );
      }
    }
    if (saved && mounted) {
      setState(() {
        _binders = _repo.getBinders();
        _creatingBinder = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Binder is opgeslagen.')),
      );
    } else if (mounted) {
      setState(() => _creatingBinder = false);
    }
    name.dispose();
  }

  void _openBinder(Map<String, dynamic> binder) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _BinderDetailPage(binder: binder),
    ));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _binders,
    builder: (context, snapshot) {
      final all = snapshot.data ?? const <Map<String, dynamic>>[];
      final filtered = all.where((b) {
        final game = _gameSlug(b['game']?.toString() ?? '');
        return _filter == 'Alle' || (_filter == 'Overig'
            ? !['pokemon', 'onepiece'].contains(game)
            : game == _gameSlug(_filter));
      }).toList();
      return ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), children: [
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('JOUW COLLECTIE', style: TextStyle(color: _binderGold, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
            SizedBox(height: 5), Text('Mijn binders', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          ])),
          FilledButton.icon(onPressed: _creatingBinder ? null : _createBinder, icon: _creatingBinder ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add), label: Text(_creatingBinder ? 'Opslaan…' : 'Nieuwe')),
        ]),
        const SizedBox(height: 18),
        const Text('Je binders worden veilig aan je account gekoppeld en blijven bewaard wanneer je opnieuw inlogt.', style: TextStyle(color: _binderMuted, height: 1.5)),
        const SizedBox(height: 18),
        Wrap(spacing: 8, children: [
          for (final item in ['Alle', 'Pokémon', 'One Piece', 'Overig'])
            ChoiceChip(label: Text(item), selected: _filter == item, onSelected: (_) => setState(() => _filter = item)),
        ]),
        const SizedBox(height: 16),
        if (snapshot.connectionState == ConnectionState.waiting)
          const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()))
        else if (snapshot.hasError)
          Padding(padding: const EdgeInsets.all(20), child: Text('Binders laden mislukt: ${snapshot.error}'))
        else if (filtered.isEmpty)
          Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(22), border: Border.all(color: _binderLine)),
            child: Column(children: [
              const Icon(Icons.auto_stories, size: 54, color: _binderGold),
              const SizedBox(height: 14),
              Text(all.isEmpty ? 'Jouw eerste binder' : 'Geen binders in deze filter', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Maak aparte binders voor sets, favoriete kaarten of complete kaartspellen.', textAlign: TextAlign.center, style: TextStyle(color: _binderMuted)),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: _creatingBinder ? null : _createBinder, icon: const Icon(Icons.add), label: Text(_creatingBinder ? 'Opslaan…' : 'Maak een binder')),
            ]))
        else ...filtered.map((binder) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _openBinder(binder),
            borderRadius: BorderRadius.circular(18),
            child: Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _binderLine)),
              child: Row(children: [
                Container(width: 62, height: 78, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF334E7E), Color(0xFF101A2C)]), borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.auto_stories, color: Colors.white, size: 29)),
                const SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(binder['name']?.toString() ?? 'Binder', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 4),
                  Text(_gameLabel(binder['game']?.toString() ?? ''), style: const TextStyle(color: _binderGold, fontSize: 12, fontWeight: FontWeight.w700)),
                ])),
                const Icon(Icons.chevron_right, color: _binderMuted),
              ]),
            ),
          ),
        )),
      ]);
    },
  );
}


Widget _buildBinderPage(
  List<Map<String, dynamic>> rows, {
  required int pageNumber,
  required String game,
  required Future<void> Function(Map<String, dynamic>) onRemove,
  required Future<void> Function(Map<String, dynamic>) onMove,
}) {
  final slots = <int, Map<String, dynamic>>{};
  for (final row in rows) {
    final page = int.tryParse(row['page_number']?.toString() ?? '') ?? 1;
    if (page != pageNumber) continue;
    final slot = int.tryParse(row['slot_number']?.toString() ?? '') ?? 1;
    slots[slot] = row;
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('PAGINA $pageNumber', style: const TextStyle(color: _binderGold, fontSize: 11, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
    const SizedBox(height: 10),
    GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 9),
      itemCount: 9,
      itemBuilder: (context, index) {
        final slot = index + 1;
        final row = slots[slot];
        final rawCard = row?['collection_cards'];
        final card = rawCard is Map ? Map<String, dynamic>.from(rawCard) : <String, dynamic>{};
        final image = card['image_url']?.toString();
        final tile = Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _binderLine)),
          child: row == null
            ? Center(child: Text('$slot', style: const TextStyle(color: _binderMuted, fontSize: 12)))
            : Column(children: [
                Expanded(child: image != null && image.startsWith('https://')
                  ? Image.network(image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.style))
                  : const Icon(Icons.style, color: _binderMuted)),
                Text(card['name']?.toString() ?? 'Kaart', maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
        );
        if (row == null) return tile;
        return Stack(children: [
          Positioned.fill(child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => CardDetailView.show(
              context,
              {...card, 'game': card['game'] ?? card['tcg']},
              game: game,
            ),
            child: tile,
          )),
          Positioned(top: 0, right: 0, child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            iconSize: 17,
            tooltip: 'Beheer kaart',
            onSelected: (action) {
              if (action == 'move') onMove(row);
              if (action == 'remove') onRemove(row);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'move', child: Text('Verplaats naar eerste vrije plek')),
              PopupMenuItem(value: 'remove', child: Text('Verwijder uit binder')),
            ],
          )),
        ]);
      },
    ),
  ]);
}

class _BinderDetailPage extends StatefulWidget {
  const _BinderDetailPage({required this.binder});
  final Map<String, dynamic> binder;
  @override
  State<_BinderDetailPage> createState() => _BinderDetailPageState();
}

class _BinderDetailPageState extends State<_BinderDetailPage> {
  final _repo = CollectionRepository();
  late Future<List<Map<String, dynamic>>> _cards;
  int _selectedPage = 1;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _cards = _repo.getBinderCards(widget.binder['id'].toString());

  Future<void> _addCard() async {
    // Load the collection and current binder before asking for a card.
    List<Map<String, dynamic>> collection;
    List<Map<String, dynamic>> existing;
    try {
      collection = await _repo.getCards();
      existing = await _repo.getBinderCards(widget.binder['id'].toString());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voorbereiden mislukt; er is niets toegevoegd: $e')),
        );
      }
      return;
    }
    if (!mounted) return;
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context, backgroundColor: _binderPanel, showDragHandle: true,
      builder: (context) => SafeArea(child: SizedBox(height: 420, child: collection.isEmpty
        ? const Center(child: Text('Je collectie is nog leeg. Scan eerst een kaart.'))
        : ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Kies een kaart', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            for (final card in collection.where((c) => _gameSlug(c['game']?.toString() ?? '') == _gameSlug(widget.binder['game']?.toString() ?? '')))
              ListTile(
                leading: const Icon(Icons.style, color: _binderGold),
                title: Text(card['name']?.toString() ?? 'Kaart'),
                subtitle: Text(card['set_name']?.toString() ?? 'Set onbekend'),
                onTap: () => Navigator.pop(context, card),
              ),
          ]))),
    );
    if (selected == null || !mounted) return;
    final alreadyAdded = existing.any((row) =>
        row['collection_card_id']?.toString() == selected['id']?.toString());
    if (alreadyAdded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deze kaart staat al in deze binder.')),
      );
      return;
    }
    final occupied = existing.map((row) =>
      '${row['page_number'] ?? 1}:${row['slot_number'] ?? 1}').toSet();
    var pageNumber = 1;
    var slotNumber = 1;
    while (occupied.contains('$pageNumber:$slotNumber')) {
      slotNumber++;
      if (slotNumber > 9) { pageNumber++; slotNumber = 1; }
    }

    // Keep the database mutation separate from the subsequent screen refresh.
    try {
      final inserted = await _repo.addCardToBinder(
        binderId: widget.binder['id'].toString(),
        collectionCardId: selected['id'].toString(),
        pageNumber: pageNumber,
        slotNumber: slotNumber,
      );
      // Bewaar de echte database-ID en de gekozen kaart direct in de lokale UI-state.
      final newRow = <String, dynamic>{
        ...inserted,
        'collection_card_id': selected['id'],
        'page_number': pageNumber,
        'slot_number': slotNumber,
        'collection_cards': selected,
      };
      setState(() {
        _selectedPage = pageNumber;
        _cards = Future.value([...existing, newRow]
          ..sort((a, b) {
            final pageCompare = (int.tryParse(a['page_number'].toString()) ?? 1)
                .compareTo(int.tryParse(b['page_number'].toString()) ?? 1);
            if (pageCompare != 0) return pageCompare;
            return (int.tryParse(a['slot_number'].toString()) ?? 1)
                .compareTo(int.tryParse(b['slot_number'].toString()) ?? 1);
          }));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Toevoegen aan database mislukt: $e')),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kaart direct aan je binder toegevoegd.')),
      );
    }
  }

  Future<void> _removeCard(Map<String, dynamic> row) async {
    final card = row['collection_cards'];
    final name = card is Map ? (card['name']?.toString() ?? 'deze kaart') : 'deze kaart';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _binderPanel,
        title: const Text('Kaart uit binder verwijderen?'),
        content: Text('$name wordt alleen uit deze binder verwijderd. Je collectie blijft intact.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuleren')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Verwijderen')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _repo.removeCardFromBinder(row['id'].toString());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verwijderen uit database mislukt: $e')),
        );
      }
      return;
    }

    if (!mounted) return;
    // Verwijder de binderregel meteen uit de zichtbare lijst; collectiekaart blijft bestaan.
    final currentRows = await _cards;
    if (!mounted) return;
    setState(() {
      _cards = Future.value(currentRows
          .where((item) => item['id']?.toString() != row['id']?.toString())
          .toList());
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kaart direct uit binder verwijderd; je collectie is behouden.')),
    );
  }

  Future<void> _moveCard(Map<String, dynamic> row) async {
    try {
      final rows = await _repo.getBinderCards(widget.binder['id'].toString());
      final occupied = rows
          .where((item) => item['id']?.toString() != row['id']?.toString())
          .map((item) => '${item['page_number'] ?? 1}:${item['slot_number'] ?? 1}')
          .toSet();
      var page = 1;
      var slot = 1;
      while (occupied.contains('$page:$slot')) {
        slot++;
        if (slot > 9) { page++; slot = 1; }
      }
      final currentPage = int.tryParse(row['page_number']?.toString() ?? '') ?? 1;
      final currentSlot = int.tryParse(row['slot_number']?.toString() ?? '') ?? 1;
      if (page == currentPage && slot == currentSlot) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Deze kaart staat al op de eerste vrije plek.')),
        );
        return;
      }
      final currentRows = await _cards;
      await _repo.moveCardInBinder(
        binderCardId: row['id'].toString(),
        pageNumber: page,
        slotNumber: slot,
      );
      if (!mounted) return;
      final updatedRows = currentRows.map((item) {
        if (item['id']?.toString() != row['id']?.toString()) return item;
        return <String, dynamic>{
          ...item,
          'page_number': page,
          'slot_number': slot,
        };
      }).toList();
      setState(() {
        _selectedPage = page;
        _cards = Future.value(updatedRows);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kaart verplaatst naar pagina $page, vakje $slot.'),
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verplaatsen mislukt: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF080D17),
    appBar: AppBar(title: Text(widget.binder['name']?.toString() ?? 'Binder')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _cards,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('Binder laden mislukt: ${snapshot.error}'));
        final rows = snapshot.data ?? const <Map<String, dynamic>>[];
        final pagesInUse = rows.fold<int>(1, (maxPage, row) {
          final page = int.tryParse(row['page_number']?.toString() ?? '') ?? 1;
          return page > maxPage ? page : maxPage;
        });
        final visiblePage = _selectedPage.clamp(1, pagesInUse);
        final cardsOnVisiblePage = rows.where((row) =>
          (int.tryParse(row['page_number']?.toString() ?? '') ?? 1) == visiblePage).length;
        return ListView(padding: const EdgeInsets.all(20), children: [
          Container(height: 140, decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: const LinearGradient(colors: [Color(0xFF334E7E), _binderPanel])),
            child: const Center(child: Icon(Icons.auto_stories, size: 58, color: Colors.white))),
          const SizedBox(height: 16),
          Text(_gameLabel(widget.binder['game']?.toString() ?? ''), style: const TextStyle(color: _binderGold, fontWeight: FontWeight.w700)),
          Text('${rows.length} kaarten', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (cardsOnVisiblePage / 9).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: _binderLine,
              valueColor: const AlwaysStoppedAnimation<Color>(_binderGold),
            ),
          ),
          const SizedBox(height: 5),
          Text("$cardsOnVisiblePage van 9 vakjes gevuld op pagina $visiblePage • $pagesInUse pagina's in gebruik",
              style: const TextStyle(color: _binderMuted, fontSize: 11)),
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: _addCard, icon: const Icon(Icons.add_card), label: const Text('Kaart uit collectie toevoegen')),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(14), border: Border.all(color: _binderLine)),
            child: Row(children: [
              IconButton(
                tooltip: 'Vorige pagina',
                onPressed: visiblePage > 1 ? () => setState(() => _selectedPage = visiblePage - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(child: Center(child: Text('Pagina $visiblePage van $pagesInUse', style: const TextStyle(fontWeight: FontWeight.w700)))),
              IconButton(
                tooltip: 'Volgende pagina',
                onPressed: visiblePage < pagesInUse ? () => setState(() => _selectedPage = visiblePage + 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Deze binder is nog leeg. Voeg kaarten toe vanuit je collectie.', textAlign: TextAlign.center, style: TextStyle(color: _binderMuted))),
          _buildBinderPage(rows, pageNumber: visiblePage, game: _gameLabel(widget.binder['game']?.toString() ?? ''), onRemove: _removeCard, onMove: _moveCard),
        ]);
      },
    ),
  );
}
