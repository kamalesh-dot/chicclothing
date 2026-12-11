// Static knowledge used by the suggestion engine: clothing categories,
// colours, occasions and the capsule-wardrobe blueprint (menswear).

class Cat {
  const Cat(this.name, this.slot, this.emoji, this.formality, this.warmth, this.seasons, this.styles, {this.group = ''});
  final String name;

  /// top | layer | bottom | shoes | accessory
  final String slot;
  final String emoji;

  /// 1 = very casual … 5 = fully formal
  final int formality;

  /// 0 light, 1 medium, 2 heavy
  final int warmth;
  final List<String> seasons;
  final List<String> styles;

  /// Optional display group (e.g. 'Traditional wear'). Empty = use the slot name.
  final String group;

  String get groupLabel => group.isNotEmpty ? group : (slotLabels[slot] ?? slot);
}

const allSeasons = ['hot', 'mild', 'cold'];
const seasonLabels = {'hot': 'Hot', 'mild': 'Mild', 'cold': 'Cold'};
const seasonEmoji = {'hot': '☀️', 'mild': '🌤️', 'cold': '❄️'};

const allStyles = ['Casual', 'Smart casual', 'Classic', 'Streetwear', 'Minimal', 'Ethnic', 'Sporty'];
const styleEmoji = {
  'Casual': '😎',
  'Smart casual': '🧑‍💼',
  'Classic': '🤵',
  'Streetwear': '🛹',
  'Minimal': '⚪',
  'Ethnic': '🪔',
  'Sporty': '🏃',
};

const patterns = ['Solid', 'Striped', 'Checked', 'Printed', 'Textured'];

const slotOrder = ['top', 'layer', 'bottom', 'shoes', 'accessory'];
const slotLabels = {
  'top': 'Tops',
  'layer': 'Layers',
  'bottom': 'Bottoms',
  'shoes': 'Shoes',
  'accessory': 'Accessories',
};
const slotSingular = {
  'top': 'Top',
  'layer': 'Layer',
  'bottom': 'Bottom',
  'shoes': 'Shoes',
  'accessory': 'Accessory',
};

/// Order of groups in the category picker.
const groupOrder = ['Tops', 'Layers', 'Bottoms', 'Traditional wear', 'Shoes', 'Accessories'];

const formalityLabels = {
  1: 'Very casual',
  2: 'Casual',
  3: 'Smart casual',
  4: 'Formal',
  5: 'Very formal',
};

