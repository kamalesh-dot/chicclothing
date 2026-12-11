import 'dart:math';

import '../data/catalog.dart';
import '../models.dart';
import 'outfit_engine.dart';

// Weekly planners (college, office) and trip packing. Everything is built from
// the user's own wardrobe; nothing repeats inside a plan.

class DaySpec {
  const DaySpec(this.day, this.kinds);
  final String day;

  /// Allowed looks for this day, in order of preference.
  final List<String> kinds;
}

const kindLabels = {
  'casual': 'Casual',
  'semi': 'Semi-casual',
  'minimal': 'Minimal',
  'formal': 'Formal',
  'special': 'Special',
  'ethnic': 'Ethnic',
};

const collegeSpecs = <DaySpec>[
  DaySpec('Monday', ['casual', 'semi']),
  DaySpec('Tuesday', ['minimal', 'casual']),
  DaySpec('Wednesday', ['formal']),
  DaySpec('Thursday', ['casual', 'semi']),
  DaySpec('Friday', ['minimal', 'special']),
  DaySpec('Saturday', ['casual', 'semi', 'special']),
];

/// Exactly three formal days; the other four are casual / semi-casual / minimal.
const officeSpecs = <DaySpec>[
  DaySpec('Monday', ['formal']),
  DaySpec('Tuesday', ['semi', 'minimal']),
  DaySpec('Wednesday', ['formal']),
  DaySpec('Thursday', ['formal']),
  DaySpec('Friday', ['casual', 'minimal']),
  DaySpec('Saturday', ['casual', 'semi']),
  DaySpec('Sunday', ['minimal', 'casual']),
];

Occasion occasionForKind(String kind) {
  switch (kind) {
    case 'casual':
      return builtInById('college');
    case 'semi':
      return builtInById('semi');
    case 'minimal':
      return builtInById('minimal');
    case 'formal':
      return builtInById('formal');
    case 'ethnic':
      return builtInById('ethnic');
    default:
      return builtInById('special');
  }
}

/// Rebuilds a full suggestion (with accessories and reasons) from saved item ids.
OutfitSuggestion? suggestionFromIds(List<Item> all, Occasion occ, List<String> ids, {String? season}) {
  final byId = {for (final i in all) i.id: i};
  Item? top;
  Item? bottom;
  Item? shoes;
  Item? layer;
  for (final id in ids) {
    final it = byId[id];
    if (it == null) return null;
    switch (it.slot) {
      case 'top':
        top ??= it;
        break;
      case 'bottom':
        bottom ??= it;
        break;
      case 'shoes':
        shoes ??= it;
        break;
      case 'layer':
        layer ??= it;
        break;
      default:
        break;
    }
  }
  if (top == null || bottom == null || shoes == null) return null;
  return buildSuggestion(all: all, occasion: occ, top: top, bottom: bottom, shoes: shoes, layer: layer, season: season);
}

class _Entry {
  _Entry(this.s, this.kind, this.occId, {this.bonus = 0, this.loose = false});
  final OutfitSuggestion s;
  final String kind;
  final String occId;
  final double bonus;
  final bool loose;
}

class _Used {
  _Used(this.top, this.bottom, this.shoes, this.key, this.ids, this.kind);
  final String top;
  final String bottom;
  final String shoes;
  final String key;
  final Set<String> ids;
  final String kind;
}

_Used? _usedFromIds(Map<String, Item> byId, List<String> ids, String kind) {
  String? t;
  String? b;
  String? s;
  final core = <String>[];
  for (final id in ids) {
    final it = byId[id];
    if (it == null) continue;
    switch (it.slot) {
      case 'top':
        t ??= id;
        core.add(id);
        break;
      case 'bottom':
        b ??= id;
        core.add(id);
        break;
      case 'shoes':
        s ??= id;
        core.add(id);
        break;
      case 'layer':
        core.add(id);
        break;
      default:
        break;
    }
  }
  if (t == null || b == null || s == null) return null;
  final key = (List<String>.from(ids)..sort()).join('-');
  return _Used(t, b, s, key, core.toSet(), kind);
}

