import 'package:flutter/material.dart';

import '../engine/outfit_engine.dart';
import '../engine/planner.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/outfit_card.dart';

const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// A saved week of outfits (college: 6 days, office: 7 days). Each day can be
/// regenerated on its own without touching the rest of the week.
class WeekPlannerScreen extends StatefulWidget {
  const WeekPlannerScreen.college({super.key})
      : planKey = 'college',
        title = 'College wear',
        intro = 'Six college days. Wednesday is always formal. The other days mix casual, semi-casual, minimal and special looks.',
        specs = collegeSpecs;

  const WeekPlannerScreen.office({super.key})
      : planKey = 'office',
        title = 'Office wear',
        intro = 'Seven days with exactly three formal outfits. The other four are casual, semi-casual or minimal.',
        specs = officeSpecs;

  final String planKey;
  final String title;
  final String intro;
  final List<DaySpec> specs;

  @override
  State<WeekPlannerScreen> createState() => _WeekPlannerScreenState();
}

class _WeekPlannerScreenState extends State<WeekPlannerScreen> {
  String _sig = '';
  bool _busy = false;

  String get _season => Store.I.season;

  List<PlanDay>? get _plan => Store.I.plans[widget.planKey];

  bool _valid(PlanDay d) => d.ids.isNotEmpty && d.ids.every((id) => Store.I.itemById(id) != null);

  Future<void> _generateWeek() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final plan = generateWeek(
      specs: widget.specs,
      all: Store.I.items,
      season: _season,
      favs: Store.I.saved,
      seed: DateTime.now().millisecondsSinceEpoch,
    );
    Store.I.setPlan(widget.planKey, plan);
    if (mounted) setState(() => _busy = false);
  }

  /// Fills days that are empty or reference deleted pieces, leaving good days alone.
  void _repair() {
    final plan = _plan;
    if (plan == null || plan.length != widget.specs.length) return;
    for (var i = 0; i < plan.length; i++) {
      if (_valid(plan[i])) continue;
      final nd = regenerateDay(
        plan: plan,
        index: i,
        kinds: widget.specs[i].kinds,
        all: Store.I.items,
        season: _season,
        favs: Store.I.saved,
      );
      Store.I.setPlanDay(widget.planKey, i, nd);
    }
  }

  void _regenerateDay(int i) {
    final plan = _plan;
    if (plan == null) return;
    final before = plan[i].ids.join('-');
    final nd = regenerateDay(
      plan: plan,
      index: i,
      kinds: widget.specs[i].kinds,
      all: Store.I.items,
      season: _season,
      favs: Store.I.saved,
    );
    Store.I.setPlanDay(widget.planKey, i, nd);
    if (nd.ids.join('-') == before) toast(context, 'No other outfit available for this day yet.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Plan a new week',
            icon: const Icon(Icons.autorenew),
            onPressed: Store.I.items.isEmpty || _busy
                ? null
                : () async {
                    if (_plan == null || await confirm(context, 'Replace the whole week with new outfits?', ok: 'Replace')) {
                      _generateWeek();
                    }
                  },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Store.I,
        builder: (context, _) {
          final items = Store.I.items;
          final sig = '${items.length}-${items.map((e) => e.id).join().hashCode}';
          if (sig != _sig) {
            _sig = sig;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_plan == null && Store.I.items.isNotEmpty) {
                _generateWeek();
              } else {
                _repair();
              }
            });
          }
          if (items.isEmpty) {
            return const EmptyState('Add some clothes in the Wardrobe tab first. The planner builds each day from your own pieces.', icon: '🧥');
          }
          final plan = _plan;
          if (plan == null || _busy) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 40), children: [
            _Summary(widget.intro, plan, widget.planKey),
            const SizedBox(height: 10),
            for (var i = 0; i < plan.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PlanDayCard(
                  key: ValueKey('${widget.planKey}_$i'),
                  index: i,
                  day: plan[i],
                  season: _season,
                  onRegenerate: () => _regenerateDay(i),
                  onChanged: (s) => Store.I.setPlanDay(
                    widget.planKey,
                    i,
                    PlanDay(day: plan[i].day, kind: plan[i].kind, ids: s.itemIds, occasionId: plan[i].occasionId, note: plan[i].note),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.intro, this.plan, this.planKey);
  final String intro;
  final List<PlanDay> plan;
  final String planKey;

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    final keys = <String>{};
    var dup = false;
    for (final d in plan) {
      if (d.ids.isEmpty) continue;
      counts[d.kind] = (counts[d.kind] ?? 0) + 1;
      final key = (List<String>.from(d.ids)..sort()).join('-');
      if (!keys.add(key)) dup = true;
    }
    final formal = counts['formal'] ?? 0;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(intro, style: const TextStyle(color: kMuted, fontSize: 13, height: 1.35)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final e in counts.entries) Pill('${kindLabels[e.key] ?? e.key} ${e.value}', color: e.key == 'formal' ? kAccent : kMuted),
          if (planKey == 'office') Pill(formal == 3 ? '3 of 3 formal ✓' : '$formal of 3 formal', color: formal == 3 ? kGreen : kYellow),
          if (planKey == 'college')
            Pill(plan.length > 2 && plan[2].kind == 'formal' && plan[2].ids.isNotEmpty ? 'Wednesday formal ✓' : 'Wednesday formal missing', color: plan.length > 2 && plan[2].ids.isNotEmpty ? kGreen : kYellow),
          Pill(dup ? 'Some outfits repeat' : 'No repeats ✓', color: dup ? kYellow : kGreen),
        ]),
      ]),
    );
  }
}

class PlanDayCard extends StatelessWidget {
  const PlanDayCard({super.key, required this.index, required this.day, required this.season, required this.onRegenerate, required this.onChanged});
  final int index;
  final PlanDay day;
  final String season;
  final VoidCallback onRegenerate;
  final ValueChanged<OutfitSuggestion> onChanged;

  @override
  Widget build(BuildContext context) {
    final todayName = _weekdayNames[DateTime.now().weekday - 1];
    final title = day.day == todayName ? '${day.day} · Today' : day.day;
    final occ = Store.I.occasionById(day.occasionId);
    final sug = day.ids.isEmpty ? null : suggestionFromIds(Store.I.items, occ, day.ids, season: season);
    if (sug == null) {
      return AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
            Pill(kindLabels[day.kind] ?? day.kind),
          ]),
          const SizedBox(height: 8),
          Text(day.note.isEmpty ? 'No outfit for this day yet.' : day.note, style: const TextStyle(color: kYellow, fontSize: 13, height: 1.35)),
          const SizedBox(height: 6),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: onRegenerate, icon: const Icon(Icons.refresh, size: 18), label: const Text('Try again'))),
        ]),
      );
    }
    return OutfitCard(
      key: ValueKey('plan_${index}_${day.ids.join('-')}'),
      suggestion: sug,
      occasion: occ,
      season: season,
      title: title,
      badge: kindLabels[day.kind] ?? day.kind,
      note: day.note,
      onChanged: onChanged,
      actions: [
        IconButton(tooltip: 'Different outfit for this day', icon: const Icon(Icons.refresh), onPressed: onRegenerate),
      ],
    );
  }
}
