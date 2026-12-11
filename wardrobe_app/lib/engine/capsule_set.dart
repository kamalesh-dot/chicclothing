import 'dart:math';

import '../data/catalog.dart';
import '../models.dart';
import 'outfit_engine.dart';

// Builds a small "capsule" from the clothes the user already owns: the fewest
// pieces that still make the most visually different outfits.

/// Looks that are counted when picking the capsule, based on the chosen styles.
List<String> capsuleOccasionIds(Set<String> goals) => [
      'college',
      'casual',
      'minimal',
      'semi',
      if (goals.contains('Classic')) 'office',
      if (goals.contains('Ethnic')) 'ethnic',
    ];

String _family(String c) {
  if (c == 'Sweatshirt') return c;
  if (tees.contains(c)) return 'Tee';
  if (c == 'Shirt' || c == 'Casual shirt') return 'Shirt';
  if (c == 'Chinos' || c == 'Casual trousers' || c == 'Linen pants') return 'Trousers';
  return c;
}

String _part(Item i) => '${_family(i.category)}:${i.colorName}';

/// Two outfits with the same key look alike (e.g. two white tees with the same jeans).
String visualKey(Item top, Item bottom, Item shoes, [Item? layer]) =>
    '${_part(top)}|${_part(bottom)}|${shoes.colorName}${layer == null ? '' : '|${_part(layer)}'}';

class _Triple {
  _Triple(this.top, this.bottom, this.shoes, this.vkey, this.score, this.occs);
  final Item top;
  final Item bottom;
  final Item shoes;
  final String vkey;
  double score;
  final Set<String> occs;
}

class CapsuleSample {
  CapsuleSample(this.occasion, this.suggestion);
  final Occasion occasion;
  final OutfitSuggestion suggestion;
}

class CapsulePlan {
  CapsulePlan({
    required this.tops,
    required this.bottoms,
    required this.shoes,
    required this.layers,
    required this.accessories,
    required this.uniqueOutfits,
    required this.layerVariants,
    required this.byOccasion,
    required this.occasionIds,
    required this.candidateOutfits,
  });

  final List<Item> tops;
  final List<Item> bottoms;
  final List<Item> shoes;
  final List<Item> layers;
  final List<Item> accessories;

  /// Visually different outfits the capsule can make (without layers).
  final int uniqueOutfits;

  /// Extra different outfits when a layer is added on top.
  final int layerVariants;
  final Map<String, int> byOccasion;
  final List<String> occasionIds;

  /// Outfits found before removing look-alikes.
  final int candidateOutfits;

  List<Item> get all => [...tops, ...bottoms, ...shoes, ...layers, ...accessories];
  int get pieceCount => all.length;
  bool get isEmpty => tops.isEmpty || bottoms.isEmpty || shoes.isEmpty;
  int get duplicatesRemoved => candidateOutfits - uniqueOutfits;
}

double _tie(Item i) {
  var t = 0.0;
  if (colorByName(i.colorName).neutral) t += 1;
  if (i.favorite) t += 0.5;
  if (i.wornCount > 0) t += 0.3;
  return t;
}

int _count(List<_Triple> ts, Set<String> t, Set<String> b, Set<String> s) {
  final seen = <String>{};
  for (final x in ts) {
    if (t.contains(x.top.id) && b.contains(x.bottom.id) && s.contains(x.shoes.id)) seen.add(x.vkey);
  }
  return seen.length;
}

List<Item> _limit(List<Item> list, int max) {
  final copy = List<Item>.from(list);
  copy.sort((a, b) {
    final f = (b.favorite ? 1 : 0).compareTo(a.favorite ? 1 : 0);
    if (f != 0) return f;
    return b.wornCount.compareTo(a.wornCount);
  });
  return copy.take(max).toList();
}