const catalogCats = <Cat>[
  // Tops
  Cat('T-shirt', 'top', '👕', 2, 0, ['hot', 'mild'], ['Casual', 'Streetwear', 'Minimal']),
  Cat('Essential T-shirt', 'top', '👕', 2, 0, ['hot', 'mild'], ['Casual', 'Minimal', 'Streetwear']),
  Cat('Oversized T-shirt', 'top', '👕', 1, 0, ['hot', 'mild'], ['Casual', 'Streetwear']),
  Cat('Full-sleeve T-shirt', 'top', '👕', 2, 1, ['mild', 'cold'], ['Casual', 'Minimal', 'Streetwear']),
  Cat('Sweatshirt', 'top', '🧥', 2, 2, ['mild', 'cold'], ['Casual', 'Streetwear', 'Minimal']),
  Cat('Shirt', 'top', '👔', 3, 0, ['hot', 'mild'], ['Casual', 'Smart casual', 'Minimal']),
  Cat('Polo', 'top', '👕', 3, 0, ['hot', 'mild'], ['Casual', 'Smart casual', 'Classic', 'Minimal']),
  Cat('Casual shirt', 'top', '👔', 3, 0, ['hot', 'mild'], ['Casual', 'Smart casual']),
  Cat('Formal shirt', 'top', '👔', 4, 0, ['hot', 'mild', 'cold'], ['Classic', 'Smart casual']),
  Cat('Kurta', 'top', '👘', 3, 0, ['hot', 'mild', 'cold'], ['Ethnic'], group: 'Traditional wear'),
  Cat('Sweater', 'top', '🧶', 3, 2, ['mild', 'cold'], ['Classic', 'Smart casual', 'Minimal', 'Casual']),
  Cat('Hoodie', 'top', '🧥', 1, 2, ['mild', 'cold'], ['Casual', 'Streetwear', 'Sporty']),
  Cat('Sports tee', 'top', '🎽', 1, 0, ['hot', 'mild', 'cold'], ['Sporty']),
  // Layers
  Cat('Blazer', 'layer', '🤵', 4, 1, ['mild', 'cold'], ['Classic', 'Smart casual']),
  Cat('Jacket', 'layer', '🧥', 2, 2, ['cold'], ['Casual', 'Streetwear']),
  Cat('Denim jacket', 'layer', '🧥', 2, 1, ['mild', 'cold'], ['Casual', 'Streetwear']),
  Cat('Bomber jacket', 'layer', '🧥', 2, 1, ['mild', 'cold'], ['Casual', 'Streetwear', 'Smart casual']),
  Cat('Overshirt', 'layer', '🧥', 2, 1, ['mild', 'cold'], ['Casual', 'Smart casual', 'Minimal']),
  Cat('Nehru jacket', 'layer', '🧥', 4, 1, ['hot', 'mild', 'cold'], ['Ethnic'], group: 'Traditional wear'),
  // Bottoms
  Cat('Jeans', 'bottom', '👖', 2, 0, ['hot', 'mild', 'cold'], ['Casual', 'Smart casual', 'Streetwear']),
  Cat('Chinos', 'bottom', '👖', 3, 0, ['hot', 'mild', 'cold'], ['Smart casual', 'Classic', 'Casual', 'Minimal']),
  Cat('Formal trousers', 'bottom', '👖', 4, 0, ['hot', 'mild', 'cold'], ['Classic', 'Smart casual']),
  Cat('Shorts', 'bottom', '🩳', 1, 0, ['hot', 'mild'], ['Casual', 'Sporty', 'Streetwear']),
  Cat('Joggers', 'bottom', '👖', 1, 0, ['hot', 'mild', 'cold'], ['Sporty', 'Streetwear', 'Casual']),
  Cat('Cargo pants', 'bottom', '👖', 2, 0, ['hot', 'mild', 'cold'], ['Streetwear', 'Casual']),
  Cat('Pyjama / Churidar', 'bottom', '👖', 3, 0, ['hot', 'mild', 'cold'], ['Ethnic'], group: 'Traditional wear'),
  Cat('Casual trousers', 'bottom', '👖', 3, 0, ['hot', 'mild', 'cold'], ['Casual', 'Smart casual', 'Minimal']),
  Cat('Linen pants', 'bottom', '👖', 3, 0, ['hot', 'mild'], ['Casual', 'Smart casual', 'Minimal']),
  Cat('Veshti', 'bottom', '🪔', 3, 0, ['hot', 'mild', 'cold'], ['Ethnic'], group: 'Traditional wear'),
  // Shoes
  Cat('Sneakers', 'shoes', '👟', 2, 0, ['hot', 'mild', 'cold'], ['Casual', 'Streetwear', 'Minimal', 'Smart casual']),
  Cat('Formal shoes', 'shoes', '👞', 5, 0, ['hot', 'mild', 'cold'], ['Classic']),
  Cat('Loafers', 'shoes', '👞', 4, 0, ['hot', 'mild', 'cold'], ['Classic', 'Smart casual', 'Minimal']),
  Cat('Sandals / Slides', 'shoes', '🩴', 1, 0, ['hot', 'mild'], ['Casual']),
  Cat('Sports shoes', 'shoes', '👟', 1, 0, ['hot', 'mild', 'cold'], ['Sporty']),
  Cat('Boots', 'shoes', '🥾', 3, 0, ['mild', 'cold'], ['Streetwear', 'Casual', 'Smart casual']),
  Cat('Mojari / Kolhapuri', 'shoes', '🥿', 3, 0, ['hot', 'mild', 'cold'], ['Ethnic'], group: 'Traditional wear'),
  // Accessories
  Cat('Belt', 'accessory', '🪢', 3, 0, ['hot', 'mild', 'cold'], <String>[]),
  Cat('Watch', 'accessory', '⌚', 3, 0, ['hot', 'mild', 'cold'], <String>[]),
  Cat('Bracelet', 'accessory', '📿', 2, 0, ['hot', 'mild', 'cold'], <String>[]),
  Cat('Cap', 'accessory', '🧢', 1, 0, ['hot', 'mild', 'cold'], <String>[]),
  Cat('Sunglasses', 'accessory', '🕶️', 2, 0, ['hot', 'mild', 'cold'], <String>[]),
  Cat('Bag', 'accessory', '🎒', 2, 0, ['hot', 'mild', 'cold'], <String>[]),
];

Cat catByName(String name) => catalogCats.firstWhere((c) => c.name == name, orElse: () => catalogCats.first);

List<Cat> catsForSlot(String slot) => catalogCats.where((c) => c.slot == slot).toList();

List<Cat> catsForGroup(String group) => catalogCats.where((c) => c.groupLabel == group).toList();

// ---------------------------------------------------------------- colours --

class ColorDef {
  const ColorDef(this.name, this.value, {this.neutral = false, this.hue = 0});
  final String name;
  final int value; // 0xAARRGGBB
  final bool neutral;
  final double hue; // degrees, for chromatic colours
}

