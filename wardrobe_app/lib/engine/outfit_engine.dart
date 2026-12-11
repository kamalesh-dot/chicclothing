import 'dart:math';

import '../data/catalog.dart';
import '../models.dart';
import '../util.dart';
import 'colors.dart';

/// Outfits scoring at least this are counted as "good" for capsule maths.
const double goodThreshold = 72;

// ---------------------------------------------------------------- filtering --

/// Whether [i] is acceptable for occasion [o] (category rules + formality window).
bool occasionAllows(Occasion o, Item i) {
  final c = i.category;
  if (o.only != null) return o.only!.contains(c);
  if (o.blocked.contains(c)) return false;
  final slot = i.slot;
  if (slot == 'accessory') return true;
  if (o.solidOnly && i.pattern != 'Solid') return false;
  if (o.neutralOnly) {
    final neutral = colorByName(i.colorName).neutral;
    if (slot == 'top') {
      if (!neutral && !mutedTopColors.contains(i.colorName)) return false;
    } else if (!neutral) {
      return false;
    }
  }
  if (slot == 'top' && o.onlyTops != null && !o.onlyTops!.contains(c)) return false;
  if (slot == 'bottom' && o.onlyBottoms != null && !o.onlyBottoms!.contains(c)) return false;
  if (slot == 'shoes' && o.onlyShoes != null && !o.onlyShoes!.contains(c)) return false;
  if (slot == 'layer' && o.onlyLayers != null && !o.onlyLayers!.contains(c)) return false;
  return i.formality >= o.minF && i.formality <= o.maxF;
}

List<Item> eligible(List<Item> all, Occasion o, String slot) =>
    all.where((i) => i.slot == slot && occasionAllows(o, i)).toList();

/// How many usable pieces the wardrobe has per core slot for an occasion.
Map<String, int> eligibleCounts(List<Item> all, Occasion o) => {
      'top': eligible(all, o, 'top').length,
      'bottom': eligible(all, o, 'bottom').length,
      'shoes': eligible(all, o, 'shoes').length,
    };

// ------------------------------------------------------------------ scoring --

class ScoreContext {
  ScoreContext({required this.occasion, this.season, this.style, this.freshness = true});
  final Occasion occasion;

  /// hot | mild | cold, or null to ignore weather
  final String? season;

  /// Required style tag, or null for any
  final String? style;
  final bool freshness;
}

double formalityScore(Occasion o, List<Item> pieces) {
  var sum = 0.0;
  var mn = 9;
  var mx = 0;
  for (final i in pieces) {
    sum += (i.formality - o.idealF).abs();
    if (i.formality < mn) mn = i.formality;
    if (i.formality > mx) mx = i.formality;
  }
  var s = 1 - (sum / pieces.length) / 3;
  final spread = mx - mn;
  if (spread > 1) s -= (spread - 1) * 0.2;
  return s.clamp(0.0, 1.0);
}

double _colorScore(Item top, Item bottom, Item shoes, Item? layer) {
  var s = 0.45 * colorPair(top.colorName, bottom.colorName) +
      0.15 * colorPair(top.colorName, shoes.colorName) +
      0.25 * colorPair(bottom.colorName, shoes.colorName);
  var w = 0.85;
  if (layer != null) {
    s += 0.10 * colorPair(layer.colorName, top.colorName) + 0.05 * colorPair(layer.colorName, bottom.colorName);
    w += 0.15;
  }
  s = s / w;
  final names = <String>{top.colorName, bottom.colorName, shoes.colorName};
  if (layer != null) names.add(layer.colorName);
  final chroma = names.where((c) => !colorByName(c).neutral).length;
  if (chroma > 2) s -= 0.25 * (chroma - 2);
  return s.clamp(0.0, 1.0);
}

double _patternScore(Item top, Item bottom, Item? layer) {
  var n = 0;
  if (top.pattern != 'Solid') n++;
  if (bottom.pattern != 'Solid') n++;
  if (layer != null && layer.pattern != 'Solid') n++;
  if (n == 0) return 1.0;
  if (n == 1) return 0.95;
  if (n == 2) return 0.45;
  return 0.2;
}

