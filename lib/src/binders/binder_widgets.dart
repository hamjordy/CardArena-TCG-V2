import 'package:flutter/material.dart';

const _binderPanel = Color(0xFF111C30);
const _binderLine = Color(0xFF344A68);
const _binderBlue = Color(0xFF2868FF);
const _binderMuted = Color(0xFF91A2B8);
const _binderGold = Color(0xFFE2C36C);

class _BinderRecord {
  _BinderRecord(this.name, this.game, this.subtitle, this.cover);
  final String name;
  final String game;
  final String subtitle;
  final Color cover;
}

class _BindersPage extends StatefulWidget {
  const _BindersPage();
  @override
  State<_BindersPage> createState() => _BindersPageState();
}

class _BindersPageState extends State<_BindersPage> {
  final List<_BinderRecord> _binders = [];
  String _filter = 'Alle';

  Future<void> _createBinder() async {
    final name = TextEditingController();
    String game = 'Pokémon';
    final result = await showDialog<_BinderRecord>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        backgroundColor: _binderPanel,
        title: const Text('Nieuwe binder'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Naam van je binder', hintText: 'Bijv. Mijn Pokémon collectie')),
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuleren')),
          FilledButton(onPressed: () {
            final value = name.text.trim();
            if (value.isNotEmpty) Navigator.pop(context, _BinderRecord(value, game, '0 kaarten', const Color(0xFF334E7E)));
          }, child: const Text('Binder maken')),
        ],
      )),
    );
    name.dispose();
    if (result != null && mounted) setState(() => _binders.add(result));
  }

  void _openBinder(_BinderRecord binder) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _BinderDetailPage(binder: binder)));
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
    SliverPadding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), sliver: SliverList(delegate: SliverChildListDelegate([
      Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('JOUW COLLECTIE', style: TextStyle(color: _binderGold, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
          SizedBox(height: 5), Text('Mijn binders', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        ])),
        FilledButton.icon(onPressed: _createBinder, icon: const Icon(Icons.add), label: const Text('Nieuwe')),
      ]),
      const SizedBox(height: 18),
      const Text('Organiseer je kaarten in digitale mappen. Geef elke binder een eigen naam, spel en later een persoonlijke cover en indeling.', style: TextStyle(color: _binderMuted, height: 1.5)),
      const SizedBox(height: 20),
      Wrap(spacing: 8, children: [
        for (final item in ['Alle', 'Pokémon', 'One Piece', 'Overig'])
          ChoiceChip(label: Text(item), selected: _filter == item, onSelected: (_) => setState(() => _filter = item)),
      ]),
      const SizedBox(height: 16),
      if (_binders.isEmpty)
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(22), border: Border.all(color: _binderLine)),
          child: Column(children: [
            Container(width: 76, height: 76, decoration: BoxDecoration(color: const Color(0xFF1C2C47), borderRadius: BorderRadius.circular(22)), child: const Icon(Icons.auto_stories, size: 38, color: _binderGold)),
            const SizedBox(height: 16),
            const Text('Jouw eerste binder', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Maak aparte binders voor je sets, favoriete kaarten, ruilkaarten of complete kaartspellen.', textAlign: TextAlign.center, style: TextStyle(color: _binderMuted, height: 1.45)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: _createBinder, icon: const Icon(Icons.add), label: const Text('Maak je eerste binder')),
          ]))
      else
        ..._binders.where((b) => _filter == 'Alle' || (_filter == 'Overig' ? !['Pokémon','One Piece'].contains(b.game) : b.game == _filter)).map((binder) =>
          Padding(padding: const EdgeInsets.only(bottom: 13), child: InkWell(
            onTap: () => _openBinder(binder),
            borderRadius: BorderRadius.circular(20),
            child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(20), border: Border.all(color: _binderLine)),
              child: Row(children: [
                Container(width: 66, height: 82, decoration: BoxDecoration(gradient: LinearGradient(colors: [binder.cover, const Color(0xFF101A2C)]), borderRadius: BorderRadius.circular(12), border: Border.all(color: _binderLine)),
                  child: const Icon(Icons.auto_stories, color: Colors.white, size: 30)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(binder.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 4), Text(binder.game, style: const TextStyle(color: _binderGold, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5), Text(binder.subtitle, style: const TextStyle(color: _binderMuted, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right, color: _binderMuted),
              ]),
            ),
          ))),
      const SizedBox(height: 18),
      const Text('Alles voor je binder', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      const _BinderFeature(icon: Icons.palette_outlined, title: 'Eigen covers en thema’s', subtitle: 'Geef elke binder een persoonlijke uitstraling.'),
      const _BinderFeature(icon: Icons.grid_view_rounded, title: 'Pagina’s en kaartposities', subtitle: 'Bepaal de indeling en orden je kaarten per pagina.'),
      const _BinderFeature(icon: Icons.filter_alt_outlined, title: 'Slimme filters', subtitle: 'Filter op set, taal, zeldzaamheid, variant en conditie.'),
      const _BinderFeature(icon: Icons.query_stats, title: 'Voortgang en waarde', subtitle: 'Bekijk setvoltooiing, ontbrekende kaarten en EUR-waarde.'),
      const _BinderFeature(icon: Icons.swap_horiz, title: 'Ruilen en delen', subtitle: 'Markeer ruilkaarten en bereid veilig delen/exporteren voor.'),
    ]))),
  ]);
}

class _BinderFeature extends StatelessWidget {
  const _BinderFeature({required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 3),
    leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF1A2A43), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _binderGold, size: 21)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
    subtitle: Text(subtitle, style: const TextStyle(color: _binderMuted, fontSize: 12)),
  );
}

class _BinderDetailPage extends StatelessWidget {
  const _BinderDetailPage({required this.binder});
  final _BinderRecord binder;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF080D17),
    appBar: AppBar(title: Text(binder.name)),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(height: 170, decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [binder.cover, _binderPanel])),
        child: const Center(child: Icon(Icons.auto_stories, size: 58, color: Colors.white))),
      const SizedBox(height: 18),
      Text(binder.game, style: const TextStyle(color: _binderGold, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4), const Text('0 kaarten', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
      const SizedBox(height: 18),
      const Wrap(spacing: 8, runSpacing: 8, children: [
        _BinderAction(label: 'Kaarten toevoegen', icon: Icons.add_card),
        _BinderAction(label: 'Pagina’s beheren', icon: Icons.grid_view),
        _BinderAction(label: 'Filters', icon: Icons.filter_alt_outlined),
        _BinderAction(label: 'Delen / exporteren', icon: Icons.ios_share),
      ]),
      const SizedBox(height: 22),
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: _binderPanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: _binderLine)),
        child: const Column(children: [
          Icon(Icons.collections_bookmark_outlined, size: 38, color: _binderMuted),
          SizedBox(height: 10), Text('Deze binder is nog leeg', style: TextStyle(fontWeight: FontWeight.w800)),
          SizedBox(height: 5), Text('Voeg kaarten toe via zoeken of de Valo AI-scanner. Elke kaart wordt eerst gecontroleerd.', textAlign: TextAlign.center, style: TextStyle(color: _binderMuted)),
        ])),
    ]),
  );
}

class _BinderAction extends StatelessWidget {
  const _BinderAction({required this.label, required this.icon});
  final String label; final IconData icon;
  @override
  Widget build(BuildContext context) => Chip(avatar: Icon(icon, size: 17), label: Text(label));
}