const colorDefs = <ColorDef>[
  ColorDef('Black', 0xFF1A1A1A, neutral: true),
  ColorDef('White', 0xFFF5F5F5, neutral: true),
  ColorDef('Grey', 0xFF9E9E9E, neutral: true),
  ColorDef('Charcoal', 0xFF4A4A4A, neutral: true),
  ColorDef('Navy', 0xFF1F2A44, neutral: true),
  ColorDef('Denim', 0xFF4B6A8F, neutral: true),
  ColorDef('Beige', 0xFFD8C3A5, neutral: true),
  ColorDef('Cream', 0xFFF3EAD3, neutral: true),
  ColorDef('Khaki', 0xFFB5A27A, neutral: true),
  ColorDef('Brown', 0xFF6B4423, neutral: true),
  ColorDef('Tan', 0xFFB07D4F, neutral: true),
  ColorDef('Olive', 0xFF6B7035, neutral: true),
  ColorDef('Blue', 0xFF2F6FDE, hue: 215),
  ColorDef('Light blue', 0xFF9CC3E6, hue: 205),
  ColorDef('Teal', 0xFF1F8A8A, hue: 180),
  ColorDef('Green', 0xFF2E8B57, hue: 145),
  ColorDef('Maroon', 0xFF6D1F2F, hue: 350),
  ColorDef('Red', 0xFFC62828, hue: 0),
  ColorDef('Orange', 0xFFE67E22, hue: 28),
  ColorDef('Mustard', 0xFFD4A017, hue: 45),
  ColorDef('Yellow', 0xFFF2D338, hue: 52),
  ColorDef('Pink', 0xFFE88FB0, hue: 340),
  ColorDef('Purple', 0xFF6A3D9A, hue: 270),
];

ColorDef colorByName(String name) => colorDefs.firstWhere((c) => c.name == name, orElse: () => colorDefs.first);

// -------------------------------------------------------------- occasions --

class Occasion {
  Occasion({
    required this.id,
    required this.name,
    required this.emoji,
    required this.minF,
    required this.maxF,
    required this.idealF,
    this.blocked = const <String>{},
    this.only,
    this.onlyTops,
    this.onlyBottoms,
    this.onlyShoes,
    this.onlyLayers,
    this.blurb = '',
    this.styles = const <String>[],
    this.wantsLayer = false,
    this.custom = false,
    this.neutralOnly = false,
    this.solidOnly = false,
    this.accessoryLevel = 1,
    this.bracelet = false,
    this.hidden = false,
  });

  final String id;
  final String name;
  final String emoji;
  final int minF;
  final int maxF;
  final int idealF;
  final Set<String> blocked;

  /// Whitelist of categories (used by the gym).
  final Set<String>? only;
  final Set<String>? onlyTops;
  final Set<String>? onlyBottoms;
  final Set<String>? onlyShoes;
  final Set<String>? onlyLayers;
  final String blurb;
  final List<String> styles;
  final bool wantsLayer;
  final bool custom;

  /// Minimal look: neutral bottoms / shoes / layers, a neutral or muted top.
  final bool neutralOnly;
  final bool solidOnly;

  /// 0 = watch only, 1 = belt + watch, 2 = belt + watch + bracelet + extra
  final int accessoryLevel;

  /// Always suggest a bracelet (ethnic looks).
  final bool bracelet;

  /// Used internally (planners); not shown in "More occasions".
  final bool hidden;
}

const mutedTopColors = <String>{'Light blue', 'Teal', 'Maroon'};
const tees = <String>{'T-shirt', 'Essential T-shirt', 'Oversized T-shirt', 'Full-sleeve T-shirt', 'Sweatshirt'};

const _ethnic = <String>{'Kurta', 'Pyjama / Churidar', 'Nehru jacket', 'Mojari / Kolhapuri', 'Veshti'};
const _sporty = <String>{'Sports tee', 'Sports shoes'};