double _seasonScore(String? season, Item top, Item bottom, Item shoes, Item? layer) {
  if (season == null) return 1.0;
  final pieces = <Item>[top, bottom, shoes];
  if (layer != null) pieces.add(layer);
  final mismatch = pieces.where((i) => i.seasons.isNotEmpty && !i.seasons.contains(season)).length;
  var s = 1 - 0.3 * mismatch;
  final warmth = top.cat.warmth + (layer == null ? 0 : layer.cat.warmth);
  double pen;
  if (season == 'hot') {
    pen = warmth * 0.35;
  } else if (season == 'mild') {
    pen = warmth >= 3 ? 0.3 : (warmth == 2 ? 0.1 : 0.0);
  } else {
    pen = warmth < 2 ? (2 - warmth) * 0.25 : 0.0;
  }
  s -= pen;
  return s.clamp(0.0, 1.0);
}

double _freshScore(List<Item> pieces) {
  var s = 0.0;
  for (final i in pieces) {
    final d = daysSince(i.lastWorn);
    if (d <= 1) {
      s += 0.2;
    } else if (d <= 3) {
      s += 0.5;
    } else if (d <= 7) {
      s += 0.8;
    } else {
      s += 1.0;
    }
  }
  return s / pieces.length;
}

int _styleHits(Item top, Item bottom, Item shoes, String style) {
  var n = 0;
  if (top.styles.contains(style)) n++;
  if (bottom.styles.contains(style)) n++;
  if (shoes.styles.contains(style)) n++;
  return n;
}

/// Score 0-100 for a full outfit, or -1 when it fails the requested style.
double scoreOutfit(ScoreContext ctx, Item top, Item bottom, Item shoes, Item? layer) {
  double styleScore = 1.0;
  if (ctx.style != null) {
    final hits = _styleHits(top, bottom, shoes, ctx.style!);
    if (hits < 2) return -1;
    styleScore = hits / 3;
  }
  final pieces = <Item>[top, bottom, shoes];
  if (layer != null) pieces.add(layer);
  final f = formalityScore(ctx.occasion, pieces);
  final c = _colorScore(top, bottom, shoes, layer);
  final p = _patternScore(top, bottom, layer);
  final s = _seasonScore(ctx.season, top, bottom, shoes, layer);
  final fr = ctx.freshness ? _freshScore(pieces) : 1.0;
  var total = 100 * (0.28 * f + 0.30 * c + 0.10 * p + 0.12 * s + 0.10 * styleScore + 0.10 * fr);
  if (ctx.occasion.wantsLayer && layer != null) total += 4;
  final favs = pieces.where((i) => i.favorite).length;
  total += favs * 1.5;
  return total.clamp(0.0, 100.0);
}

/// Traditional pieces only go with matching partners.
bool pairAllowed(Item top, Item bottom) {
  if (bottom.category == 'Pyjama / Churidar' && top.category != 'Kurta') return false;
  if (top.category == 'Kurta') {
    const ok = {'Pyjama / Churidar', 'Veshti', 'Jeans', 'Chinos', 'Formal trousers', 'Casual trousers', 'Linen pants'};
    if (!ok.contains(bottom.category)) return false;
  }
  if (bottom.category == 'Veshti' && const {'Sweater', 'Hoodie', 'Sweatshirt'}.contains(top.category)) return false;
  return true;
}

double _pairScore(ScoreContext ctx, Item top, Item bottom) {
  final f = formalityScore(ctx.occasion, [top, bottom]);
  final c = colorPair(top.colorName, bottom.colorName);
  final p = _patternScore(top, bottom, null);
  return 0.4 * f + 0.45 * c + 0.15 * p;
}

// ------------------------------------------------------------- suggestions --

class OutfitSuggestion {
  OutfitSuggestion({
    required this.top,
    required this.bottom,
    required this.shoes,
    this.layer,
    this.belt,
    this.watch,
    this.bracelet,
    this.extra,
    required this.score,
    required this.reasons,
    required this.style,
  });

  final Item top;
  final Item bottom;
  final Item shoes;
  final Item? layer;
  final Item? belt;
  final Item? watch;
  final Item? bracelet;

  /// Sunglasses or a cap for rich casual looks.
  final Item? extra;
  final double score;
  final List<String> reasons;
  final String style;

