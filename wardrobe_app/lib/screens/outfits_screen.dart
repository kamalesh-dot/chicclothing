import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/outfit_engine.dart';
import '../models.dart';
import '../nav.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/outfit_card.dart';
import 'planner_screen.dart';
import 'special_combos_screen.dart';
import 'trip_screen.dart';

export '../widgets/outfit_card.dart';

// -------------------------------------------------------------------- hub --

/// The Outfits tab: one card per category.
class OutfitsScreen extends StatelessWidget {
  const OutfitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outfits')),
      body: ListenableBuilder(
        listenable: Store.I,
        builder: (context, _) {
          final empty = Store.I.items.isEmpty;
          final cards = <_HubCard>[
            _HubCard('🎓', 'College wear', '6-day planner, formal on Wednesday', () => go(context, const WeekPlannerScreen.college())),
            _HubCard('💼', 'Office wear', '7-day planner, 3 formal days', () => go(context, const WeekPlannerScreen.office())),
            _HubCard('🌆', 'Casual outing', 'Friends, shopping and weekends', () => go(context, const CategoryScreen(occasionId: 'casual', title: 'Casual outing'))),
            _HubCard('⚪', 'Minimal style', 'Neutral, clean and simple', () => go(context, const CategoryScreen(occasionId: 'minimal', title: 'Minimal style'))),
            _HubCard('🪔', 'Ethnic wear', 'Veshti looks with a bracelet', () => go(context, const CategoryScreen(occasionId: 'ethnic', title: 'Ethnic wear'))),
            _HubCard('🧳', 'Trip packing', 'Day-wise outfits and a checklist', () => go(context, const TripScreen())),
            _HubCard('❤️', 'Special combos', '${Store.I.saved.length} saved', () => go(context, const SpecialCombosScreen())),
            _HubCard('🧩', 'Capsule wardrobe', 'Plan a small, flexible wardrobe', () => homeTab.value = 2),
          ];
          return ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 40), children: [
            if (empty)
              const AppCard(
                child: Row(children: [
                  Text('👕', style: TextStyle(fontSize: 26)),
                  SizedBox(width: 12),
                  Expanded(child: Text('Add your clothes in the Wardrobe tab first. Every category below is built from your own pieces.', style: TextStyle(color: kMuted, height: 1.35))),
                ]),
              ),
            if (empty) const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.18,
              children: [for (final c in cards) _HubTile(c)],
            ),
            const SectionHeader('More'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(
                  leading: const Text('🎉', style: TextStyle(fontSize: 22)),
                  title: const Text('Other occasions'),
                  subtitle: const Text('Party, date night, interview, gym and your own'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => go(context, const _OtherOccasionsScreen()),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Text('📅', style: TextStyle(fontSize: 22)),
                  title: const Text('Wear history'),
                  subtitle: Text(Store.I.logs.isEmpty ? 'Nothing logged yet' : '${plural(Store.I.logs.length, 'outfit')} logged'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => go(context, const HistoryScreen()),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class _HubCard {
  _HubCard(this.emoji, this.title, this.subtitle, this.onTap);
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _HubTile extends StatelessWidget {
  const _HubTile(this.c);
  final _HubCard c;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: c.onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(c.emoji, style: const TextStyle(fontSize: 30)),
        const Spacer(),
        Text(c.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(c.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 12, height: 1.25)),
      ]),
    );
  }
}

/// One focused category (casual outing, minimal, ethnic).
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key, required this.occasionId, required this.title});
  final String occasionId;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SuggestionView(occasionFilter: (o) => o.id == occasionId),
    );
  }
}

class _OtherOccasionsScreen extends StatelessWidget {
  const _OtherOccasionsScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Other occasions')),
      body: SuggestionView(occasionFilter: (o) => !o.hidden && !categoryOccasionIds.contains(o.id), allowCustom: true),
    );
  }
}

/// Style one piece: shows outfits that include it.
class StyleItemScreen extends StatelessWidget {
  const StyleItemScreen({super.key, required this.item});
  final Item item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Style: ${item.title}', maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SuggestionView(anchor: item, allowCustom: true),
    );
  }
}

// ------------------------------------------------------------- suggestions --

class SuggestionView extends StatefulWidget {
  const SuggestionView({super.key, this.anchor, this.occasionFilter, this.allowCustom = false, this.limit = 6});
  final Item? anchor;

