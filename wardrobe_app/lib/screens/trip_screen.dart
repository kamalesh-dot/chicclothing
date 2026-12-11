import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../engine/planner.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'item_detail.dart';
import 'planner_screen.dart';

/// Trip packing: one non-formal outfit per day plus a checklist of what to pack.
class TripScreen extends StatefulWidget {
  const TripScreen({super.key});

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  late int _days = Store.I.tripDays;
  String _weather = 'auto';
  bool _busy = false;

  String get _season => _weather == 'auto' ? Store.I.season : _weather;

  List<PlanDay>? get _plan => Store.I.plans['trip'];

  Future<void> _makePlan() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    Store.I.setTripDays(_days);
    Store.I.clearPacked();
    final plan = generateTrip(
      days: _days,
      all: Store.I.items,
      season: _season,
      favs: Store.I.saved,
      seed: DateTime.now().millisecondsSinceEpoch,
    );
    Store.I.setPlan('trip', plan);
    if (mounted) setState(() => _busy = false);
  }

  void _regenerateDay(int i) {
    final plan = _plan;
    if (plan == null) return;
    final before = plan[i].ids.join('-');
    final nd = regenerateDay(
      plan: plan,
      index: i,
      kinds: tripKinds,
      all: Store.I.items,
      season: _season,
      favs: Store.I.saved,
      trip: true,
      maxFormality: 3,
    );
    Store.I.setPlanDay('trip', i, nd);
    if (nd.ids.join('-') == before) toast(context, 'No other travel outfit available for this day.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip packing'),
        actions: [
          if (_plan != null)
            IconButton(
              tooltip: 'Clear trip',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(context, 'Clear this trip plan and checklist?', ok: 'Clear')) Store.I.clearPlan('trip');
              },
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Store.I,
        builder: (context, _) {
          final items = Store.I.items;
          final plan = _plan;
          return ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 40), children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('How many days is the trip?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                const Text('You get one comfortable, non-formal outfit per day. Pieces are re-worn on purpose so the bag stays light.', style: TextStyle(color: kMuted, fontSize: 12, height: 1.35)),
                const SizedBox(height: 10),
                Row(children: [
                  IconButton.filledTonal(onPressed: _days > 1 ? () => setState(() => _days--) : null, icon: const Icon(Icons.remove)),
                  Expanded(child: Center(child: Text(plural(_days, 'day'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)))),
                  IconButton.filledTonal(onPressed: _days < 14 ? () => setState(() => _days++) : null, icon: const Icon(Icons.add)),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final w in ['auto', ...allSeasons])
                    ChoiceChip(
                      label: Text(w == 'auto' ? 'Auto weather' : '${seasonEmoji[w]} ${seasonLabels[w]}'),
                      selected: _weather == w,
                      onSelected: (_) => setState(() => _weather = w),
                    ),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: items.isEmpty || _busy ? null : _makePlan,
                    icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.luggage_outlined),
                    label: Text(plan == null ? 'Plan my trip' : 'Plan again'),
                  ),
                ),
              ]),
            ),
            if (items.isEmpty)
              const EmptyState('Add some clothes in the Wardrobe tab first.', icon: '🧥')
            else if (plan == null)
              const EmptyState('Choose the number of days and tap "Plan my trip".', icon: '🧳')
            else ...[
              SectionHeader('Day by day', icon: '🗓️', trailing: Text(plural(plan.length, 'outfit'), style: const TextStyle(color: kMuted, fontSize: 12))),
              for (var i = 0; i < plan.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PlanDayCard(
                    key: ValueKey('trip_$i'),
                    index: i,
                    day: plan[i],
                    season: _season,
                    onRegenerate: () => _regenerateDay(i),
                    onChanged: (s) => Store.I.setPlanDay(
                      'trip',
                      i,
                      PlanDay(day: plan[i].day, kind: plan[i].kind, ids: s.itemIds, occasionId: plan[i].occasionId, note: plan[i].note),
                    ),
                  ),
                ),
              _Checklist(plan),
            ],
          ]);
        },
      ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist(this.plan);
  final List<PlanDay> plan;

  @override
  Widget build(BuildContext context) {
    final grouped = packingList(Store.I.items, plan);
    final lines = grouped.values.expand((e) => e).toList();
    if (lines.isEmpty) return const SizedBox.shrink();
    final core = lines.where((l) => l.item.slot != 'accessory').toList();
    final worn = core.fold<int>(0, (a, l) => a + l.days.length);
    final saved = worn - core.length;
    final done = lines.where((l) => Store.I.packed.contains(l.item.id)).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader('Packing checklist', icon: '🎒', trailing: Text('$done of ${lines.length} packed', style: const TextStyle(color: kMuted, fontSize: 12))),
      AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Bar(lines.isEmpty ? 0 : done / lines.length),
          const SizedBox(height: 8),
          Text(
            saved > 0
                ? 'Only ${plural(core.length, 'piece')} for ${plural(plan.length, 'outfit')}. Re-wearing saves you from packing $saved more.'
                : '${plural(core.length, 'piece')} to pack.',
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 6),
          for (final slot in slotOrder)
            if (grouped[slot] != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Text(slotLabels[slot]!.toUpperCase(), style: const TextStyle(color: kAccent, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              for (final l in grouped[slot]!)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: Store.I.packed.contains(l.item.id),
                  onChanged: (_) => Store.I.togglePacked(l.item.id),
                  secondary: GestureDetector(
                    onTap: () => go(context, ItemDetailScreen(itemId: l.item.id)),
                    child: ItemThumb(l.item, size: 44, radius: 8),
                  ),
                  title: Text(l.item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${l.days.length == 1 ? 'Day' : 'Days'} ${l.days.join(', ')}', style: const TextStyle(fontSize: 12)),
                ),
            ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: done == 0 ? null : Store.I.clearPacked, child: const Text('Reset checklist')),
          ),
        ]),
      ),
    ]);
  }
}