  /// Items in display order.
  List<Item> get items => [
        if (layer != null) layer!,
        top,
        bottom,
        shoes,
        if (belt != null) belt!,
        if (watch != null) watch!,
        if (bracelet != null) bracelet!,
        if (extra != null) extra!,
      ];

  List<String> get itemIds => items.map((e) => e.id).toList();

  String get key => (List<String>.from(itemIds)..sort()).join('-');
}

Item? _pickBelt(List<Item> all, Item bottom, Item shoes, Occasion o) {
  if (o.id == 'gym' || o.id == 'festive' || o.id == 'ethnic' || o.accessoryLevel < 1) return null;
  const beltBottoms = {'Jeans', 'Chinos', 'Formal trousers', 'Cargo pants'};
  if (!beltBottoms.contains(bottom.category)) return null;
  final belts = all.where((i) => i.category == 'Belt').toList();
  if (belts.isEmpty) return null;
  String fam(String c) => (c == 'Brown' || c == 'Tan' || c == 'Khaki' || c == 'Beige') ? 'brown' : 'black';
  final neutralShoe = shoes.colorName == 'White' || shoes.colorName == 'Cream';
  Item? best;
  var bestScore = -1.0;
  for (final b in belts) {
    var s = 0.0;
    if (neutralShoe || fam(b.colorName) == fam(shoes.colorName)) s += 1;
    s += 1 - (b.formality - o.idealF).abs() / 4;
    if (daysSince(b.lastWorn) > 3) s += 0.2;
    if (s > bestScore) {
      bestScore = s;
      best = b;
    }
  }
  return best;
}

Item? _pickWatch(List<Item> all, Occasion o) {
  final watches = all.where((i) => i.category == 'Watch').toList();
  if (watches.isEmpty) return null;
  watches.sort((a, b) {
    final da = (a.formality - o.idealF).abs();
    final db = (b.formality - o.idealF).abs();
    if (da != db) return da.compareTo(db);
    return daysSince(b.lastWorn).compareTo(daysSince(a.lastWorn));
  });
  return watches.first;
}

Item? _pickBracelet(List<Item> all, Occasion o) {
  final list = all.where((i) => i.category == 'Bracelet').toList();
  if (list.isEmpty) return null;
  list.sort((a, b) {
    final da = (a.formality - o.idealF).abs();
    final db = (b.formality - o.idealF).abs();
    if (da != db) return da.compareTo(db);
    return daysSince(b.lastWorn).compareTo(daysSince(a.lastWorn));
  });
  return list.first;
}

Item? _pickExtra(List<Item> all, String? season) {
  final sun = all.where((i) => i.category == 'Sunglasses').toList();
  final caps = all.where((i) => i.category == 'Cap').toList();
  if (season == 'cold') return null;
  if (sun.isNotEmpty) return sun.first;
  if (caps.isNotEmpty) return caps.first;
  return null;
}

String _styleLabel(List<Item> pieces, String? requested) {
  if (requested != null) return requested;
  final counts = <String, int>{};
  for (final i in pieces) {
    for (final s in i.styles) {
      counts[s] = (counts[s] ?? 0) + 1;
    }
  }
  var best = 'Casual';
  var bestN = 0;
  for (final s in allStyles) {
    final n = counts[s] ?? 0;
    if (n > bestN) {
      bestN = n;
      best = s;
    }
  }
  return best;
}