final List<Occasion> builtInOccasions = [
  Occasion(
    id: 'college',
    name: 'College',
    emoji: '🎓',
    minF: 1,
    maxF: 3,
    idealF: 2,
    blocked: {'Blazer', 'Formal shoes', 'Formal trousers', 'Nehru jacket', 'Pyjama / Churidar', 'Mojari / Kolhapuri', 'Veshti', ..._sporty},
    blurb: 'Comfortable, easy and presentable',
    styles: ['Casual', 'Smart casual', 'Streetwear'],
  ),
  Occasion(
    id: 'office',
    name: 'Office',
    emoji: '💼',
    minF: 3,
    maxF: 5,
    idealF: 4,
    blocked: {
      ...tees, 'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Jacket', 'Denim jacket', 'Bomber jacket', //
      ..._sporty, ..._ethnic,
    },
    blurb: 'Sharp and professional',
    styles: ['Classic', 'Smart casual'],
  ),
  Occasion(
    id: 'casual',
    name: 'Casual outing',
    emoji: '🌆',
    minF: 1,
    maxF: 3,
    idealF: 2,
    blocked: {'Nehru jacket', 'Pyjama / Churidar', 'Mojari / Kolhapuri', 'Veshti', ..._sporty},
    blurb: 'Friends, shopping or a weekend out. Casual and smart-casual with accessories',
    accessoryLevel: 2,
    styles: ['Casual', 'Streetwear', 'Minimal'],
  ),
  Occasion(
    id: 'party',
    name: 'Party / Night out',
    emoji: '🎉',
    minF: 2,
    maxF: 4,
    idealF: 3,
    blocked: {'Hoodie', 'Shorts', 'Joggers', 'Sandals / Slides', ..._sporty, ..._ethnic},
    blurb: 'Stand out without trying too hard',
    styles: ['Smart casual', 'Streetwear'],
  ),
  Occasion(
    id: 'date',
    name: 'Date night',
    emoji: '🍷',
    minF: 2,
    maxF: 4,
    idealF: 3,
    blocked: {'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', ..._sporty, ..._ethnic},
    blurb: 'Clean, confident and well fitted',
    styles: ['Smart casual', 'Classic', 'Minimal'],
  ),
  Occasion(
    id: 'festive',
    name: 'Festive / Ethnic',
    emoji: '🪔',
    minF: 2,
    maxF: 5,
    idealF: 4,
    onlyTops: {'Kurta'},
    onlyBottoms: {'Pyjama / Churidar', 'Veshti', 'Jeans', 'Chinos', 'Formal trousers', 'Casual trousers'},
    onlyShoes: {'Mojari / Kolhapuri', 'Loafers', 'Formal shoes', 'Sandals / Slides', 'Sneakers'},
    onlyLayers: {'Nehru jacket'},
    blurb: 'Kurta-based looks for functions and festivals',
    styles: ['Ethnic'],
    bracelet: true,
    hidden: true,
  ),
  Occasion(
    id: 'interview',
    name: 'Interview',
    emoji: '🤝',
    minF: 4,
    maxF: 5,
    idealF: 5,
    blocked: {'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Jacket', 'Denim jacket', 'Bomber jacket', ..._sporty, ..._ethnic},
    wantsLayer: true,
    blurb: 'Formal and polished',
    styles: ['Classic'],
  ),
  Occasion(
    id: 'travel',
    name: 'Travel',
    emoji: '✈️',
    minF: 1,
    maxF: 3,
    idealF: 2,
    blocked: {'Blazer', 'Formal shoes', 'Formal trousers', ..._ethnic},
    hidden: true,
    blurb: 'Comfort first, still put together',
    styles: ['Casual', 'Minimal', 'Streetwear'],
  ),
  Occasion(
    id: 'minimal',
    name: 'Minimal style',
    emoji: '⚪',
    minF: 1,
    maxF: 4,
    idealF: 3,
    blocked: {'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Oversized T-shirt', ..._sporty, ..._ethnic},
    neutralOnly: true,
    solidOnly: true,
    accessoryLevel: 0,
    blurb: 'Neutral colours, clean pieces, no clutter',
    styles: ['Minimal'],
  ),
  Occasion(
    id: 'ethnic',
    name: 'Ethnic wear',
    emoji: '🪔',
    minF: 1,
    maxF: 5,
    idealF: 3,
    onlyTops: {'Kurta', 'Shirt', 'Casual shirt', 'Formal shirt', 'Polo', 'T-shirt', 'Essential T-shirt', 'Full-sleeve T-shirt'},
    onlyBottoms: {'Veshti'},
    onlyShoes: {'Mojari / Kolhapuri', 'Sandals / Slides', 'Loafers', 'Formal shoes'},
    onlyLayers: {'Nehru jacket'},
    bracelet: true,
    accessoryLevel: 0,
    blurb: 'Veshti with shirts, tees or kurtas, plus a bracelet',
    styles: ['Ethnic'],
  ),
  Occasion(
    id: 'semi',
    name: 'Semi-casual',
    emoji: '🧑‍💼',
    minF: 2,
    maxF: 3,
    idealF: 3,
    blocked: {'Blazer', 'Hoodie', 'Shorts', 'Joggers', 'Sandals / Slides', 'Oversized T-shirt', 'Formal shoes', 'Formal trousers', ..._sporty, ..._ethnic},
    hidden: true,
    blurb: 'Neat and relaxed',
    styles: ['Smart casual', 'Casual'],
  ),
  Occasion(
    id: 'formal',
    name: 'Formal',
    emoji: '👔',
    minF: 4,
    maxF: 5,
    idealF: 4,
    blocked: {...tees, 'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Jacket', 'Denim jacket', 'Bomber jacket', ..._sporty, ..._ethnic},
    hidden: true,
    blurb: 'Formal shirt, trousers and shoes',
    styles: ['Classic'],
  ),
  Occasion(
    id: 'formal_loose',
    name: 'Formal (closest)',
    emoji: '👔',
    minF: 3,
    maxF: 5,
    idealF: 4,
    blocked: {...tees, 'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Jacket', 'Denim jacket', 'Bomber jacket', ..._sporty, ..._ethnic},
    hidden: true,
    blurb: 'Closest formal options you own',
    styles: ['Classic', 'Smart casual'],
  ),
  Occasion(
    id: 'special',
    name: 'Special',
    emoji: '✨',
    minF: 2,
    maxF: 4,
    idealF: 3,
    blocked: {'Hoodie', 'Shorts', 'Joggers', 'Cargo pants', 'Sandals / Slides', 'Oversized T-shirt', ..._sporty, ..._ethnic},
    hidden: true,
    accessoryLevel: 2,
    blurb: 'A step above everyday',
    styles: ['Smart casual', 'Streetwear'],
  ),
  Occasion(
    id: 'trip',
    name: 'Trip',
    emoji: '🧳',
    minF: 1,
    maxF: 3,
    idealF: 2,
    blocked: {'Blazer', 'Formal shoes', 'Formal trousers', 'Formal shirt', ..._ethnic},
    hidden: true,
    accessoryLevel: 1,
    blurb: 'Comfortable and easy to repack',
    styles: ['Casual', 'Minimal', 'Streetwear'],
  ),
  Occasion(
    id: 'gym',
    name: 'Gym / Sports',
    emoji: '🏋️',
    minF: 1,
    maxF: 5,
    idealF: 1,
    only: {'Sports tee', 'T-shirt', 'Shorts', 'Joggers', 'Sports shoes', 'Sneakers'},
    blurb: 'Move freely',
    styles: ['Sporty'],
  ),
];