  /// Which occasions to offer. Default: every visible occasion.
  final bool Function(Occasion)? occasionFilter;
  final bool allowCustom;
  final int limit;

  @override
  State<SuggestionView> createState() => _SuggestionViewState();
}

class _SuggestionViewState extends State<SuggestionView> {
  late String _occId;
  String? _style;
  String? _seasonOverride;
  List<OutfitSuggestion> _results = [];
  Set<String> _seen = {};
  String _sig = '';

  List<Occasion> get _occs {
    final f = widget.occasionFilter ?? (Occasion o) => !o.hidden;
    final list = Store.I.allOccasions.where(f).toList();
    return list.isEmpty ? [Store.I.allOccasions.first] : list;
  }

  @override
  void initState() {
    super.initState();
    final occs = _occs;
    _occId = occs.first.id;
    final a = widget.anchor;
    if (a != null) {
      for (final o in occs) {
        if (occasionAllows(o, a)) {
          _occId = o.id;
          break;
        }
      }
    }
  }

  Occasion get _occasion => Store.I.occasionById(_occId);
  String get _season => _seasonOverride ?? Store.I.season;

  void _generate({bool shuffle = false}) {
    var res = generateOutfits(
      all: Store.I.items,
      occasion: _occasion,
      style: _style,
      season: _season,
      anchor: widget.anchor,
      limit: widget.limit,
      jitter: shuffle ? 8 : 0,
      avoid: shuffle ? _seen : const <String>{},
      seed: shuffle ? DateTime.now().millisecondsSinceEpoch : null,
    );
    if (shuffle && res.isEmpty && _seen.isNotEmpty) {
      _seen = {};
      res = generateOutfits(
        all: Store.I.items,
        occasion: _occasion,
        style: _style,
        season: _season,
        anchor: widget.anchor,
        limit: widget.limit,
        jitter: 8,
        seed: DateTime.now().millisecondsSinceEpoch,
      );
    }
    setState(() {
      _results = res;
      _seen = shuffle ? {..._seen, ...res.map((e) => e.key)} : res.map((e) => e.key).toSet();
    });
  }

