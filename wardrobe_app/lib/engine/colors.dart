import 'dart:io';
import 'dart:ui' as ui;

import '../data/catalog.dart';

/// Pairs that need a hand-written score (key = names sorted, joined by '|').
const Map<String, double> _special = {
  'Black|Brown': 0.40,
  'Black|Tan': 0.45,
  'Black|Navy': 0.55,
  'Black|Khaki': 0.70,
  'Black|Olive': 0.80,
  'Black|Beige': 0.85,
  'Black|Grey': 0.90,
  'Black|Charcoal': 0.80,
  'Brown|Navy': 0.82,
  'Brown|Tan': 0.65,
  'Brown|Khaki': 0.70,
  'Brown|Charcoal': 0.70,
  'Brown|Grey': 0.82,
  'Denim|Navy': 0.55,
  'Blue|Denim': 0.60,
  'Denim|Light blue': 0.72,
  'Black|Denim': 0.82,
  'Charcoal|Grey': 0.80,
  'Grey|Navy': 0.92,
  'Charcoal|Navy': 0.80,
  'Navy|Olive': 0.70,
  'Beige|Olive': 0.95,
  'Khaki|Olive': 0.70,
  'Khaki|Navy': 0.95,
  'Beige|Navy': 0.95,
  'Cream|Navy': 0.95,
  'Maroon|Navy': 0.80,
  'Black|Maroon': 0.88,
  'Maroon|Olive': 0.55,
  'Beige|Khaki': 0.60,
  'Beige|Tan': 0.60,
};

String _pairKey(String a, String b) => a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

/// How well two colours look together, 0 (clash) … 1 (classic).
double colorPair(String a, String b) {
  if (a == b) return colorByName(a).neutral ? 0.78 : 0.70;
  final special = _special[_pairKey(a, b)];
  if (special != null) return special;
  if (a == 'White' || a == 'Cream' || b == 'White' || b == 'Cream') return 0.95;
  final x = colorByName(a);
  final y = colorByName(b);
  if (x.neutral && y.neutral) return 0.85;
  if (x.neutral || y.neutral) return 0.84;
  var d = (x.hue - y.hue).abs();
  if (d > 180) d = 360 - d;
  if (d <= 30) return 0.78;
  if (d >= 150) return 0.72;
  if (d <= 60) return 0.55;
  if (d <= 100) return 0.45;
  return 0.50;
}

/// One-line explanation for the pairing, shown in the outfit card.
String colorNote(String a, String b) {
  final s = colorPair(a, b);
  final x = colorByName(a);
  final y = colorByName(b);
  if (a == b) return 'Matching ${a.toLowerCase()} tones give a tonal look';
  if (s >= 0.9) return '$a with $b is a classic pairing';
  if (x.neutral && y.neutral) return '$a and $b are both neutrals, so they pair easily';
  if (x.neutral || y.neutral) {
    final accent = x.neutral ? b : a;
    final base = x.neutral ? a : b;
    return '$accent pops against neutral $base';
  }
  if (s >= 0.7) return '$a and $b sit close together on the colour wheel';
  return '$a with $b is a bold colour combination';
}

double _dist(int r1, int g1, int b1, int r2, int g2, int b2) {
  final rm = (r1 + r2) / 2;
  final dr = (r1 - r2).toDouble();
  final dg = (g1 - g2).toDouble();
  final dbl = (b1 - b2).toDouble();
  return (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * dbl * dbl;
}

/// Closest named colour to an RGB value.
String nearestColorName(int r, int g, int b) {
  var best = colorDefs.first;
  var bestD = double.infinity;
  for (final c in colorDefs) {
    final cr = (c.value >> 16) & 0xFF;
    final cg = (c.value >> 8) & 0xFF;
    final cb = c.value & 0xFF;
    final d = _dist(r, g, b, cr, cg, cb);
    if (d < bestD) {
      bestD = d;
      best = c;
    }
  }
  return best.name;
}

class _Bucket {
  int count = 0;
  int r = 0;
  int g = 0;
  int b = 0;
}

bool _nearWhite(_Bucket k) {
  if (k.count == 0) return false;
  return k.r ~/ k.count > 225 && k.g ~/ k.count > 225 && k.b ~/ k.count > 225;
}

/// Looks at the centre of the photo and returns the dominant named colour.
/// Returns null if the image cannot be read.
Future<String?> detectColorName(String path) async {
  try {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final w = img.width;
    final h = img.height;
    final buckets = <int, _Bucket>{};
    for (var y = (h * 0.25).floor(); y < (h * 0.75).ceil(); y++) {
      for (var x = (w * 0.25).floor(); x < (w * 0.75).ceil(); x++) {
        final o = (y * w + x) * 4;
        final a = data.getUint8(o + 3);
        if (a < 200) continue;
        final r = data.getUint8(o);
        final g = data.getUint8(o + 1);
        final b = data.getUint8(o + 2);
        final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
        final k = buckets.putIfAbsent(key, () => _Bucket());
        k.count++;
        k.r += r;
        k.g += g;
        k.b += b;
      }
    }
    if (buckets.isEmpty) return null;
    final list = buckets.values.toList()..sort((p, q) => q.count.compareTo(p.count));
    var pick = list.first;
    // Plain white backgrounds often dominate; prefer the next colour if it is substantial.
    if (_nearWhite(pick) && list.length > 1 && list[1].count >= pick.count * 0.35) {
      pick = list[1];
    }
    return nearestColorName(pick.r ~/ pick.count, pick.g ~/ pick.count, pick.b ~/ pick.count);
  } catch (_) {
    return null;
  }
}
