import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/catalog.dart';
import 'models.dart';
import 'util.dart';

/// All app data lives in one JSON file on the phone (no account, no server).
class Store extends ChangeNotifier {
  Store._();
  static final Store I = Store._();

  final List<Item> items = [];
  final List<SavedOutfit> saved = [];
  final List<WearLog> logs = [];
  final List<CustomOccasion> customs = [];
  final Set<String> wishlist = {};

  /// Saved week plans: 'college', 'office' and 'trip'.
  final Map<String, List<PlanDay>> plans = {};
  int tripDays = 5;

  /// Item ids ticked off in the packing checklist.
  final Set<String> packed = {};
  Set<String> styleGoals = {'Casual', 'Smart casual', 'Classic'};

  /// auto | hot | mild | cold
  String seasonMode = 'auto';

  late Directory _dir;
  late Directory photoDir;
  late File _file;

  Future<void> load() async {
    _dir = await getApplicationDocumentsDirectory();
    photoDir = Directory(p.join(_dir.path, 'wardrobe_photos'));
    if (!photoDir.existsSync()) photoDir.createSync(recursive: true);
    _file = File(p.join(_dir.path, 'wardrobe.json'));
    if (!_file.existsSync()) return;
    try {
      final j = jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
      items
        ..clear()
        ..addAll(((j['items'] ?? <dynamic>[]) as List).map((e) => Item.fromJson(Map<String, dynamic>.from(e as Map))));
      saved
        ..clear()
        ..addAll(((j['saved'] ?? <dynamic>[]) as List).map((e) => SavedOutfit.fromJson(Map<String, dynamic>.from(e as Map))));
      logs
        ..clear()
        ..addAll(((j['logs'] ?? <dynamic>[]) as List).map((e) => WearLog.fromJson(Map<String, dynamic>.from(e as Map))));
      customs
        ..clear()
        ..addAll(((j['customs'] ?? <dynamic>[]) as List).map((e) => CustomOccasion.fromJson(Map<String, dynamic>.from(e as Map))));
      wishlist
        ..clear()
        ..addAll(((j['wishlist'] ?? <dynamic>[]) as List).map((e) => e.toString()));
      plans.clear();
      final pj = (j['plans'] ?? <String, dynamic>{}) as Map;
      pj.forEach((k, v) {
        plans[k.toString()] = ((v ?? <dynamic>[]) as List).map((e) => PlanDay.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      });
      tripDays = (j['tripDays'] ?? 5) as int;
      packed
        ..clear()
        ..addAll(((j['packed'] ?? <dynamic>[]) as List).map((e) => e.toString()));
      final goals = ((j['styleGoals'] ?? <dynamic>[]) as List).map((e) => e.toString()).toSet();
      if (goals.isNotEmpty) styleGoals = goals;
      seasonMode = (j['seasonMode'] ?? 'auto') as String;
    } catch (_) {
      // A damaged file should not stop the app from opening.
    }
  }

  Future<void> _writeOnce() async {
    final data = jsonEncode({
      'items': items.map((e) => e.toJson()).toList(),
      'saved': saved.map((e) => e.toJson()).toList(),
      'logs': logs.map((e) => e.toJson()).toList(),
      'customs': customs.map((e) => e.toJson()).toList(),
      'wishlist': wishlist.toList(),
      'plans': plans.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
      'tripDays': tripDays,
      'packed': packed.toList(),
      'styleGoals': styleGoals.toList(),
      'seasonMode': seasonMode,
    });
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(_file.path);
  }

  bool _saving = false;
  bool _dirty = false;

  /// Saves one at a time. Changes made while a save is running are written in
  /// one more pass afterwards, so quick back-to-back edits never overlap.
  Future<void> _save() async {
    _dirty = true;
    if (_saving) return;
    _saving = true;
    try {
      while (_dirty) {
        _dirty = false;
        try {
          await _writeOnce();
        } catch (_) {
          // A failed write is retried by the next change.
        }
      }
    } finally {
      _saving = false;
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ---------------------------------------------------------------- season --

  /// hot | mild | cold
  String get season {
    if (seasonMode != 'auto') return seasonMode;
    final m = DateTime.now().month;
    if (m == 12 || m <= 2) return 'cold';
    if (m >= 3 && m <= 9) return 'hot';
    return 'mild';
  }

  // ----------------------------------------------------------------- items --

  Item? itemById(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  File? photoFile(Item i) {
    if (i.photo == null) return null;
    final f = File(p.join(photoDir.path, i.photo!));
    return f.existsSync() ? f : null;
  }

  /// Copies a picked or captured photo into app storage and returns its file name.
  Future<String> importPhoto(String sourcePath) async {
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final name = '${newId()}$ext';
    await File(sourcePath).copy(p.join(photoDir.path, name));
    return name;
  }

  Future<void> deletePhotoFile(String? name) async {
    if (name == null) return;
    final f = File(p.join(photoDir.path, name));
    if (f.existsSync()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  void upsertItem(Item item) {
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.insert(0, item);
    }
    _changed();
  }

  Future<void> deleteItem(Item item) async {
    items.removeWhere((e) => e.id == item.id);
    saved.removeWhere((o) => o.itemIds.contains(item.id));
    await deletePhotoFile(item.photo);
    _changed();
  }

  void toggleFavorite(Item item) {
    item.favorite = !item.favorite;
    _changed();
  }

  // --------------------------------------------------------------- outfits --

  bool isSaved(List<String> ids) {
    final key = (List<String>.from(ids)..sort()).join('-');
    return saved.any((o) => o.key == key);
  }

  void saveOutfit(String occasionId, List<String> ids, {String? name}) {
    if (isSaved(ids)) return;
    saved.insert(0, SavedOutfit(id: newId(), name: name ?? 'Outfit ${saved.length + 1}', occasionId: occasionId, itemIds: List<String>.from(ids)));
    _changed();
  }

  void unsaveOutfit(List<String> ids) {
    final key = (List<String>.from(ids)..sort()).join('-');
    saved.removeWhere((o) => o.key == key);
    _changed();
  }

  void renameSaved(SavedOutfit o, String name) {
    o.name = name;
    _changed();
  }

  void deleteSaved(SavedOutfit o) {
    saved.removeWhere((x) => x.id == o.id);
    _changed();
  }

  /// Records that these pieces were worn today.
  void markWorn(List<String> ids, String occasionId) {
    final now = nowMs();
    for (final id in ids) {
      final it = itemById(id);
      if (it != null) {
        it.wornCount++;
        it.lastWorn = now;
      }
    }
    final key = (List<String>.from(ids)..sort()).join('-');
    for (final o in saved) {
      if (o.key == key) {
        o.wornCount++;
        o.lastWorn = now;
      }
    }
    logs.insert(0, WearLog(id: newId(), day: dayKeyOf(DateTime.now()), occasionId: occasionId, itemIds: List<String>.from(ids)));
    _changed();
  }

  void removeLog(WearLog log) {
    logs.removeWhere((l) => l.id == log.id);
    _changed();
  }

  // ------------------------------------------------------------ occasions --

  List<Occasion> get allOccasions => [...builtInOccasions, ...customs.map((c) => c.toOccasion())];

  Occasion occasionById(String id) {
    for (final o in allOccasions) {
      if (o.id == id) return o;
    }
    return builtInOccasions.first;
  }

  void addCustomOccasion(CustomOccasion c) {
    customs.add(c);
    _changed();
  }

  void deleteCustomOccasion(String id) {
    customs.removeWhere((c) => c.id == id);
    _changed();
  }

  // ----------------------------------------------------------------- plans --

  void setPlan(String key, List<PlanDay> days) {
    plans[key] = days;
    _changed();
  }

  void setPlanDay(String key, int index, PlanDay day) {
    final list = plans[key];
    if (list == null || index < 0 || index >= list.length) return;
    list[index] = day;
    _changed();
  }

  void clearPlan(String key) {
    plans.remove(key);
    if (key == 'trip') packed.clear();
    _changed();
  }

  void setTripDays(int n) {
    tripDays = n;
    _changed();
  }

  void togglePacked(String itemId) {
    if (!packed.add(itemId)) packed.remove(itemId);
    _changed();
  }

  void clearPacked() {
    packed.clear();
    _changed();
  }

  // -------------------------------------------------------------- settings --

  void setSeasonMode(String m) {
    seasonMode = m;
    _changed();
  }

  void toggleStyleGoal(String s) {
    final next = {...styleGoals};
    if (next.contains(s)) {
      if (next.length > 1) next.remove(s);
    } else {
      next.add(s);
    }
    styleGoals = next;
    _changed();
  }

  void toggleWishlist(String slotId) {
    if (!wishlist.add(slotId)) wishlist.remove(slotId);
    _changed();
  }

  Future<void> clearAll() async {
    for (final i in List<Item>.from(items)) {
      await deletePhotoFile(i.photo);
    }
    items.clear();
    saved.clear();
    logs.clear();
    customs.clear();
    wishlist.clear();
    plans.clear();
    packed.clear();
    styleGoals = {'Casual', 'Smart casual', 'Classic'};
    seasonMode = 'auto';
    _changed();
  }

  // ---------------------------------------------------------------- picker --

  static final ImagePicker _picker = ImagePicker();

  static Future<String?> takePhoto() async {
    final x = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1400, imageQuality: 85);
    return x?.path;
  }

  static Future<List<String>> pickFromGallery({bool multiple = true}) async {
    if (multiple) {
      final xs = await _picker.pickMultiImage(maxWidth: 1400, imageQuality: 85);
      return xs.map((e) => e.path).toList();
    }
    final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1400, imageQuality: 85);
    return x == null ? <String>[] : [x.path];
  }
}