_Used _usedFromEntry(_Entry e) {
  final ids = e.s.itemIds;
  final core = <String>{e.s.top.id, e.s.bottom.id, e.s.shoes.id};
  if (e.s.layer != null) core.add(e.s.layer!.id);
  return _Used(e.s.top.id, e.s.bottom.id, e.s.shoes.id, (List<String>.from(ids)..sort()).join('-'), core, e.kind);
}

bool _hasAny(List<Item> all, Set<String> cats) => all.any((i) => cats.contains(i.category));

/// Candidate outfits for one kind of look.
List<_Entry> _buildPool(String kind, List<Item> all, String season, List<SavedOutfit> favs, int seed, {int? maxFormality}) {
  final out = <_Entry>[];
  List<OutfitSuggestion> gen(Occasion o, int limit) =>
      generateOutfits(all: all, occasion: o, season: season, limit: limit, jitter: 4, seed: seed);

  switch (kind) {
    case 'formal':
      var g = gen(builtInById('formal'), 60);
      if (g.isNotEmpty) {
        out.addAll(g.map((s) => _Entry(s, kind, 'formal')));
      } else {
        g = gen(builtInById('formal_loose'), 60);
        out.addAll(g.map((s) => _Entry(s, kind, 'formal_loose', loose: true)));
      }
      break;
    case 'special':
      for (final f in favs) {
        final occ = _occById(f.occasionId);
        final s = suggestionFromIds(all, occ, f.itemIds, season: season);
        if (s != null) out.add(_Entry(s, kind, occ.id, bonus: 10));
      }
      out.addAll(gen(builtInById('special'), 40).map((s) => _Entry(s, kind, 'special')));
      if (_hasAny(all, {'Veshti', 'Kurta'})) {
        out.addAll(gen(builtInById('ethnic'), 8).map((s) => _Entry(s, kind, 'ethnic', bonus: -4)));
      }
      break;
    case 'casual':
      out.addAll(gen(builtInById(maxFormality != null ? 'trip' : 'college'), 60).map((s) => _Entry(s, kind, maxFormality != null ? 'trip' : 'college')));
      break;
    default:
      final occ = occasionForKind(kind);
      out.addAll(gen(occ, 60).map((s) => _Entry(s, kind, occ.id)));
  }
  if (maxFormality != null) {
    out.removeWhere((e) => e.s.items.any((i) => i.slot != 'accessory' && i.formality > maxFormality));
  }
  return out;
}

Occasion _occById(String id) {
  for (final o in builtInOccasions) {
    if (o.id == id) return o;
  }
  return builtInById('special');
}

_Entry? _pick(
  List<String> kinds,
  List<_Entry> Function(String) pool,
  List<_Used> others,
  Map<String, int> kindUse,
  Random rnd, {
  double jitter = 3,
  Set<String> avoid = const <String>{},
  String? primary,
  bool trip = false,
}) {
  final usedKeys = {for (final u in others) u.key};
  final topUse = <String, int>{};
  final botUse = <String, int>{};
  final shoeUse = <String, int>{};
  final packed = <String>{};
  for (final u in others) {
    topUse[u.top] = (topUse[u.top] ?? 0) + 1;
    botUse[u.bottom] = (botUse[u.bottom] ?? 0) + 1;
    shoeUse[u.shoes] = (shoeUse[u.shoes] ?? 0) + 1;
    packed.addAll(u.ids);
  }
  _Entry? best;
  var bestRank = -1e9;
  for (final k in kinds) {
    final kindPenalty = (kindUse[k] ?? 0) * 6.0 + ((primary != null && k != primary) ? 12.0 : 0.0);
    for (final e in pool(k)) {
      final key = (List<String>.from(e.s.itemIds)..sort()).join('-');
      if (usedKeys.contains(key) || avoid.contains(key)) continue;
      var rank = e.s.score + e.bonus - kindPenalty + rnd.nextDouble() * jitter;
      if (trip) {
        final core = <String>{e.s.top.id, e.s.bottom.id, e.s.shoes.id};
        if (e.s.layer != null) core.add(e.s.layer!.id);
        final fresh = core.where((id) => !packed.contains(id)).length;
        rank -= 9.0 * fresh + 4.0 * (topUse[e.s.top.id] ?? 0);
        if (const {'Sneakers', 'Sandals / Slides', 'Sports shoes', 'Loafers'}.contains(e.s.shoes.category)) rank += 3;
      } else {
        rank -= 18.0 * (topUse[e.s.top.id] ?? 0) + 8.0 * (botUse[e.s.bottom.id] ?? 0) + 3.0 * (shoeUse[e.s.shoes.id] ?? 0);
      }
      if (rank > bestRank) {
        bestRank = rank;
        best = e;
      }
    }
  }
  return best;
}

