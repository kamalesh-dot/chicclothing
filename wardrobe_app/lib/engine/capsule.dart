import '../data/catalog.dart';
import '../models.dart';
import 'outfit_engine.dart';

/// Occasions used to measure how many outfits a new piece would unlock.
const unlockOccasionIds = ['college', 'office', 'casual', 'party', 'date', 'minimal', 'ethnic'];

int slotWeight(int priority) => priority == 1 ? 3 : (priority == 2 ? 2 : 1);

String priorityLabel(int priority) => priority == 1 ? 'Essential' : (priority == 2 ? 'Important' : 'Style extra');

bool slotMatches(CapsuleSlot s, Item i) {
  if (!s.categories.contains(i.category)) return false;
  if (s.colors.isNotEmpty && !s.colors.contains(i.colorName)) return false;
  if (s.nonSolid && i.pattern == 'Solid') return false;
  return true;
}

/// Core + important pieces always count; style extras only for chosen styles.
List<CapsuleSlot> relevantSlots(Set<String> goals) => capsuleSlots
    .where((s) => s.priority <= 2 || s.styles.isEmpty || s.styles.any((st) => goals.contains(st)))
    .toList();

class SlotStatus {
  SlotStatus(this.slot, this.owned);
  final CapsuleSlot slot;
  final List<Item> owned;

  /// Extra "good" outfits this piece would add (filled by [computeUnlocks]).
  int unlocks = 0;

  /// True when the wardrobe cannot make any outfit yet, so a piece is foundational.
  bool foundation = false;

  bool get covered => owned.isNotEmpty;
}

class CapsuleReport {
  CapsuleReport({
    required this.statuses,
    required this.completeness,
    required this.styleCoverage,
    required this.outfitCounts,
  });

  final List<SlotStatus> statuses;
  final double completeness;
  final Map<String, double> styleCoverage;

  /// occasion id -> good outfit count with the current wardrobe
  final Map<String, int> outfitCounts;

  List<SlotStatus> get missing => statuses.where((s) => !s.covered).toList();
  List<SlotStatus> get covered => statuses.where((s) => s.covered).toList();
}

CapsuleReport analyzeCapsule(List<Item> items, Set<String> goals, List<Occasion> occasionsToCount) {
  final slots = relevantSlots(goals);
  final statuses = <SlotStatus>[];
  var total = 0;
  var have = 0;
  for (final s in slots) {
    final owned = items.where((i) => slotMatches(s, i)).toList();
    statuses.add(SlotStatus(s, owned));
    total += slotWeight(s.priority);
    if (owned.isNotEmpty) have += slotWeight(s.priority);
  }
  final styleCoverage = <String, double>{};
  for (final st in allStyles) {
    final rel = statuses.where((x) => x.slot.styles.contains(st)).toList();
    if (rel.isEmpty) continue;
    styleCoverage[st] = rel.where((x) => x.covered).length / rel.length;
  }
  final counts = <String, int>{};
  for (final o in occasionsToCount) {
    counts[o.id] = countGoodOutfits(items, o);
  }
  return CapsuleReport(
    statuses: statuses,
    completeness: total == 0 ? 0 : have * 100 / total,
    styleCoverage: styleCoverage,
    outfitCounts: counts,
  );
}

/// Virtual item representing a piece the user could buy.
Item virtualItemFor(CapsuleSlot s) {
  final it = Item.fromCategory(s.primaryCategory, s.primaryColor, name: s.label);
  if (s.nonSolid) it.pattern = 'Striped';
  return it;
}

/// For each missing slot, count how many more good outfits it would unlock.
/// Yields to the UI between candidates.
Future<void> computeUnlocks(
  CapsuleReport report,
  List<Item> items,
  List<Occasion> occasions, {
  void Function(double progress)? onProgress,
}) async {
  final base = <String, int>{};
  var anyOutfit = false;
  for (final o in occasions) {
    final n = countGoodOutfits(items, o);
    base[o.id] = n;
    if (n > 0) anyOutfit = true;
  }
  final missing = report.missing;
  for (var k = 0; k < missing.length; k++) {
    final st = missing[k];
    if (st.slot.categories.every((c) => catByName(c).slot == 'accessory')) {
      st.unlocks = 0;
    } else {
      final withItem = [...items, virtualItemFor(st.slot)];
      var extra = 0;
      for (final o in occasions) {
        final n = countGoodOutfits(withItem, o);
        extra += n - (base[o.id] ?? 0);
      }
      st.unlocks = extra < 0 ? 0 : extra;
    }
    st.foundation = !anyOutfit;
    if (onProgress != null) onProgress((k + 1) / missing.length);
    await Future<void>.delayed(Duration.zero);
  }
}

/// Order for the "buy next" list: higher priority and bigger unlock first.
int compareMissing(SlotStatus a, SlotStatus b, Set<String> goals) {
  double score(SlotStatus s) {
    var v = slotWeight(s.slot.priority) * 20.0 + s.unlocks.clamp(0, 60).toDouble();
    if (s.slot.styles.any(goals.contains)) v += 8;
    return v;
  }

  return score(b).compareTo(score(a));
}
