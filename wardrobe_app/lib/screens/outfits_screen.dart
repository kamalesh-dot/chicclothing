import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/outfit_engine.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'item_detail.dart';

class OutfitsScreen extends StatelessWidget {
  const OutfitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Outfits'),
          bottom: const TabBar(
            indicatorColor: kAccent,
            labelColor: kAccent,
            unselectedLabelColor: kMuted,
            tabs: [Tab(text: 'Suggest'), Tab(text: 'Saved'), Tab(text: 'History')],
          ),
        ),
        body: const TabBarView(children: [SuggestionView(), _SavedTab(), _HistoryTab()]),
      ),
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
      body: SuggestionView(anchor: item),
    );
  }
}

// ------------------------------------------------------------- suggestions --

class SuggestionView extends StatefulWidget {
  const SuggestionView({super.key, this.anchor});
  final Item? anchor;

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

  @override
  void initState() {
    super.initState();
    _occId = 'college';
    final a = widget.anchor;
    if (a != null) {
      for (final o in Store.I.allOccasions) {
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
        final occs = Store.I.allOccasions;
        final o = _occasion;
        return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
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
                              if (_occId == x.id) _occId = 'college';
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
              ActionChip(avatar: const Icon(Icons.add, size: 16), label: const Text('Custom'), onPressed: _addCustom),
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

// ------------------------------------------------------------- outfit card --

class OutfitCard extends StatefulWidget {
  const OutfitCard({super.key, required this.suggestion, required this.occasion, required this.season, this.style});
  final OutfitSuggestion suggestion;
  final Occasion occasion;
  final String? season;
  final String? style;

  @override
  State<OutfitCard> createState() => _OutfitCardState();
}

class _OutfitCardState extends State<OutfitCard> {
  late OutfitSuggestion _s = widget.suggestion;

  Future<void> _swap(Item current) async {
    final all = Store.I.items;
    final slot = current.slot;
    if (slot == 'accessory') {
      go(context, ItemDetailScreen(itemId: current.id));
      return;
    }
    final options = <_SwapOption>[];
    for (final c in eligible(all, widget.occasion, slot)) {
      if (c.id == current.id) continue;
      final next = _rebuild(slot, c);
      options.add(_SwapOption(c, next));
    }
    if (slot == 'layer') options.add(_SwapOption(null, _rebuild('layer', null)));
    options.sort((a, b) => b.result.score.compareTo(a.result.score));
    if (options.isEmpty) {
      toast(context, 'No other ${slotLabels[slot]!.toLowerCase()} fit this occasion.');
      return;
    }
    final picked = await showModalBottomSheet<_SwapOption>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (ctx, controller) => ListView(controller: controller, padding: const EdgeInsets.only(bottom: 20), children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Swap ${current.title}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          for (final o in options)
            ListTile(
              leading: o.item == null
                  ? const SizedBox(width: 48, height: 48, child: Icon(Icons.layers_clear_outlined))
                  : ItemThumb(o.item!, size: 48, radius: 8),
              title: Text(o.item == null ? 'No layer' : o.item!.title),
              subtitle: Text(o.item == null ? 'Wear without a ${current.category.toLowerCase()}' : '${o.item!.category} · ${o.item!.colorName}'),
              trailing: Text('${o.result.score.round()}', style: TextStyle(color: scoreColor(o.result.score), fontWeight: FontWeight.w800, fontSize: 16)),
              onTap: () => Navigator.pop(ctx, o),
            ),
        ]),
      ),
    );
    if (picked != null) setState(() => _s = picked.result);
  }

  OutfitSuggestion _rebuild(String slot, Item? replacement) {
    return buildSuggestion(
      all: Store.I.items,
      occasion: widget.occasion,
      top: slot == 'top' ? replacement! : _s.top,
      bottom: slot == 'bottom' ? replacement! : _s.bottom,
      shoes: slot == 'shoes' ? replacement! : _s.shoes,
      layer: slot == 'layer' ? replacement : _s.layer,
      season: widget.season,
      style: widget.style,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final saved = Store.I.isSaved(_s.itemIds);
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ScoreRing(value: _s.score / 100, label: '${_s.score.round()}', size: 46, color: scoreColor(_s.score)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${widget.occasion.emoji} ${widget.occasion.name}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Pill('${styleEmoji[_s.style] ?? ''} ${_s.style}'),
                ]),
              ),
              IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save outfit',
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: saved ? kAccent : null),
                onPressed: () {
                  if (saved) {
                    Store.I.unsaveOutfit(_s.itemIds);
                  } else {
                    Store.I.saveOutfit(widget.occasion.id, _s.itemIds);
                    toast(context, 'Saved to your outfits');
                  }
                },
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: 112,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final it in _s.items)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => _swap(it),
                      onLongPress: () => go(context, ItemDetailScreen(itemId: it.id)),
                      child: SizedBox(
                        width: 78,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Stack(children: [
                            ItemThumb(it, size: 78),
                            if (it.slot != 'accessory')
                              const Positioned(
                                right: 4,
                                bottom: 4,
                                child: CircleAvatar(radius: 9, backgroundColor: Color(0xAA000000), child: Icon(Icons.swap_horiz, size: 12, color: Colors.white)),
                              ),
                          ]),
                          const SizedBox(height: 4),
                          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, height: 1.2)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            for (final r in _s.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 2, right: 6), child: Icon(Icons.check, size: 14, color: kAccent)),
                  Expanded(child: Text(r, style: const TextStyle(color: kMuted, fontSize: 13, height: 1.3))),
                ]),
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Wear today'),
                  onPressed: () {
                    Store.I.markWorn(_s.itemIds, widget.occasion.id);
                    toast(context, 'Logged for today. Enjoy the look!');
                  },
                ),
              ),
            ]),
            const Padding(padding: EdgeInsets.only(top: 6), child: Text('Tap a piece to swap it. Long-press to open it.', style: TextStyle(color: kMuted, fontSize: 11))),
          ]),
        );
      },
    );
  }
}