/// Occasions that have their own category card in the Outfits hub.
const categoryOccasionIds = <String>{'college', 'office', 'casual', 'minimal', 'ethnic', 'travel'};

Occasion builtInById(String id) => builtInOccasions.firstWhere((o) => o.id == id, orElse: () => builtInOccasions.first);

Occasion customOccasionToOccasion(String id, String name, String emoji, int minF, int maxF, int idealF) => Occasion(
      id: id,
      name: name,
      emoji: emoji,
      minF: minF,
      maxF: maxF,
      idealF: idealF,
      blocked: {..._sporty, ..._ethnic},
      blurb: 'Your custom occasion',
      custom: true,
    );

// --------------------------------------------------------- capsule blueprint

/// One "essential" in a menswear capsule wardrobe.
class CapsuleSlot {
  const CapsuleSlot({
    required this.id,
    required this.label,
    required this.categories,
    this.colors = const <String>[],
    this.nonSolid = false,
    required this.priority,
    this.styles = const <String>[],
    required this.tip,
    required this.price,
  });

  final String id;
  final String label;
  final List<String> categories;

  /// Acceptable colours. Empty = any colour.
  final List<String> colors;
  final bool nonSolid;

  /// 1 = core essential, 2 = important, 3 = style extra
  final int priority;
  final List<String> styles;
  final String tip;

  /// Rough guide only.
  final String price;

  String get primaryCategory => categories.first;
  String get primaryColor => colors.isEmpty ? 'Navy' : colors.first;
}

