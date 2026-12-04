import 'package:flutter_test/flutter_test.dart';
import 'package:wardrobe/data/catalog.dart';

void main() {
  test('catalog has categories', () {
    expect(catalogCats.isNotEmpty, true);
  });
}