class _SwapOption {
  _SwapOption(this.item, this.result);
  final Item? item;
  final OutfitSuggestion result;
}

// ------------------------------------------------------------------- saved --

class _OutfitThumbs extends StatelessWidget {
  const _OutfitThumbs(this.itemIds);
  final List<String> itemIds;

  @override
  Widget build(BuildContext context) {
    final items = itemIds.map(Store.I.itemById).whereType<Item>().toList();
    return SizedBox(
      height: 64,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(onTap: () => go(context, ItemDetailScreen(itemId: it.id)), child: ItemThumb(it, size: 64, radius: 10)),
          ),
      ]),
    );
  }
}

class _SavedTab extends StatelessWidget {
  const _SavedTab();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final list = Store.I.saved;
        if (list.isEmpty) return const EmptyState('Tap the bookmark on an outfit idea to keep it here.', icon: '🔖');
        return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
          for (final o in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(Store.I.occasionById(o.occasionId).emoji, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final n = await promptText(context, 'Rename outfit', initial: o.name);
                          if (n != null && n.isNotEmpty) Store.I.renameSaved(o, n);
                        },
                        child: Text(o.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    Text(o.wornCount == 0 ? 'Not worn yet' : 'Worn ${o.wornCount}×', style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
                  const SizedBox(height: 10),
                  _OutfitThumbs(o.itemIds),
                  const SizedBox(height: 8),
                  Row(children: [
                    TextButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Wear today'),
                      onPressed: () {
                        Store.I.markWorn(o.itemIds, o.occasionId);
                        toast(context, 'Logged for today');
                      },
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () async {
                        if (await confirm(context, 'Remove this saved outfit?')) Store.I.deleteSaved(o);
                      },
                    ),
                  ]),
                ]),
              ),
            ),
        ]);
      },
    );
  }
}

// ----------------------------------------------------------------- history --

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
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
                    _OutfitThumbs(l.itemIds),
                  ]),
                ),
              ),
          ],
        ]);
      },
    );
  }
}
