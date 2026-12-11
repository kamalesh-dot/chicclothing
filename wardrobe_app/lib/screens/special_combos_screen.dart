import 'package:flutter/material.dart';

import '../engine/planner.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/outfit_card.dart';

/// Outfits the user explicitly favourited with the heart on any outfit card.
class SpecialCombosScreen extends StatelessWidget {
  const SpecialCombosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Special combos')),
      body: ListenableBuilder(
        listenable: Store.I,
        builder: (context, _) {
          final list = Store.I.saved;
          if (list.isEmpty) {
            return const EmptyState('Tap the heart on any outfit to keep it here. Only outfits you save appear in this list.', icon: '❤️');
          }
          return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text('${list.length} favourite ${list.length == 1 ? 'combination' : 'combinations'}', style: const TextStyle(color: kMuted, fontSize: 13)),
            ),
            for (final o in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SavedCard(o),
              ),
          ]);
        },
      ),
    );
  }
}

class _SavedCard extends StatefulWidget {
  const _SavedCard(this.o);
  final SavedOutfit o;

  @override
  State<_SavedCard> createState() => _SavedCardState();
}

class _SavedCardState extends State<_SavedCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final occ = Store.I.occasionById(o.occasionId);
    final items = o.itemIds.map(Store.I.itemById).whereType<Item>().toList();
    final sug = suggestionFromIds(Store.I.items, occ, o.itemIds, season: Store.I.season);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(occ.emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                final n = await promptText(context, 'Rename combo', initial: o.name);
                if (n != null && n.isNotEmpty) Store.I.renameSaved(o, n);
              },
              child: Text(o.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          if (sug != null) Text('${sug.score.round()}', style: TextStyle(color: scoreColor(sug.score), fontWeight: FontWeight.w800, fontSize: 16)),
          IconButton(
            tooltip: 'Remove from Special Combos',
            icon: const Icon(Icons.favorite, color: kRed),
            onPressed: () => Store.I.deleteSaved(o),
          ),
        ]),
        Text('${occ.name} · ${o.wornCount == 0 ? 'Not worn yet' : 'Worn ${o.wornCount}×'}', style: const TextStyle(color: kMuted, fontSize: 12)),
        const SizedBox(height: 10),
        OutfitThumbs(o.itemIds, size: 72),
        if (_open) ...[
          const SizedBox(height: 10),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• ${it.title}  (${it.category}, ${it.colorName})', style: const TextStyle(color: kMuted, fontSize: 12)),
            ),
          if (sug != null)
            for (final r in sug.reasons)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 2, right: 6), child: Icon(Icons.check, size: 14, color: kAccent)),
                  Expanded(child: Text(r, style: const TextStyle(color: kMuted, fontSize: 13, height: 1.3))),
                ]),
              ),
        ],
        const SizedBox(height: 6),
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
          TextButton.icon(
            icon: Icon(_open ? Icons.expand_less : Icons.expand_more, size: 18),
            label: Text(_open ? 'Hide details' : 'Details'),
            onPressed: () => setState(() => _open = !_open),
          ),
        ]),
      ]),
    );
  }
}
