import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/capsule.dart';
import '../engine/capsule_set.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import '../widgets/outfit_card.dart';
import 'item_detail.dart';
import 'item_edit.dart';

/// Capsule wardrobe planner: a small set of pieces you already own that makes
/// many different outfits, plus the essentials that are still missing.
class CapsuleScreen extends StatefulWidget {
  const CapsuleScreen({super.key});

  @override
  State<CapsuleScreen> createState() => _CapsuleScreenState();
}

class _CapsuleScreenState extends State<CapsuleScreen> {
  CapsulePlan? _plan;
  List<CapsuleSample> _samples = [];
  CapsuleReport? _report;
  String _sig = '';
  double _progress = 0;
  bool _busy = false;
  int _run = 0;

  String _signature() =>
      '${Store.I.items.map((i) => '${i.id}${i.category}${i.colorName}${i.pattern}${i.formality}${i.seasons.length}${i.styles.length}${i.favorite}').join('|')}#${(Store.I.styleGoals.toList()..sort()).join(',')}#${Store.I.season}';

  Future<void> _recompute() async {
    final run = ++_run;
    final items = List<Item>.of(Store.I.items);
    final goals = Set<String>.of(Store.I.styleGoals);
    setState(() {
      _plan = null;
      _report = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final plan = buildCapsulePlan(all: items, goals: goals, season: Store.I.season);
    final samples = capsuleSamples(plan);
    if (!mounted || run != _run) return;
    setState(() {
      _plan = plan;
      _samples = samples;
    });
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final occs = Store.I.allOccasions.where((o) => unlockOccasionIds.contains(o.id)).toList();
    final report = analyzeCapsule(items, goals, occs);
    if (!mounted || run != _run) return;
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

  void _shuffle() {
    final plan = _plan;
    if (plan == null) return;
    setState(() => _samples = capsuleSamples(plan, seed: DateTime.now().millisecondsSinceEpoch));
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
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Capsule wardrobe'),
              bottom: const TabBar(
                indicatorColor: kAccent,
                labelColor: kAccent,
                unselectedLabelColor: kMuted,
                tabs: [Tab(text: 'My capsule'), Tab(text: 'Missing essentials')],
              ),
            ),
            body: TabBarView(children: [
              _CapsuleTab(plan: _plan, samples: _samples, onShuffle: _shuffle),
              _MissingTab(report: _report, busy: _busy, progress: _progress),
            ]),
          ),
        );
      },
    );
  }
}

// ----------------------------------------------------------------- styles --

class _StyleGoals extends StatelessWidget {
  const _StyleGoals();

  @override
  Widget build(BuildContext context) {
    final goals = Store.I.styleGoals;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Styles you want to dress in', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Pick one or more. Your capsule and shopping list adapt.', style: TextStyle(color: kMuted, fontSize: 12)),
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
    );
  }
}

// -------------------------------------------------------------- my capsule --

class _CapsuleTab extends StatelessWidget {
  const _CapsuleTab({required this.plan, required this.samples, required this.onShuffle});
  final CapsulePlan? plan;
  final List<CapsuleSample> samples;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final p = plan;
    return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
      const _StyleGoals(),
      const SizedBox(height: 10),
      if (Store.I.items.isEmpty)
        const EmptyState('Add your clothes in the Wardrobe tab. The capsule is picked from what you already own.', icon: '🧥')
      else if (p == null)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
      else if (p.isEmpty)
        const EmptyState(
          'Not enough pieces to build a capsule yet. You need at least one top, one bottom and one pair of shoes that go together. Check the Missing essentials tab for what to add.',
          icon: '🧩',
        )
      else ...[
        _CapsuleSummary(p),
        _PieceSection('Tops', p.tops),
        _PieceSection('Bottoms', p.bottoms),
        _PieceSection('Shoes', p.shoes),
        if (p.layers.isNotEmpty) _PieceSection('Layers', p.layers),
        if (p.accessories.isNotEmpty) _PieceSection('Accessories', p.accessories),
        SectionHeader(
          'Outfits from this capsule',
          icon: '✨',
          trailing: TextButton.icon(onPressed: onShuffle, icon: const Icon(Icons.shuffle, size: 16), label: const Text('Shuffle')),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text('Every outfit below uses only capsule pieces, and none of them look alike.', style: TextStyle(color: kMuted, fontSize: 12)),
        ),
        for (final s in samples)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OutfitCard(
              key: ValueKey('cap_${s.occasion.id}_${s.suggestion.key}'),
              suggestion: s.suggestion,
              occasion: s.occasion,
              season: null,
            ),
          ),
        if (samples.isEmpty) const EmptyState('No sample outfits yet. Add more pieces to grow the capsule.', icon: '🤔'),
      ],
    ]);
  }
}

