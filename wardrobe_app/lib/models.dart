import 'data/catalog.dart';
import 'util.dart';

class Item {
  Item({
    required this.id,
    required this.name,
    required this.category,
    required this.colorName,
    this.pattern = 'Solid',
    this.formality = 2,
    Set<String>? seasons,
    Set<String>? styles,
    this.photo,
    this.brand = '',
    this.price = 0,
    this.wornCount = 0,
    this.lastWorn,
    this.favorite = false,
    this.notes = '',
    int? addedAt,
  })  : seasons = seasons ?? <String>{},
        styles = styles ?? <String>{},
        addedAt = addedAt ?? nowMs();

  final String id;
  String name;
  String category;
  String colorName;
  String pattern;
  int formality;
  Set<String> seasons;
  Set<String> styles;

  /// File name inside the app's photo folder (not a full path).
  String? photo;
  String brand;
  double price;
  int wornCount;
  int? lastWorn;
  bool favorite;
  String notes;
  final int addedAt;

  Cat get cat => catByName(category);
  String get slot => cat.slot;
  String get emoji => cat.emoji;
  String get title => name.isEmpty ? '$colorName $category' : name;

  /// Item prepared from category defaults.
  factory Item.fromCategory(String category, String colorName, {String name = ''}) {
    final c = catByName(category);
    return Item(
      id: newId(),
      name: name,
      category: category,
      colorName: colorName,
      formality: c.formality,
      seasons: c.seasons.toSet(),
      styles: c.styles.toSet(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'color': colorName,
        'pattern': pattern,
        'formality': formality,
        'seasons': seasons.toList(),
        'styles': styles.toList(),
        'photo': photo,
        'brand': brand,
        'price': price,
        'wornCount': wornCount,
        'lastWorn': lastWorn,
        'favorite': favorite,
        'notes': notes,
        'addedAt': addedAt,
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        category: (j['category'] ?? 'T-shirt') as String,
        colorName: (j['color'] ?? 'Black') as String,
        pattern: (j['pattern'] ?? 'Solid') as String,
        formality: (j['formality'] ?? 2) as int,
        seasons: ((j['seasons'] ?? <dynamic>[]) as List).map((e) => e.toString()).toSet(),
        styles: ((j['styles'] ?? <dynamic>[]) as List).map((e) => e.toString()).toSet(),
        photo: j['photo'] as String?,
        brand: (j['brand'] ?? '') as String,
        price: ((j['price'] ?? 0) as num).toDouble(),
        wornCount: (j['wornCount'] ?? 0) as int,
        lastWorn: j['lastWorn'] as int?,
        favorite: (j['favorite'] ?? false) as bool,
        notes: (j['notes'] ?? '') as String,
        addedAt: (j['addedAt'] ?? nowMs()) as int,
      );
}

class SavedOutfit {
  SavedOutfit({
    required this.id,
    required this.name,
    required this.occasionId,
    required this.itemIds,
    int? createdAt,
    this.wornCount = 0,
    this.lastWorn,
  }) : createdAt = createdAt ?? nowMs();

  final String id;
  String name;
  final String occasionId;
  final List<String> itemIds;
  final int createdAt;
  int wornCount;
  int? lastWorn;

  String get key => (List<String>.from(itemIds)..sort()).join('-');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'occasion': occasionId,
        'items': itemIds,
        'createdAt': createdAt,
        'wornCount': wornCount,
        'lastWorn': lastWorn,
      };

  factory SavedOutfit.fromJson(Map<String, dynamic> j) => SavedOutfit(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        occasionId: (j['occasion'] ?? 'casual') as String,
        itemIds: ((j['items'] ?? <dynamic>[]) as List).map((e) => e.toString()).toList(),
        createdAt: (j['createdAt'] ?? nowMs()) as int,
        wornCount: (j['wornCount'] ?? 0) as int,
        lastWorn: j['lastWorn'] as int?,
      );
}

class WearLog {
  WearLog({required this.id, required this.day, required this.occasionId, required this.itemIds});

  final String id;
  final int day; // yyyymmdd
  final String occasionId;
  final List<String> itemIds;

  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'occasion': occasionId, 'items': itemIds};

  factory WearLog.fromJson(Map<String, dynamic> j) => WearLog(
        id: j['id'] as String,
        day: j['day'] as int,
        occasionId: (j['occasion'] ?? 'casual') as String,
        itemIds: ((j['items'] ?? <dynamic>[]) as List).map((e) => e.toString()).toList(),
      );
}

class CustomOccasion {
  CustomOccasion({required this.id, required this.name, required this.emoji, required this.minF, required this.maxF, required this.idealF});

  final String id;
  final String name;
  final String emoji;
  final int minF;
  final int maxF;
  final int idealF;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'emoji': emoji, 'minF': minF, 'maxF': maxF, 'idealF': idealF};

  factory CustomOccasion.fromJson(Map<String, dynamic> j) => CustomOccasion(
        id: j['id'] as String,
        name: (j['name'] ?? 'Custom') as String,
        emoji: (j['emoji'] ?? '✨') as String,
        minF: (j['minF'] ?? 1) as int,
        maxF: (j['maxF'] ?? 5) as int,
        idealF: (j['idealF'] ?? 3) as int,
      );

  Occasion toOccasion() => customOccasionToOccasion(id, name, emoji, minF, maxF, idealF);
}


/// One day of a college / office week or a trip.
class PlanDay {
  PlanDay({required this.day, required this.kind, required this.ids, required this.occasionId, this.note = ''});

  final String day;

  /// casual | semi | minimal | formal | special | ethnic
  String kind;
  List<String> ids;
  String occasionId;
  String note;

  Map<String, dynamic> toJson() => {'day': day, 'kind': kind, 'ids': ids, 'occ': occasionId, 'note': note};

  factory PlanDay.fromJson(Map<String, dynamic> j) => PlanDay(
        day: (j['day'] ?? '') as String,
        kind: (j['kind'] ?? 'casual') as String,
        ids: ((j['ids'] ?? <dynamic>[]) as List).map((e) => e.toString()).toList(),
        occasionId: (j['occ'] ?? 'casual') as String,
        note: (j['note'] ?? '') as String,
      );
}
