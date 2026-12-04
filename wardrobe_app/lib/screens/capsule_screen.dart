import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/capsule.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'item_edit.dart';

class CapsuleScreen extends StatefulWidget {
  const CapsuleScreen({super.key});

  @override
  State<CapsuleScreen> createState() => _CapsuleScreenState();
}

class _CapsuleScreenState extends State<CapsuleScreen> {
  CapsuleReport? _report;
  String _sig = '';
  double _progress = 0;
  bool _busy = false;
  int _run = 0;

  String _signature() =>
      '${Store.I.items.map((i) => '${i.id}${i.category}${i.colorName}${i.pattern}${i.formality}${i.seasons.length}${i.styles.length}').join('|')}#${Store.I.styleGoals.toList()..sort()}';

  Future<void> _recompute() async {
    final run = ++_run;
    final occs = Store.I.allOccasions.where((o) => unlockOccasionIds.contains(o.id)).toList();
    final items = List.of(Store.I.items);
    final goals = Set<String>.of(Store.I.styleGoals);
    final report = analyzeCapsule(items, goals, occs);
    if (!mounted) return;
    setState(() {
      _report = report;
      _busy = true;
      _progress = 0;
    });
    await computeUnlocks(report, items, occs, onProgress: (p) {
      if (mounted && run == _run) setState(() => _progress = p);
    });
    if (!mounted || run != _run) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final sig = _signature();
        if (sig != _sig) {
          _sig = sig;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _recompute();
          });
        }
        final goals = Store.I.styleGoals;
        final r = _report;
        return Scaffold(
          appBar: AppBar(title: const Text('Capsule wardrobe')),
          body: ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 40), children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Styles you want to dress in', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Pick one or more. Your shopping list adapts.', style: TextStyle(color: kMuted, fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final s in allStyles)
                    FilterChip(
                      label: Text('${styleEmoji[s]} $s'),
                      selected: goals.contains(s),
                      onSelected: (_) => Store.I.toggleStyleGoal(s),
                    ),
                ]),
              ]),
            ),
            if (r == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else ...[
              const SizedBox(height: 10),
              _Summary(r),
              if (_busy) Padding(padding: const EdgeInsets.only(top: 10), child: Bar(_progress)),
              if (_busy) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Working out which pieces help most…', style: TextStyle(color: kMuted, fontSize: 12))),
              const SectionHeader('Outfits you can make now', icon: '👔'),
              _OutfitCounts(r),
              SectionHeader('Buy next', icon: '🛍️', trailing: Text('${r.missing.length} missing', style: const TextStyle(color: kMuted, fontSize: 12))),
              ..._buyList(r, goals),
              if (r.statuses.any((s) => s.covered)) ...[
                const SectionHeader('Already covered', icon: '✅'),
                for (final s in r.covered)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle, color: kGreen, size: 20),
                    title: Text(s.slot.label),
                    subtitle: Text(s.owned.take(3).map((i) => i.title).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
            ],
          ]),
        );
      },
    );
  }

  List<Widget> _buyList(CapsuleReport r, Set<String> goals) {
    final missing = r.missing..sort((a, b) => compareMissing(a, b, goals));
    if (missing.isEmpty) {
      return const [EmptyState('Your capsule is complete for the chosen styles. Add more styles above to keep growing.', icon: '🎉')];
    }
    return [for (final s in missing) _BuyCard(s)];
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.r);
  final CapsuleReport r;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ScoreRing(value: r.completeness / 100, label: '${r.completeness.round()}%', size: 72, color: scoreColor(r.completeness)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Capsule completeness', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Text('${r.covered.length} of ${r.statuses.length} key pieces owned', style: const TextStyle(color: kMuted)),
            ]),
          ),
        ]),
        if (r.styleCoverage.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final e in r.styleCoverage.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                SizedBox(width: 100, child: Text('${styleEmoji[e.key]} ${e.key}', style: const TextStyle(fontSize: 12))),
                Expanded(child: Bar(e.value)),
                SizedBox(width: 40, child: Text('${(e.value * 100).round()}%', textAlign: TextAlign.right, style: const TextStyle(color: kMuted, fontSize: 12))),
              ]),
            ),
        ],
      ]),
    );
  }
}

class _OutfitCounts extends StatelessWidget {
  const _OutfitCounts(this.r);
  final CapsuleReport r;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final e in r.outfitCounts.entries)
        Builder(builder: (_) {
          final o = Store.I.occasionById(e.key);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBorder)),
            child: Text('${o.emoji} ${o.name}: ${e.value}', style: TextStyle(color: e.value == 0 ? kRed : null, fontSize: 13)),
          );
        }),
    ]);
  }
}

class _BuyCard extends StatelessWidget {
  const _BuyCard(this.s);
  final SlotStatus s;

  @override
  Widget build(BuildContext context) {
    final slot = s.slot;
    final wished = Store.I.wishlist.contains(slot.id);
    final pc = slot.priority == 1 ? kRed : (slot.priority == 2 ? kYellow : kMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ColorDot(slot.primaryColor, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(slot.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
            Pill(priorityLabel(slot.priority), color: pc),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: wished ? 'Remove from shopping list' : 'Add to shopping list',
              icon: Icon(wished ? Icons.bookmark : Icons.bookmark_border, color: wished ? kAccent : null),
              onPressed: () => Store.I.toggleWishlist(slot.id),
            ),
          ]),
          const SizedBox(height: 6),
          Text(slot.tip, style: const TextStyle(color: kMuted, fontSize: 13, height: 1.35)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (s.foundation)
              const Pill('Needed to start making outfits', color: kGreen)
            else if (s.unlocks > 0)
              Pill('Unlocks +${s.unlocks} outfits', color: kGreen),
            Pill('≈ ${slot.price}', color: kMuted),
          ]),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: const Text('I bought it'),
              onPressed: () => go(
                context,
                ItemEditScreen(presetCategory: slot.primaryCategory, presetColor: slot.primaryColor, wishlistSlotId: slot.id),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