class _CapsuleSummary extends StatelessWidget {
  const _CapsuleSummary(this.p);
  final CapsulePlan p;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${p.uniqueOutfits}', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: kAccent, height: 1)),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'different outfits from only ${plural(p.pieceCount, 'piece')}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.2),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          [
            if (p.layerVariants > 0) '+${p.layerVariants} more when you add a layer.',
            if (p.duplicatesRemoved > 0) '${plural(p.duplicatesRemoved, 'look-alike combination')} left out so the count stays honest.',
          ].join(' '),
          style: const TextStyle(color: kMuted, fontSize: 12, height: 1.35),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final e in p.byOccasion.entries)
            if (e.value > 0)
              Pill('${Store.I.occasionById(e.key).emoji} ${Store.I.occasionById(e.key).name} ${e.value}', color: kMuted),
        ]),
      ]),
    );
  }
}

class _PieceSection extends StatelessWidget {
  const _PieceSection(this.title, this.items);
  final String title;
  final List<Item> items;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title, trailing: Text('${items.length}', style: const TextStyle(color: kMuted, fontSize: 12))),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final it in items)
          GestureDetector(
            onTap: () => go(context, ItemDetailScreen(itemId: it.id)),
            child: SizedBox(
              width: 72,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ItemThumb(it, size: 72),
                const SizedBox(height: 4),
                Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, height: 1.2)),
              ]),
            ),
          ),
      ]),
    ]);
  }
}

// -------------------------------------------------------- missing essentials --

class _MissingTab extends StatelessWidget {
  const _MissingTab({required this.report, required this.busy, required this.progress});
  final CapsuleReport? report;
  final bool busy;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final goals = Store.I.styleGoals;
    return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 40), children: [
      const _StyleGoals(),
      if (r == null)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
      else ...[
        const SizedBox(height: 10),
        _Summary(r),
        if (busy) Padding(padding: const EdgeInsets.only(top: 10), child: Bar(progress)),
        if (busy) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Working out which pieces help most…', style: TextStyle(color: kMuted, fontSize: 12))),
        const SectionHeader('Outfits you can make now', icon: '👔'),
        _OutfitCounts(r),
        ..._buySection(context, r, goals),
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
    ]);
  }

  List<Widget> _buySection(BuildContext context, CapsuleReport r, Set<String> goals) {
    final missing = r.missing..sort((a, b) => compareMissing(a, b, goals));
    if (missing.isEmpty) {
      return const [EmptyState('Your capsule is complete for the chosen styles. Add more styles above to keep growing.', icon: '🎉')];
    }
    // Only suggest buying when it really helps: core essentials, a foundation
    // piece, or something that unlocks several new outfits.
    final needed = missing.where((s) => s.slot.priority == 1 || s.foundation || s.unlocks >= 3).toList();
    final optional = missing.where((s) => !needed.contains(s)).toList();
    return [
      SectionHeader('Buy next', icon: '🛍️', trailing: Text('${needed.length} needed', style: const TextStyle(color: kMuted, fontSize: 12))),
      if (needed.isEmpty)
        const EmptyState('Nothing essential is missing. Your own clothes cover the basics.', icon: '👍')
      else
        for (final s in needed) _BuyCard(s),
      if (optional.isNotEmpty)
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text('Optional extras (${optional.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
            children: [for (final s in optional) _BuyCard(s)],
          ),
        ),
    ];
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