CapsulePlan buildCapsulePlan({required List<Item> all, required Set<String> goals, String? season}) {
  final occIds = capsuleOccasionIds(goals);
  final byKey = <String, _Triple>{};
  for (final id in occIds) {
    final o = builtInById(id);
    final ctx = ScoreContext(occasion: o, season: null, style: null, freshness: false);
    final tops = _limit(eligible(all, o, 'top'), 30);
    final bottoms = _limit(eligible(all, o, 'bottom'), 20);
    final shoes = _limit(eligible(all, o, 'shoes'), 12);
    for (final t in tops) {
      for (final b in bottoms) {
        if (!pairAllowed(t, b)) continue;
        for (final s in shoes) {
          final sc = scoreOutfit(ctx, t, b, s, null);
          if (sc < goodThreshold) continue;
          final key = '${t.id}|${b.id}|${s.id}';
          final ex = byKey[key];
          if (ex == null) {
            byKey[key] = _Triple(t, b, s, visualKey(t, b, s), sc, {id});
          } else {
            ex.occs.add(id);
            if (sc > ex.score) ex.score = sc;
          }
        }
      }
    }
  }
  final triples = byKey.values.toList();
  if (triples.isEmpty) {
    return CapsulePlan(
      tops: [],
      bottoms: [],
      shoes: [],
      layers: [],
      accessories: [],
      uniqueOutfits: 0,
      layerVariants: 0,
      byOccasion: {},
      occasionIds: occIds,
      candidateOutfits: 0,
    );
  }

  final byId = <String, Item>{};
  for (final x in triples) {
    byId[x.top.id] = x.top;
    byId[x.bottom.id] = x.bottom;
    byId[x.shoes.id] = x.shoes;
  }
  final topC = triples.map((e) => e.top.id).toSet();
  final botC = triples.map((e) => e.bottom.id).toSet();
  final shoeC = triples.map((e) => e.shoes.id).toSet();

  final hasOffice = occIds.contains('office');
  final hasEthnic = occIds.contains('ethnic') && all.any((i) => i.category == 'Veshti');
  final qTop = 6;
  final qBot = 3 + (hasOffice ? 1 : 0) + (hasEthnic ? 1 : 0);
  final qShoe = 2 + ((hasOffice || hasEthnic) ? 1 : 0);

  final sorted = List<_Triple>.from(triples)..sort((a, b) => b.score.compareTo(a.score));
  final seed = sorted.first;
  final T = <String>{seed.top.id};
  final B = <String>{seed.bottom.id};
  final S = <String>{seed.shoes.id};
  var cur = _count(triples, T, B, S);

  while (true) {
    Set<String>? bestSet;
    String? bestId;
    var bestGain = 0;
    var bestTie = -1.0;
    void tryAdd(Set<String> target, int quota, Set<String> cands) {
      if (target.length >= quota) return;
      for (final id in cands) {
        if (target.contains(id)) continue;
        target.add(id);
        final g = _count(triples, T, B, S) - cur;
        target.remove(id);
        if (g <= 0) continue;
        final tie = _tie(byId[id]!);
        if (g > bestGain || (g == bestGain && tie > bestTie)) {
          bestGain = g;
          bestTie = tie;
          bestId = id;
          bestSet = target;
        }
      }
    }

    tryAdd(T, qTop, topC);
    tryAdd(B, qBot, botC);
    tryAdd(S, qShoe, shoeC);
    if (bestId == null || bestSet == null) break;
    bestSet!.add(bestId!);
    cur += bestGain;
  }

  final chosen = triples.where((x) => T.contains(x.top.id) && B.contains(x.bottom.id) && S.contains(x.shoes.id)).toList();

  final byOcc = <String, int>{};
  for (final id in occIds) {
    byOcc[id] = chosen.where((x) => x.occs.contains(id)).map((x) => x.vkey).toSet().length;
  }

  // Layers that work with the capsule.
  final layerCands = <String, Item>{};
  for (final id in occIds) {
    for (final l in eligible(all, builtInById(id), 'layer')) {
      layerCands[l.id] = l;
    }
  }
  final layerScores = <Item, int>{};
  final layerKeys = <String, Set<String>>{};
  for (final l in layerCands.values) {
    final keys = <String>{};
    for (final x in chosen) {
      for (final occId in x.occs) {
        final ctx = ScoreContext(occasion: builtInById(occId), season: null, style: null, freshness: false);
        if (scoreOutfit(ctx, x.top, x.bottom, x.shoes, l) >= goodThreshold) {
          keys.add(visualKey(x.top, x.bottom, x.shoes, l));
          break;
        }
      }
    }
    if (keys.isNotEmpty) {
      layerScores[l] = keys.length;
      layerKeys[l.id] = keys;
    }
  }
  final layerOrder = layerScores.keys.toList()..sort((a, b) => layerScores[b]!.compareTo(layerScores[a]!));
  final maxLayers = season == 'cold' ? 2 : 1;
  final layers = layerOrder.take(maxLayers).toList();
  final variantKeys = <String>{for (final l in layers) ...layerKeys[l.id]!};

  // Accessories: owned only.
  final shoesChosen = S.map((id) => byId[id]!).toList();
  final accessories = <Item>[];
  final watches = all.where((i) => i.category == 'Watch').toList();
  if (watches.isNotEmpty) {
    watches.sort((a, b) => (a.formality - 3).abs().compareTo((b.formality - 3).abs()));
    accessories.add(watches.first);
  }
  final belts = all.where((i) => i.category == 'Belt').toList();
  if (belts.isNotEmpty) {
    final warm = shoesChosen.any((s) => const {'Brown', 'Tan'}.contains(s.colorName));
    belts.sort((a, b) {
      int fit(Item i) => (const {'Brown', 'Tan', 'Khaki', 'Beige'}.contains(i.colorName) == warm) ? 0 : 1;
      return fit(a).compareTo(fit(b));
    });
    accessories.add(belts.first);
  }
  final bracelets = all.where((i) => i.category == 'Bracelet').toList();
  if (bracelets.isNotEmpty) accessories.add(bracelets.first);

  List<Item> pick(Set<String> ids) => ids.map((id) => byId[id]!).toList();

  return CapsulePlan(
    tops: pick(T),
    bottoms: pick(B),
    shoes: pick(S),
    layers: layers,
    accessories: accessories,
    uniqueOutfits: cur,
    layerVariants: variantKeys.length,
    byOccasion: byOcc,
    occasionIds: occIds,
    candidateOutfits: chosen.length,
  );
}