List<String> _reasons(ScoreContext ctx, Item top, Item bottom, Item shoes, Item? layer, Item? belt) {
  final o = ctx.occasion;
  final r = <String>[];
  r.add(colorNote(top.colorName, bottom.colorName));
  final pieces = <Item>[top, bottom, shoes];
  if (layer != null) pieces.add(layer);
  if (formalityScore(o, pieces) >= 0.8) {
    r.add('Dress level suits ${o.name.toLowerCase()}');
  }
  var patterned = 0;
  if (top.pattern != 'Solid') patterned++;
  if (bottom.pattern != 'Solid') patterned++;
  if (layer != null && layer.pattern != 'Solid') patterned++;
  if (patterned == 0) {
    r.add('Solid colours keep it clean and easy to repeat');
  } else if (patterned == 1) {
    r.add('One pattern balanced by solid pieces');
  } else {
    r.add('Two patterns make it bold, so keep the rest simple');
  }
  if (layer != null) {
    r.add('${layer.title} adds ${layer.cat.warmth >= 2 ? 'warmth' : 'structure'}');
  }
  Item? stale;
  var staleDays = 13;
  Item? fresh;
  for (final i in pieces) {
    if (i.wornCount > 0) {
      final d = daysSince(i.lastWorn);
      if (d > staleDays) {
        staleDays = d;
        stale = i;
      }
    } else {
      fresh ??= i;
    }
  }
  if (stale != null) {
    r.add("You haven't worn your ${stale.title} in $staleDays days");
  } else if (fresh != null) {
    r.add('${fresh.title} is waiting to be worn');
  }
  if (belt != null) r.add('Belt matches the shoes');
  if (o.bracelet) r.add('A simple bracelet finishes the traditional look');
  if (o.neutralOnly) r.add('Neutral palette keeps it minimal');
  return r.take(4).toList();
}

/// Builds a fully scored suggestion (adds belt / watch and the explanation).
OutfitSuggestion buildSuggestion({
  required List<Item> all,
  required Occasion occasion,
  required Item top,
  required Item bottom,
  required Item shoes,
  Item? layer,
  String? season,
  String? style,
  bool freshness = true,
}) {
  final ctx = ScoreContext(occasion: occasion, season: season, style: style, freshness: freshness);
  var score = scoreOutfit(ctx, top, bottom, shoes, layer);
  if (score < 0) {
    score = scoreOutfit(ScoreContext(occasion: occasion, season: season, freshness: freshness), top, bottom, shoes, layer);
  }
  final belt = _pickBelt(all, bottom, shoes, occasion);
  final watch = _pickWatch(all, occasion);
  final bracelet = (occasion.bracelet || occasion.accessoryLevel >= 2) ? _pickBracelet(all, occasion) : null;
  final extra = occasion.accessoryLevel >= 2 ? _pickExtra(all, season) : null;
  final pieces = <Item>[top, bottom, shoes];
  if (layer != null) pieces.add(layer);
  return OutfitSuggestion(
    top: top,
    bottom: bottom,
    shoes: shoes,
    layer: layer,
    belt: belt,
    watch: watch,
    bracelet: bracelet,
    extra: extra,
    score: score,
    reasons: _reasons(ctx, top, bottom, shoes, layer, belt),
    style: _styleLabel(pieces, style),
  );
}

class _Pair {
  _Pair(this.top, this.bottom, this.score);
  final Item top;
  final Item bottom;
  final double score;
}

class _Cand {
  _Cand(this.top, this.bottom, this.shoes, this.layer, this.score, this.rank);
  final Item top;
  final Item bottom;
  final Item shoes;
  final Item? layer;
  final double score;
  final double rank;
}

List<Item> _closestToIdeal(List<Item> list, Occasion o, int max) {
  final copy = List<Item>.from(list);
  copy.sort((a, b) => (a.formality - o.idealF).abs().compareTo((b.formality - o.idealF).abs()));
  return copy.take(max).toList();
}