String _emptyNote(String kind) {
  switch (kind) {
    case 'formal':
      return 'Add a formal shirt, trousers and shoes to unlock this day.';
    case 'minimal':
      return 'Add neutral solid pieces (black, white, grey, navy, beige) for minimal looks.';
    case 'ethnic':
      return 'Add a Veshti and sandals or Mojari to unlock ethnic looks.';
    default:
      return 'Not enough tops, bottoms or shoes for this day yet.';
  }
}

PlanDay _toDay(String day, _Entry? e, List<String> kinds) {
  if (e == null) {
    return PlanDay(day: day, kind: kinds.first, ids: <String>[], occasionId: occasionForKind(kinds.first).id, note: _emptyNote(kinds.first));
  }
  return PlanDay(
    day: day,
    kind: e.kind,
    ids: e.s.itemIds,
    occasionId: e.occId,
    note: e.loose ? 'Closest formal option in your wardrobe' : '',
  );
}

/// Builds a full week. Formal days are filled first, then the rest.
List<PlanDay> generateWeek({
  required List<DaySpec> specs,
  required List<Item> all,
  required String season,
  required List<SavedOutfit> favs,
  int? seed,
}) {
  final rnd = Random(seed);
  final cache = <String, List<_Entry>>{};
  List<_Entry> pool(String k) => cache.putIfAbsent(k, () => _buildPool(k, all, season, favs, rnd.nextInt(1 << 30)));

  final order = List<int>.generate(specs.length, (i) => i);
  order.sort((a, b) {
    int w(DaySpec d) => d.kinds.length == 1 ? 0 : 1;
    final c = w(specs[a]).compareTo(w(specs[b]));
    return c != 0 ? c : a.compareTo(b);
  });
  final chosen = List<_Entry?>.filled(specs.length, null);
  final used = <_Used>[];
  final kindUse = <String, int>{};
  for (final i in order) {
    final e = _pick(specs[i].kinds, pool, used, kindUse, rnd);
    chosen[i] = e;
    if (e != null) {
      used.add(_usedFromEntry(e));
      kindUse[e.kind] = (kindUse[e.kind] ?? 0) + 1;
    }
  }
  return [for (var i = 0; i < specs.length; i++) _toDay(specs[i].day, chosen[i], specs[i].kinds)];
}