/// Different-looking sample outfits using only the capsule pieces.
List<CapsuleSample> capsuleSamples(CapsulePlan plan, {int total = 10, int? seed}) {
  if (plan.isEmpty) return [];
  final pieces = plan.all;
  final pools = <String, List<OutfitSuggestion>>{};
  for (final id in plan.occasionIds) {
    pools[id] = generateOutfits(
      all: pieces,
      occasion: builtInById(id),
      limit: 8,
      jitter: seed == null ? 0 : 10,
      seed: seed,
    );
  }
  final out = <CapsuleSample>[];
  final seenVisual = <String>{};
  final seenKeys = <String>{};
  var round = 0;
  while (out.length < total && round < 8) {
    var added = false;
    for (final id in plan.occasionIds) {
      final list = pools[id]!;
      if (round >= list.length) continue;
      final s = list[round];
      final vk = visualKey(s.top, s.bottom, s.shoes, s.layer);
      if (seenVisual.contains(vk) || seenKeys.contains(s.key)) continue;
      seenVisual.add(vk);
      seenKeys.add(s.key);
      out.add(CapsuleSample(builtInById(id), s));
      added = true;
      if (out.length >= total) break;
    }
    if (!added && round > 4) break;
    round++;
  }
  if (seed != null) out.shuffle(Random(seed));
  return out;
}
