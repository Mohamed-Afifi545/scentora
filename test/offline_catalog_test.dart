import 'package:flutter_test/flutter_test.dart';
import 'package:sillage_wardrobe/services/offline_catalog_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('OfflineCatalogService loads 23,800+ perfumes and searches accurately with diacritics & full-catalog ranking', () async {
    await OfflineCatalogService.ensureLoaded();
    expect(OfflineCatalogService.count, greaterThan(23000));

    // Exact match ranking (should NOT be truncated by early break!)
    final vanilla28 = await OfflineCatalogService.search('vanilla 28');
    expect(vanilla28, isNotEmpty);
    expect(vanilla28.first.name.toLowerCase(), contains('vanilla 28'));

    // Diacritic-insensitive search: "lancome" finds "Lancôme"
    final lancomeVanille = await OfflineCatalogService.search('lancome vanille nude');
    expect(lancomeVanille, isNotEmpty);
    expect(lancomeVanille.first.name, 'La Vie Est Belle Vanille Nude');

    // Cross-brand search
    final libre = await OfflineCatalogService.search('libre');
    expect(libre, isNotEmpty);
    expect(libre.any((e) => e.brand.toLowerCase().contains('saint laurent')), isTrue);
  });
}