/// Generates the best-scoring, varied outfits for an occasion.
List<OutfitSuggestion> generateOutfits({
  required List<Item> all,
  required Occasion occasion,
  String? style,
  String? season,
  Item? anchor,
  int limit = 8,
  double jitter = 0,
  Set<String> avoid = const <String>{},
  int? seed,
}) {
  var tops = eligible(all, occasion, 'top');
  var bottoms = eligible(all, occasion, 'bottom');
  var shoes = eligible(all, occasion, 'shoes');
  var layers = eligible(all, occasion, 'layer');

  var forceLayer = false;
  if (anchor != null) {
    switch (anchor.slot) {
      case 'top':
        tops = tops.where((i) => i.id == anchor.id).toList();
        break;
      case 'bottom':
        bottoms = bottoms.where((i) => i.id == anchor.id).toList();
        break;
      case 'shoes':
        shoes = shoes.where((i) => i.id == anchor.id).toList();
        break;
      case 'layer':
        layers = layers.where((i) => i.id == anchor.id).toList();
        forceLayer = true;
        break;
      default:
        break;
    }
  }
  if (tops.isEmpty || bottoms.isEmpty || shoes.isEmpty) return [];
  if (forceLayer && layers.isEmpty) return [];

  final ctx = ScoreContext(occasion: occasion, season: season, style: style);
  final rnd = Random(seed);

  final pairs = <_Pair>[];
  for (final t in tops) {
    for (final b in bottoms) {
      if (!pairAllowed(t, b)) continue;
      pairs.add(_Pair(t, b, _pairScore(ctx, t, b)));
    }
  }
  pairs.sort((a, b) => b.score.compareTo(a.score));
  final topPairs = pairs.take(80).toList();

  final layerOpts = <Item?>[];
  if (forceLayer) {
    layerOpts.addAll(layers);
  } else {
    layerOpts.add(null);
    final skipLayers = season == 'hot' && !occasion.wantsLayer;
    if (!skipLayers) layerOpts.addAll(_closestToIdeal(layers, occasion, 8));
  }
  final shoeOpts = _closestToIdeal(shoes, occasion, 12);

  final cands = <_Cand>[];
  for (final p in topPairs) {
    for (final s in shoeOpts) {
      for (final l in layerOpts) {
        final sc = scoreOutfit(ctx, p.top, p.bottom, s, l);
        if (sc < 0) continue;
        cands.add(_Cand(p.top, p.bottom, s, l, sc, sc + (jitter > 0 ? rnd.nextDouble() * jitter : 0)));
      }
    }
  }
  cands.sort((a, b) => b.rank.compareTo(a.rank));

  final picked = <_Cand>[];
  final pickedKeys = <String>{};
  for (final caps in const [
    [2, 2, 3],
    [4, 4, 6],
    [99, 99, 99]
  ]) {
    final topN = <String, int>{};
    final botN = <String, int>{};
    final shoeN = <String, int>{};
    for (final c in picked) {
      topN[c.top.id] = (topN[c.top.id] ?? 0) + 1;
      botN[c.bottom.id] = (botN[c.bottom.id] ?? 0) + 1;
      shoeN[c.shoes.id] = (shoeN[c.shoes.id] ?? 0) + 1;
    }
    for (final c in cands) {
      if (picked.length >= limit) break;
      final ids = <String>[c.top.id, c.bottom.id, c.shoes.id];
      if (c.layer != null) ids.add(c.layer!.id);
      final key = (ids..sort()).join('-');
      if (pickedKeys.contains(key)) continue;
      if (avoid.contains(key)) continue;
      if ((topN[c.top.id] ?? 0) >= caps[0]) continue;
      if ((botN[c.bottom.id] ?? 0) >= caps[1]) continue;
      if ((shoeN[c.shoes.id] ?? 0) >= caps[2]) continue;
      picked.add(c);
      pickedKeys.add(key);
      topN[c.top.id] = (topN[c.top.id] ?? 0) + 1;
      botN[c.bottom.id] = (botN[c.bottom.id] ?? 0) + 1;
      shoeN[c.shoes.id] = (shoeN[c.shoes.id] ?? 0) + 1;
    }
    if (picked.length >= limit) break;
  }

  return [
    for (final c in picked)
      buildSuggestion(
        all: all,
        occasion: occasion,
        top: c.top,
        bottom: c.bottom,
        shoes: c.shoes,
        layer: c.layer,
        season: season,
        style: style,
      ),
  ];
}

/// Number of "good" outfits the wardrobe can make for an occasion
/// (ignores weather and wear history). Used by the capsule planner.
int countGoodOutfits(List<Item> all, Occasion occasion, {double threshold = goodThreshold}) {
  final tops = eligible(all, occasion, 'top').take(25).toList();
  final bottoms = eligible(all, occasion, 'bottom').take(20).toList();
  final shoes = eligible(all, occasion, 'shoes').take(12).toList();
  if (tops.isEmpty || bottoms.isEmpty || shoes.isEmpty) return 0;
  final ctx = ScoreContext(occasion: occasion, season: null, style: null, freshness: false);
  var n = 0;
  for (final t in tops) {
    for (final b in bottoms) {
      if (!pairAllowed(t, b)) continue;
      for (final s in shoes) {
        if (scoreOutfit(ctx, t, b, s, null) >= threshold) n++;
      }
    }
  }
  return n;
}
