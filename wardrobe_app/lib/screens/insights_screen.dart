import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'item_detail.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        final items = Store.I.items;
        return Scaffold(
          appBar: AppBar(title: const Text('Insights')),
          body: items.isEmpty
              ? const EmptyState('Add clothes to see how your wardrobe is doing.', icon: '📊')
              : _body(context, items),
        );
      },
    );
  }

  Widget _body(BuildContext context, List<Item> items) {
    final worn = items.fold<int>(0, (a, i) => a + i.wornCount);
    final value = items.fold<double>(0, (a, i) => a + i.price);
    final unworn = items.where((i) => i.wornCount == 0).toList();
    final stale = items.where((i) => i.wornCount > 0 && i.lastWorn != null && daysSince(i.lastWorn) >= 60).toList();

    final colorCounts = <String, int>{};
    for (final i in items) {
      colorCounts[i.colorName] = (colorCounts[i.colorName] ?? 0) + 1;
    }
    final colorList = colorCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final slotCounts = {for (final s in slotOrder) s: items.where((i) => i.slot == s).length};
    final mostWorn = (items.where((i) => i.wornCount > 0).toList()..sort((a, b) => b.wornCount.compareTo(a.wornCount))).take(5).toList();
    final cpw = (items.where((i) => i.price > 0 && i.wornCount > 0).toList()
          ..sort((a, b) => (a.price / a.wornCount).compareTo(b.price / b.wornCount)))
        .take(5)
        .toList();

    return ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 40), children: [
      Row(children: [
        Expanded(child: StatTile(label: 'Pieces', value: '${items.length}')),
        const SizedBox(width: 8),
        Expanded(child: StatTile(label: 'Total wears', value: '$worn')),
        const SizedBox(width: 8),
        Expanded(child: StatTile(label: 'Value', value: value > 0 ? money(value) : '–')),
      ]),
      const SectionHeader('Colours', icon: '🎨'),
      AppCard(
        child: Row(children: [
          SizedBox(
            width: 120,
            height: 120,
            child: PieChart(PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 24,
              sections: [
                for (final e in colorList)
                  PieChartSectionData(value: e.value.toDouble(), color: colorOf(e.key), radius: 30, showTitle: false, borderSide: const BorderSide(color: kBorder)),
              ],
            )),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(children: [
              for (final e in colorList.take(6))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    ColorDot(e.key),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.key, style: const TextStyle(fontSize: 13))),
                    Text('${e.value}', style: const TextStyle(color: kMuted)),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
      const SectionHeader('By type', icon: '🧺'),
      AppCard(
        child: Column(children: [
          for (final e in slotCounts.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 92, child: Text(slotLabels[e.key]!, style: const TextStyle(fontSize: 13))),
                Expanded(child: Bar(items.isEmpty ? 0 : e.value / items.length)),
                SizedBox(width: 30, child: Text('${e.value}', textAlign: TextAlign.right, style: const TextStyle(color: kMuted))),
              ]),
            ),
        ]),
      ),
      if (mostWorn.isNotEmpty) ...[
        const SectionHeader('Most worn', icon: '🔥'),
        for (final i in mostWorn) _row(context, i, '${i.wornCount}×'),
      ],
      if (cpw.isNotEmpty) ...[
        const SectionHeader('Best cost per wear', icon: '💰'),
        for (final i in cpw) _row(context, i, money(i.price / i.wornCount)),
      ],
      if (unworn.isNotEmpty) ...[
        SectionHeader('Never worn (${unworn.length})', icon: '🕸️'),
        for (final i in unworn.take(8)) _row(context, i, 'Try styling it'),
      ],
      if (stale.isNotEmpty) ...[
        SectionHeader('Not worn in 60+ days (${stale.length})', icon: '⏳'),
        for (final i in stale.take(8)) _row(context, i, lastWornLabel(i.lastWorn)),
      ],
    ]);
  }

  Widget _row(BuildContext context, Item i, String trailing) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: ItemThumb(i, size: 44, radius: 8),
        title: Text(i.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(i.category, style: const TextStyle(color: kMuted)),
        trailing: Text(trailing, style: const TextStyle(color: kAccent, fontWeight: FontWeight.w600)),
        onTap: () => go(context, ItemDetailScreen(itemId: i.id)),
      );
}
