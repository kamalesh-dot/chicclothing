import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.I,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(padding: const EdgeInsets.all(14), children: [
            const SectionHeader('Weather', icon: '🌤️'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Outfits are picked for ${seasonLabels[Store.I.season]!.toLowerCase()} weather.', style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  ChoiceChip(label: const Text('Auto'), selected: Store.I.seasonMode == 'auto', onSelected: (_) => Store.I.setSeasonMode('auto')),
                  for (final s in allSeasons)
                    ChoiceChip(label: Text('${seasonEmoji[s]} ${seasonLabels[s]}'), selected: Store.I.seasonMode == s, onSelected: (_) => Store.I.setSeasonMode(s)),
                ]),
              ]),
            ),
            const SectionHeader('My styles', icon: '🎯'),
            AppCard(
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final s in allStyles)
                  FilterChip(label: Text('${styleEmoji[s]} $s'), selected: Store.I.styleGoals.contains(s), onSelected: (_) => Store.I.toggleStyleGoal(s)),
              ]),
            ),
            const SectionHeader('Data', icon: '🗂️'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Everything stays on this phone. No account, no internet.', style: TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: kRed),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Delete all data'),
                  onPressed: () async {
                    if (await confirm(context, 'Delete every item, photo, saved outfit and log? This cannot be undone.', ok: 'Delete')) {
                      await Store.I.clearAll();
                      if (context.mounted) toast(context, 'All data deleted');
                    }
                  },
                ),
              ]),
            ),
            const SectionHeader('About', icon: 'ℹ️'),
            const AppCard(
              child: Text(
                'Wardrobe suggests outfits with fixed styling rules: dress level, colour harmony, weather, '
                'pattern mixing and variety. The Capsule tab shows which pieces would add the most new outfits.',
                style: TextStyle(color: kMuted, fontSize: 13, height: 1.4),
              ),
            ),
          ]),
        );
      },
    );
  }
}