/// Replaces one day with a different outfit. Other days are left untouched.
PlanDay regenerateDay({
  required List<PlanDay> plan,
  required int index,
  required List<String> kinds,
  required List<Item> all,
  required String season,
  required List<SavedOutfit> favs,
  bool trip = false,
  int? maxFormality,
}) {
  final rnd = Random(DateTime.now().millisecondsSinceEpoch);
  final byId = {for (final i in all) i.id: i};
  final others = <_Used>[];
  final kindUse = <String, int>{};
  for (var i = 0; i < plan.length; i++) {
    if (i == index) continue;
    final u = _usedFromIds(byId, plan[i].ids, plan[i].kind);
    if (u != null) {
      others.add(u);
      kindUse[plan[i].kind] = (kindUse[plan[i].kind] ?? 0) + 1;
    }
  }
  final current = plan[index];
  final currentKey = (List<String>.from(current.ids)..sort()).join('-');
  final cache = <String, List<_Entry>>{};
  List<_Entry> pool(String k) => cache.putIfAbsent(k, () => _buildPool(k, all, season, favs, rnd.nextInt(1 << 30), maxFormality: maxFormality));
  final e = _pick(kinds, pool, others, kindUse, rnd, jitter: 12, avoid: {currentKey}, trip: trip, primary: trip ? current.kind : null);
  if (e == null) {
    return PlanDay(
      day: current.day,
      kind: current.kind,
      ids: current.ids,
      occasionId: current.occasionId,
      note: current.ids.isEmpty ? _emptyNote(current.kind) : 'No other outfit available. Add more pieces for new options.',
    );
  }
  return _toDay(current.day, e, kinds);
}

// --------------------------------------------------------------------- trip --

const tripKinds = ['casual', 'minimal', 'semi', 'ethnic', 'special'];

List<String> availableTripKinds(List<Item> all, String season, List<SavedOutfit> favs) {
  final kinds = <String>[];
  for (final k in tripKinds) {
    if (_buildPool(k, all, season, favs, 1, maxFormality: 3).isNotEmpty) kinds.add(k);
  }
  return kinds;
}

/// One non-formal outfit per day. Pieces are reused on purpose to keep the bag light.
List<PlanDay> generateTrip({
  required int days,
  required List<Item> all,
  required String season,
  required List<SavedOutfit> favs,
  int? seed,
}) {
  final rnd = Random(seed);
  final cache = <String, List<_Entry>>{};
  List<_Entry> pool(String k) => cache.putIfAbsent(k, () => _buildPool(k, all, season, favs, rnd.nextInt(1 << 30), maxFormality: 3));
  final kinds = <String>[];
  for (final k in tripKinds) {
    if (pool(k).isNotEmpty) kinds.add(k);
  }
  if (kinds.isEmpty) {
    return [for (var d = 1; d <= days; d++) PlanDay(day: 'Day $d', kind: 'casual', ids: <String>[], occasionId: 'trip', note: _emptyNote('casual'))];
  }
  final used = <_Used>[];
  final kindUse = <String, int>{};
  final out = <PlanDay>[];
  for (var d = 0; d < days; d++) {
    final primary = kinds[d % kinds.length];
    final e = _pick(kinds, pool, used, kindUse, rnd, jitter: 2, primary: primary, trip: true);
    if (e != null) {
      used.add(_usedFromEntry(e));
      kindUse[e.kind] = (kindUse[e.kind] ?? 0) + 1;
    }
    out.add(_toDay('Day ${d + 1}', e, [primary]));
  }
  return out;
}

class PackLine {
  PackLine(this.item, this.days);
  final Item item;

  /// 1-based day numbers that use this piece.
  final List<int> days;
}

/// Everything to pack, grouped by slot, with the days each piece is used.
Map<String, List<PackLine>> packingList(List<Item> all, List<PlanDay> plan) {
  final byId = {for (final i in all) i.id: i};
  final lines = <String, PackLine>{};
  for (var d = 0; d < plan.length; d++) {
    for (final id in plan[d].ids) {
      final it = byId[id];
      if (it == null) continue;
      lines.putIfAbsent(id, () => PackLine(it, <int>[])).days.add(d + 1);
    }
  }
  final grouped = <String, List<PackLine>>{};
  for (final l in lines.values) {
    grouped.putIfAbsent(l.item.slot, () => <PackLine>[]).add(l);
  }
  for (final v in grouped.values) {
    v.sort((a, b) => b.days.length.compareTo(a.days.length));
  }
  return grouped;
}