  Future<void> _addCustom() async {
    final name = TextEditingController();
    var emoji = '✨';
    var range = const RangeValues(2, 4);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Custom occasion'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'e.g. Wedding, Temple visit')),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (final e in ['✨', '💍', '🛕', '🎂', '🍽️', '🎬', '🏖️', '🎤', '🏔️', '🛍️'])
                  GestureDetector(
                    onTap: () => setS(() => emoji = e),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: emoji == e ? kAccent : kBorder),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
              ]),
              const SizedBox(height: 14),
              Text('Dress level: ${formalityLabels[range.start.round()]} to ${formalityLabels[range.end.round()]}', style: const TextStyle(color: kMuted, fontSize: 13)),
              RangeSlider(
                values: range,
                min: 1,
                max: 5,
                divisions: 4,
                onChanged: (v) => setS(() => range = v),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final lo = range.start.round();
    final hi = range.end.round();
    final c = CustomOccasion(id: newId(), name: name.text.trim(), emoji: emoji, minF: lo, maxF: hi, idealF: ((lo + hi) / 2).round());
    Store.I.addCustomOccasion(c);
    _occId = c.id;
    _generate();
  }

  String _emptyMessage() {
    final o = _occasion;
    final a = widget.anchor;
    if (a != null && !occasionAllows(o, a)) {
      return 'This piece does not suit ${o.name.toLowerCase()}. Try another occasion.';
    }
    if (o.id == 'ethnic' && !Store.I.items.any((i) => i.category == 'Veshti')) {
      return 'Add a Veshti (under Traditional wear) to your wardrobe to see ethnic looks with shirts, tees or kurtas, plus a bracelet.';
    }
    final c = eligibleCounts(Store.I.items, o);
    final missing = <String>[];
    if ((c['top'] ?? 0) == 0) missing.add('tops');
    if ((c['bottom'] ?? 0) == 0) missing.add('bottoms');
    if ((c['shoes'] ?? 0) == 0) missing.add('shoes');
    if (missing.isNotEmpty) {
      return 'No suitable ${missing.join(', ')} for ${o.name.toLowerCase()} yet.\n'
          '${o.name} needs ${formalityLabels[o.minF]?.toLowerCase()} to ${formalityLabels[o.maxF]?.toLowerCase()} pieces. '
          'Open the Capsule tab to see what to buy.';
    }
    if (_style != null) return 'No outfit matches the $_style style. Try "Any style".';
    return 'No outfits found. Try adding more pieces.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final sig = '${Store.I.items.length}-${Store.I.seasonMode}-${Store.I.customs.length}';
        if (sig != _sig) {
          _sig = sig;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _generate();
          });
        }
        final occs = _occs;
        if (!occs.any((x) => x.id == _occId)) _occId = occs.first.id;
        final o = _occasion;
        return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
          if (occs.length > 1 || widget.allowCustom)
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final x in occs)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onLongPress: x.custom
                          ? () async {
                              if (await confirm(context, 'Delete the "${x.name}" occasion?')) {
                                Store.I.deleteCustomOccasion(x.id);
                                if (_occId == x.id) _occId = _occs.first.id;
                                _generate();
                              }
                            }
                          : null,
                      child: ChoiceChip(
                        label: Text('${x.emoji} ${x.name}'),
                        selected: _occId == x.id,
                        onSelected: (_) {
                          _occId = x.id;
                          _generate();
                        },
                      ),
                    ),
                  ),
                if (widget.allowCustom) ActionChip(avatar: const Icon(Icons.add, size: 16), label: const Text('Custom'), onPressed: _addCustom),
              ]),
            ),
          const SizedBox(height: 6),
          Text(o.blurb, style: const TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: PopupMenuButton<String>(
                onSelected: (v) {
                  _style = v == 'any' ? null : v;
                  _generate();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'any', child: Text('Any style')),
                  for (final s in allStyles) PopupMenuItem(value: s, child: Text('${styleEmoji[s]} $s')),
                ],
                child: _FilterButton(icon: Icons.palette_outlined, label: _style ?? 'Any style'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PopupMenuButton<String>(
                onSelected: (v) {
                  _seasonOverride = v == 'auto' ? null : v;
                  _generate();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'auto', child: Text('Auto (${seasonLabels[Store.I.season]})')),
                  for (final s in allSeasons) PopupMenuItem(value: s, child: Text('${seasonEmoji[s]} ${seasonLabels[s]}')),
                ],
                child: _FilterButton(
                  icon: Icons.thermostat,
                  label: '${seasonEmoji[_season]} ${seasonLabels[_season]}${_seasonOverride == null ? ' (auto)' : ''}',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: _results.isEmpty ? null : () => _generate(shuffle: true),
              icon: const Icon(Icons.shuffle, size: 18),
              label: const Text('Shuffle'),
            ),
          ]),
          const SizedBox(height: 8),
          if (Store.I.items.isEmpty)
            const EmptyState('Add some clothes in the Wardrobe tab, then come back for outfit ideas.', icon: '🧥')
          else if (_results.isEmpty)
            EmptyState(_emptyMessage(), icon: '🤔')
          else
            for (final s in _results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutfitCard(key: ValueKey('${_occId}_${s.key}'), suggestion: s, occasion: o, season: _season, style: _style),
              ),
        ]);
      },
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBorder)),
      child: Row(children: [
        Icon(icon, size: 16, color: kMuted),
        const SizedBox(width: 6),
        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
        const Icon(Icons.arrow_drop_down, size: 18, color: kMuted),
      ]),
    );
  }
}

// ----------------------------------------------------------------- history --

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wear history')),
      body: ListenableBuilder(
        listenable: Store.I,
        builder: (context, _) {
          final logs = Store.I.logs;
          if (logs.isEmpty) return const EmptyState('Tap "Wear today" on an outfit to start your wear history.', icon: '📅');
          final byDay = <int, List<WearLog>>{};
          for (final l in logs) {
            byDay.putIfAbsent(l.day, () => []).add(l);
          }
          final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
          return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
            for (final d in days) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                child: Text(fmtDayKey(d), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
              for (final l in byDay[d]!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('${Store.I.occasionById(l.occasionId).emoji} ${Store.I.occasionById(l.occasionId).name}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => Store.I.removeLog(l),
                        ),
                      ]),
                      OutfitThumbs(l.itemIds),
                    ]),
                  ),
                ),
            ],
          ]);
        },
      ),
    );
  }
}
