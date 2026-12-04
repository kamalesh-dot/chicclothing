import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'item_edit.dart';
import 'outfits_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final item = Store.I.itemById(itemId);
        if (item == null) return Scaffold(appBar: AppBar(), body: const EmptyState('This item was deleted.'));
        final file = Store.I.photoFile(item);
        final cpw = item.price > 0 ? money(item.price / (item.wornCount == 0 ? 1 : item.wornCount)) : null;
        final usedIn = Store.I.saved.where((o) => o.itemIds.contains(item.id)).length;
        return Scaffold(
          appBar: AppBar(
            title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                icon: Icon(item.favorite ? Icons.favorite : Icons.favorite_border, color: item.favorite ? kRed : null),
                onPressed: () => Store.I.toggleFavorite(item),
              ),
              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => go(context, ItemEditScreen(item: item))),
            ],
          ),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), children: [
            GestureDetector(
              onTap: file == null ? null : () => showPhoto(context, file),
              child: Container(
                height: 320,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
                child: ItemPhoto(item, emojiSize: 80),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill('${item.emoji} ${item.category}'),
              Pill(item.colorName, color: colorOf(item.colorName).computeLuminance() < 0.12 ? kMuted : colorOf(item.colorName)),
              Pill(item.pattern, color: kMuted),
              Pill(formalityLabels[item.formality] ?? '', color: kMuted),
              for (final s in item.seasons) Pill('${seasonEmoji[s]} ${seasonLabels[s]}', color: kMuted),
              for (final s in item.styles) Pill(s, color: kMuted),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: StatTile(label: 'Worn', value: '${item.wornCount}×', sub: lastWornLabel(item.lastWorn))),
              const SizedBox(width: 8),
              Expanded(child: StatTile(label: 'Cost per wear', value: cpw ?? '–', sub: item.price > 0 ? 'Paid ${money(item.price)}' : 'Add a price')),
              const SizedBox(width: 8),
              Expanded(child: StatTile(label: 'Saved outfits', value: '$usedIn')),
            ]),
            if (item.brand.isNotEmpty || item.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (item.brand.isNotEmpty) Text('Brand: ${item.brand}'),
                  if (item.notes.isNotEmpty) Padding(padding: EdgeInsets.only(top: item.brand.isNotEmpty ? 6 : 0), child: Text(item.notes, style: const TextStyle(color: kMuted))),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            if (item.slot != 'accessory')
              FilledButton.icon(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Style this item'),
                onPressed: () => go(context, StyleItemScreen(item: item)),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Mark as worn today'),
              onPressed: () {
                Store.I.markWorn([item.id], 'casual');
                toast(context, 'Logged. ${item.title} worn ${item.wornCount}×');
              },
            ),
          ]),
        );
      },
    );
  }
}