const capsuleSlots = <CapsuleSlot>[
  // ---- Core essentials
  CapsuleSlot(
    id: 'white_tee',
    label: 'White T-shirt',
    categories: ['T-shirt', 'Essential T-shirt'],
    colors: ['White', 'Cream'],
    priority: 1,
    styles: ['Casual', 'Minimal', 'Streetwear'],
    tip: 'Plain, opaque cotton (180 GSM or more) in a regular fit. It works under every layer.',
    price: '₹400 – 1,200',
  ),
  CapsuleSlot(
    id: 'dark_tee',
    label: 'Black / navy / grey T-shirt',
    categories: ['T-shirt', 'Essential T-shirt'],
    colors: ['Black', 'Navy', 'Charcoal', 'Grey'],
    priority: 1,
    styles: ['Casual', 'Minimal', 'Streetwear'],
    tip: 'A dark solid tee pairs with jeans, chinos and cargos. Buy two in different shades.',
    price: '₹400 – 1,200',
  ),
  CapsuleSlot(
    id: 'white_shirt',
    label: 'White formal shirt',
    categories: ['Formal shirt'],
    colors: ['White', 'Cream'],
    priority: 1,
    styles: ['Classic', 'Smart casual'],
    tip: 'Slim or regular fit with a proper collar. The base of office and interview looks.',
    price: '₹800 – 2,500',
  ),
  CapsuleSlot(
    id: 'blue_shirt',
    label: 'Light blue formal shirt',
    categories: ['Formal shirt'],
    colors: ['Light blue', 'Blue'],
    priority: 1,
    styles: ['Classic', 'Smart casual'],
    tip: 'Works with grey, navy and beige trousers, and is easier to keep clean than white.',
    price: '₹800 – 2,500',
  ),
  CapsuleSlot(
    id: 'casual_shirt',
    label: 'Neutral casual shirt',
    categories: ['Casual shirt', 'Shirt'],
    colors: ['Navy', 'Olive', 'Beige', 'Light blue', 'Khaki', 'Green', 'Grey', 'White', 'Cream', 'Black'],
    priority: 1,
    styles: ['Casual', 'Smart casual'],
    tip: 'Linen or cotton in a muted colour. Wear it tucked for smart casual, open over a tee for casual.',
    price: '₹700 – 2,000',
  ),
  CapsuleSlot(
    id: 'dark_jeans',
    label: 'Dark blue jeans',
    categories: ['Jeans'],
    colors: ['Navy', 'Denim', 'Blue'],
    priority: 1,
    styles: ['Casual', 'Smart casual', 'Streetwear'],
    tip: 'Straight or slim-tapered with no heavy fading or rips. The most versatile bottom.',
    price: '₹1,000 – 3,000',
  ),
  CapsuleSlot(
    id: 'black_jeans',
    label: 'Black / charcoal jeans',
    categories: ['Jeans'],
    colors: ['Black', 'Charcoal', 'Grey'],
    priority: 2,
    styles: ['Casual', 'Streetwear', 'Smart casual'],
    tip: 'Great for evenings and for matching with colourful tops.',
    price: '₹1,000 – 3,000',
  ),
  CapsuleSlot(
    id: 'beige_chinos',
    label: 'Beige / khaki chinos',
    categories: ['Chinos'],
    colors: ['Beige', 'Khaki', 'Tan', 'Cream'],
    priority: 1,
    styles: ['Smart casual', 'Classic', 'Casual', 'Minimal'],
    tip: 'Slim-tapered with a bit of stretch. The bridge between casual and office.',
    price: '₹900 – 2,500',
  ),
  CapsuleSlot(
    id: 'grey_trousers',
    label: 'Grey / charcoal formal trousers',
    categories: ['Formal trousers'],
    colors: ['Grey', 'Charcoal', 'Navy', 'Black'],
    priority: 1,
    styles: ['Classic', 'Smart casual'],
    tip: 'Flat-front with a clean break at the ankle. Get them hemmed to fit.',
    price: '₹1,000 – 3,000',
  ),
  CapsuleSlot(
    id: 'white_sneakers',
    label: 'White sneakers',
    categories: ['Sneakers'],
    colors: ['White', 'Cream'],
    priority: 1,
    styles: ['Casual', 'Minimal', 'Streetwear', 'Smart casual'],
    tip: 'Clean leather or leather-look low-tops go with almost everything.',
    price: '₹1,500 – 5,000',
  ),
  CapsuleSlot(
    id: 'black_formal',
    label: 'Black formal shoes',
    categories: ['Formal shoes'],
    colors: ['Black'],
    priority: 1,
    styles: ['Classic'],
    tip: 'Derby or Oxford in plain leather. Needed for interviews and formal events.',
    price: '₹1,500 – 5,000',
  ),
  CapsuleSlot(
    id: 'brown_loafers',
    label: 'Brown loafers',
    categories: ['Loafers'],
    colors: ['Brown', 'Tan'],
    priority: 1,
    styles: ['Smart casual', 'Classic', 'Minimal'],
    tip: 'Suede or leather loafers lift chinos and jeans and work in business-casual offices.',
    price: '₹1,500 – 4,500',
  ),
  // ---- Important
  CapsuleSlot(
    id: 'navy_blazer',
    label: 'Navy / grey blazer',
    categories: ['Blazer'],
    colors: ['Navy', 'Charcoal', 'Grey', 'Black'],
    priority: 2,
    styles: ['Classic', 'Smart casual'],
    tip: 'Unstructured and half-lined looks good with jeans and with trousers.',
    price: '₹2,500 – 8,000',
  ),
  CapsuleSlot(
    id: 'polo',
    label: 'Polo T-shirt',
    categories: ['Polo'],
    colors: ['Navy', 'Black', 'White', 'Olive', 'Grey', 'Maroon', 'Cream', 'Charcoal'],
    priority: 2,
    styles: ['Casual', 'Smart casual', 'Classic', 'Minimal'],
    tip: 'Piqué cotton with a structured collar. Smart enough for casual Fridays.',
    price: '₹600 – 2,000',
  ),
  CapsuleSlot(
    id: 'sweater',
    label: 'Neutral sweater / pullover',
    categories: ['Sweater'],
    colors: ['Grey', 'Navy', 'Charcoal', 'Beige', 'Black', 'Maroon', 'Olive', 'Cream'],
    priority: 2,
    styles: ['Classic', 'Smart casual', 'Minimal', 'Casual'],
    tip: 'Crew or half-zip in merino or cotton blend. Layers over a shirt or a tee.',
    price: '₹1,000 – 3,000',
  ),
  CapsuleSlot(
    id: 'light_jacket',
    label: 'Light jacket (denim / bomber / overshirt)',
    categories: ['Denim jacket', 'Bomber jacket', 'Overshirt', 'Jacket'],
    priority: 2,
    styles: ['Casual', 'Streetwear', 'Smart casual'],
    tip: 'Pick a neutral colour (navy, olive, black or washed denim) so it goes with everything.',
    price: '₹1,500 – 4,500',
  ),
  CapsuleSlot(
    id: 'dark_chinos',
    label: 'Navy / black / olive chinos',
    categories: ['Chinos'],
    colors: ['Navy', 'Black', 'Olive', 'Grey', 'Charcoal'],
    priority: 2,
    styles: ['Smart casual', 'Classic', 'Minimal'],
    tip: 'A darker second pair gives you evening and office options.',
    price: '₹900 – 2,500',
  ),
  CapsuleSlot(
    id: 'kurta',
    label: 'Solid kurta (white / pastel / dark)',
    categories: ['Kurta'],
    colors: ['White', 'Cream', 'Beige', 'Light blue', 'Navy', 'Black', 'Maroon', 'Olive', 'Grey', 'Pink'],
    priority: 2,
    styles: ['Ethnic'],
    tip: 'Cotton or linen blend in a solid colour is the most reusable ethnic piece.',
    price: '₹800 – 3,000',
  ),
  CapsuleSlot(
    id: 'ethnic_bottom',
    label: 'White / cream pyjama or churidar',
    categories: ['Pyjama / Churidar'],
    colors: ['White', 'Cream', 'Beige', 'Black'],
    priority: 2,
    styles: ['Ethnic'],
    tip: 'Pairs with every kurta you own. Cream is easier to mix than pure white.',
    price: '₹500 – 1,500',
  ),
  CapsuleSlot(
    id: 'black_belt',
    label: 'Black leather belt',
    categories: ['Belt'],
    colors: ['Black'],
    priority: 2,
    styles: ['Classic', 'Smart casual'],
    tip: 'Match it to black formal shoes.',
    price: '₹400 – 1,500',
  ),
  CapsuleSlot(
    id: 'brown_belt',
    label: 'Brown leather belt',
    categories: ['Belt'],
    colors: ['Brown', 'Tan'],
    priority: 2,
    styles: ['Classic', 'Smart casual', 'Casual'],
    tip: 'Match it to brown loafers and boots.',
    price: '₹400 – 1,500',
  ),
  CapsuleSlot(
    id: 'watch',
    label: 'Everyday watch',
    categories: ['Watch'],
    priority: 2,
    styles: ['Classic', 'Smart casual', 'Minimal'],
    tip: 'A simple dial on a leather or steel strap goes from classroom to boardroom.',
    price: '₹1,500 – 8,000',
  ),
  // ---- Style extras
  CapsuleSlot(
    id: 'shorts',
    label: 'Neutral shorts',
    categories: ['Shorts'],
    colors: ['Khaki', 'Navy', 'Beige', 'Black', 'Olive', 'Grey', 'Denim', 'Cream'],
    priority: 3,
    styles: ['Casual', 'Sporty'],
    tip: 'Knee-length cotton chino shorts are the hot-weather staple.',
    price: '₹600 – 1,800',
  ),
  CapsuleSlot(
    id: 'hoodie',
    label: 'Hoodie / sweatshirt',
    categories: ['Hoodie', 'Sweatshirt'],
    colors: ['Black', 'Grey', 'Navy', 'Olive', 'Charcoal', 'Beige', 'Cream'],
    priority: 3,
    styles: ['Streetwear', 'Casual', 'Sporty'],
    tip: 'Heavy fleece in a solid colour, boxy fit, no loud logos.',
    price: '₹800 – 2,500',
  ),
  CapsuleSlot(
    id: 'cargo',
    label: 'Cargo pants',
    categories: ['Cargo pants'],
    colors: ['Olive', 'Black', 'Khaki', 'Beige', 'Charcoal', 'Grey'],
    priority: 3,
    styles: ['Streetwear', 'Casual'],
    tip: 'Tapered with moderate pockets. Pairs with a plain tee and chunky sneakers.',
    price: '₹1,000 – 2,800',
  ),
  CapsuleSlot(
    id: 'joggers',
    label: 'Joggers / track pants',
    categories: ['Joggers'],
    colors: ['Black', 'Grey', 'Charcoal', 'Navy'],
    priority: 3,
    styles: ['Sporty', 'Streetwear', 'Casual'],
    tip: 'Tapered with a stretchy fabric. Works for travel and for the gym.',
    price: '₹600 – 2,000',
  ),
  CapsuleSlot(
    id: 'sports_tee',
    label: 'Sports / dry-fit tee',
    categories: ['Sports tee'],
    priority: 3,
    styles: ['Sporty'],
    tip: 'Moisture-wicking polyester in a dark colour.',
    price: '₹400 – 1,500',
  ),
  CapsuleSlot(
    id: 'sports_shoes',
    label: 'Sports / running shoes',
    categories: ['Sports shoes'],
    priority: 3,
    styles: ['Sporty'],
    tip: 'Pick a pair with proper cushioning for your activity.',
    price: '₹1,500 – 5,000',
  ),
  CapsuleSlot(
    id: 'nehru',
    label: 'Nehru jacket',
    categories: ['Nehru jacket'],
    colors: ['Navy', 'Black', 'Maroon', 'Beige', 'Cream', 'Grey', 'Olive'],
    priority: 3,
    styles: ['Ethnic'],
    tip: 'Instantly upgrades a plain kurta for weddings and festivals.',
    price: '₹1,500 – 5,000',
  ),
  CapsuleSlot(
    id: 'mojari',
    label: 'Mojari / Kolhapuri',
    categories: ['Mojari / Kolhapuri'],
    colors: ['Brown', 'Tan', 'Black', 'Beige'],
    priority: 3,
    styles: ['Ethnic'],
    tip: 'The right footwear for kurta looks. Brown and tan are the most flexible.',
    price: '₹600 – 2,500',
  ),
  CapsuleSlot(
    id: 'sandals',
    label: 'Sandals / slides',
    categories: ['Sandals / Slides'],
    colors: ['Black', 'Brown', 'Tan', 'Navy'],
    priority: 3,
    styles: ['Casual'],
    tip: 'Leather or EVA slides for hot days and short outings.',
    price: '₹400 – 2,000',
  ),
  CapsuleSlot(
    id: 'pattern_shirt',
    label: 'Striped / checked casual shirt',
    categories: ['Casual shirt', 'Shirt'],
    nonSolid: true,
    priority: 3,
    styles: ['Casual', 'Smart casual'],
    tip: 'One patterned shirt adds variety. Pair it with solid bottoms.',
    price: '₹700 – 2,000',
  ),
  CapsuleSlot(
    id: 'accent_tee',
    label: 'Accent-colour T-shirt',
    categories: ['T-shirt', 'Essential T-shirt', 'Full-sleeve T-shirt'],
    colors: ['Maroon', 'Olive', 'Mustard', 'Teal', 'Blue', 'Green', 'Red', 'Orange', 'Pink', 'Purple', 'Light blue'],
    priority: 3,
    styles: ['Casual', 'Streetwear', 'Smart casual'],
    tip: 'A muted accent colour, such as olive, maroon or teal, breaks up all-neutral outfits.',
    price: '₹400 – 1,200',
  ),
  CapsuleSlot(
    id: 'casual_trousers',
    label: 'Neutral casual trousers',
    categories: ['Casual trousers', 'Chinos'],
    colors: ['Beige', 'Khaki', 'Grey', 'Charcoal', 'Navy', 'Black', 'Olive', 'Cream'],
    priority: 3,
    styles: ['Minimal', 'Smart casual', 'Casual'],
    tip: 'Relaxed, plain trousers in a neutral colour. They stand in for jeans on warm or college days.',
    price: '₹900 – 2,500',
  ),
  CapsuleSlot(
    id: 'linen_pants',
    label: 'Linen pants',
    categories: ['Linen pants'],
    colors: ['Beige', 'Cream', 'White', 'Khaki', 'Grey', 'Olive', 'Navy'],
    priority: 3,
    styles: ['Minimal', 'Casual', 'Smart casual'],
    tip: 'Breathable and clean for hot weather, trips and minimal looks.',
    price: '₹900 – 2,800',
  ),
  CapsuleSlot(
    id: 'oversized_tee',
    label: 'Oversized T-shirt',
    categories: ['Oversized T-shirt'],
    colors: ['Black', 'White', 'Grey', 'Charcoal', 'Cream', 'Navy', 'Olive'],
    priority: 3,
    styles: ['Streetwear', 'Casual'],
    tip: 'Heavy cotton in a solid colour with a dropped shoulder. Pairs with cargos, jeans and sneakers.',
    price: '₹500 – 1,500',
  ),
  CapsuleSlot(
    id: 'full_sleeve_tee',
    label: 'Full-sleeve T-shirt',
    categories: ['Full-sleeve T-shirt'],
    colors: ['Black', 'White', 'Grey', 'Navy', 'Charcoal', 'Cream', 'Olive'],
    priority: 3,
    styles: ['Minimal', 'Casual', 'Streetwear'],
    tip: 'A solid full-sleeve tee covers cooler days and layers neatly under a jacket.',
    price: '₹500 – 1,500',
  ),
  CapsuleSlot(
    id: 'veshti',
    label: 'White / cream Veshti',
    categories: ['Veshti'],
    colors: ['White', 'Cream', 'Beige'],
    priority: 3,
    styles: ['Ethnic'],
    tip: 'A plain cotton Veshti with a thin border pairs with white shirts, kurtas and solid tees.',
    price: '₹400 – 2,000',
  ),
  CapsuleSlot(
    id: 'bracelet',
    label: 'Simple bracelet',
    categories: ['Bracelet'],
    priority: 3,
    styles: ['Ethnic', 'Casual', 'Streetwear'],
    tip: 'A thin leather, beaded or metal bracelet finishes casual and traditional looks.',
    price: '₹200 – 1,500',
  ),
];
