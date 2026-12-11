import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/outfit_engine.dart';
import '../models.dart';
import '../screens/item_detail.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

/// Row of small photos for a saved or logged outfit.
class OutfitThumbs extends StatelessWidget {
  const OutfitThumbs(this.itemIds, {super.key, this.size = 64});
  final List<String> itemIds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final items = itemIds.map(Store.I.itemById).whereType<Item>().toList();
    return SizedBox(
      height: size,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(onTap: () => go(context, ItemDetailScreen(itemId: it.id)), child: ItemThumb(it, size: size, radius: 10)),
          ),
      ]),
    );
  }
}

/// One outfit idea: pieces, why it works, a favourite heart and a swap sheet.
class OutfitCard extends StatefulWidget {
  const OutfitCard({
    super.key,
    required this.suggestion,
    required this.occasion,
    required this.season,
    this.style,
    this.title,
    this.badge,
    this.note,
    this.actions = const <Widget>[],
    this.onChanged,
  });

  final OutfitSuggestion suggestion;
  final Occasion occasion;
  final String? season;
  final String? style;

  /// Replaces the default "occasion" heading (e.g. "Monday").
  final String? title;

  /// Small label under the heading (defaults to the style).
  final String? badge;

  /// Extra line shown under the pieces (planner hints).
  final String? note;

  /// Extra buttons placed before the heart (e.g. regenerate).
  final List<Widget> actions;

  /// Called after a piece is swapped so a planner can keep the change.
  final ValueChanged<OutfitSuggestion>? onChanged;

  @override
  State<OutfitCard> createState() => _OutfitCardState();
}

class _OutfitCardState extends State<OutfitCard> {
  late OutfitSuggestion _s = widget.suggestion;
  bool _details = false;

  @override
  void didUpdateWidget(OutfitCard old) {
    super.didUpdateWidget(old);
    if (old.suggestion.key != widget.suggestion.key) _s = widget.suggestion;
  }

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
      if (slot == 'top' && !pairAllowed(c, _s.bottom)) continue;
      if (slot == 'bottom' && !pairAllowed(_s.top, c)) continue;
      options.add(_SwapOption(c, _rebuild(slot, c)));
    }
    if (slot == 'layer') options.add(_SwapOption(null, _rebuild('layer', null)));
    options.sort((a, b) => b.result.score.compareTo(a.result.score));
    if (options.isEmpty) {
      toast(context, 'No other ${slotLabels[slot]!.toLowerCase()} fit this look.');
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
              leading: o.item == null ? const SizedBox(width: 48, height: 48, child: Icon(Icons.layers_clear_outlined)) : ItemThumb(o.item!, size: 48, radius: 8),
              title: Text(o.item == null ? 'No layer' : o.item!.title),
              subtitle: Text(o.item == null ? 'Wear without a ${current.category.toLowerCase()}' : '${o.item!.category} · ${o.item!.colorName}'),
              trailing: Text('${o.result.score.round()}', style: TextStyle(color: scoreColor(o.result.score), fontWeight: FontWeight.w800, fontSize: 16)),
              onTap: () => Navigator.pop(ctx, o),
            ),
        ]),
      ),
    );
    if (picked != null) {
      setState(() => _s = picked.result);
      widget.onChanged?.call(picked.result);
    }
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
        final fav = Store.I.isSaved(_s.itemIds);
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ScoreRing(value: _s.score / 100, label: '${_s.score.round()}', size: 46, color: scoreColor(_s.score)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.title ?? '${widget.occasion.emoji} ${widget.occasion.name}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  Pill(widget.badge ?? '${styleEmoji[_s.style] ?? ''} ${_s.style}'),
                ]),
              ),
              ...widget.actions,
              IconButton(
                tooltip: fav ? 'Remove from Special Combos' : 'Add to Special Combos',
                icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? kRed : null),
                onPressed: () {
                  if (fav) {
                    Store.I.unsaveOutfit(_s.itemIds);
                    toast(context, 'Removed from Special Combos');
                  } else {
                    Store.I.saveOutfit(widget.occasion.id, _s.itemIds);
                    toast(context, 'Added to Special Combos');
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
            if (widget.note != null && widget.note!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.info_outline, size: 14, color: kYellow),
                  const SizedBox(width: 6),
                  Expanded(child: Text(widget.note!, style: const TextStyle(color: kYellow, fontSize: 12, height: 1.3))),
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
            if (_details) ...[
              const Divider(height: 20),
              for (final it in _s.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => go(context, ItemDetailScreen(itemId: it.id)),
                    child: Row(children: [
                      ItemThumb(it, size: 40, radius: 8),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text('${it.category} · ${it.colorName} · ${it.pattern} · ${formalityLabels[it.formality] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 11)),
                        ]),
                      ),
                      const Icon(Icons.chevron_right, size: 18, color: kMuted),
                    ]),
                  ),
                ),
            ],
            const SizedBox(height: 4),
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
              const SizedBox(width: 8),
              TextButton.icon(
                icon: Icon(_details ? Icons.expand_less : Icons.expand_more, size: 18),
                label: Text(_details ? 'Hide pieces' : 'Piece details'),
                onPressed: () => setState(() => _details = !_details),
              ),
            ]),
            const Padding(padding: EdgeInsets.only(top: 4), child: Text('Tap a piece to swap it. Long-press to open it.', style: TextStyle(color: kMuted, fontSize: 11))),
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
