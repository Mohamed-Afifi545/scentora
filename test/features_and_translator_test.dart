import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sillage_wardrobe/l10n/note_guide_data.dart';
import 'package:sillage_wardrobe/l10n/scent_translator.dart';
import 'package:sillage_wardrobe/models/perfume.dart';
import 'package:sillage_wardrobe/services/google_drive_sync_service.dart';
import 'package:sillage_wardrobe/services/layering_engine.dart';
import 'package:sillage_wardrobe/services/offline_catalog_service.dart';
import 'package:sillage_wardrobe/services/personality_engine.dart';
import 'package:sillage_wardrobe/services/photo_auto_restorer.dart';
import 'package:sillage_wardrobe/services/reminder_service.dart';
import 'package:sillage_wardrobe/services/update_service.dart';
import 'package:sillage_wardrobe/services/weather_service.dart';
import 'package:sillage_wardrobe/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ScentTranslator translates notes, compounds, accords, and concentrations to Arabic', () {
    expect(ScentTranslator.note('Vanilla', true), 'فانيليا');
    expect(ScentTranslator.note('Saffron', true), 'زعفران');
    expect(ScentTranslator.note('Raspberry', true), 'توت العليق (رازبيري)');
    expect(ScentTranslator.note('Water Notes', true), 'نوتات مائية');
    expect(ScentTranslator.note('Madagascar Vanilla', true), 'فانيليا مدغشقر');
    expect(ScentTranslator.note('Candied Pear', true), 'كمثرى مسكّر');
    expect(ScentTranslator.note('Cinnamon Bark', true), 'لحاء قرفة');
    expect(ScentTranslator.note('Vanilla', false), 'Vanilla');

    expect(ScentTranslator.accord('Warm Spicy', true), 'توابل دافية');
    expect(ScentTranslator.accord('White Floral', true), 'زهور بيضاء');
    expect(ScentTranslator.concentration('EDP', true), 'أو دو بارفان');
    expect(ScentTranslator.productType('Body Mist', true), 'بادي ميست');

    // Arabic search matches English stored notes
    expect(ScentTranslator.matchesNoteOrAccord('Saffron', 'زعفران'), isTrue);
    expect(ScentTranslator.matchesNoteOrAccord('Vanilla', 'فانيليا'), isTrue);
  });

  test('AppState supports Tray, Compliments, Maceration, Travel Capsule, Notes, Gaps & Top Combos', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.init();

    final p1 = await state.addPerfume(Perfume(
      id: '',
      name: 'Balas Rose',
      brand: 'Ibraheem AlQurashi',
      topNotes: const ['Saffron', 'Rose', 'Raspberry'],
      heartNotes: const ['Jasmine', 'Vanilla', 'Suede'],
      baseNotes: const ['Cedarwood', 'Musk', 'Birch'],
      accords: const [
        AccordItem(name: 'Warm Spicy', intensity: 1.0),
        AccordItem(name: 'Leather', intensity: 0.91),
        AccordItem(name: 'Rose', intensity: 0.86),
      ],
      seasons: const SeasonSuitability(winter: 1.0, fall: 0.71, spring: 0.51, summer: 0.22),
      dayScore: 0.53,
      nightScore: 0.91,
      longevity: 4.5,
      sillage: 4.3,
      price: 2400,
      currency: 'EGP',
      bottleSizeMl: 100,
      categoryIds: const ['cat_evening', 'cat_winter'],
      createdAt: DateTime.now(),
    ));

    final p2 = await state.addPerfume(Perfume(
      id: '',
      name: 'Bright Crystal Absolu',
      brand: 'Versace',
      topNotes: const ['Pomegranate', 'Yuzu', 'Water Notes'],
      heartNotes: const ['Peony', 'Raspberry', 'Lotus', 'Magnolia'],
      baseNotes: const ['Musk', 'Mahogany', 'Amber'],
      accords: const [
        AccordItem(name: 'Floral', intensity: 1.0),
        AccordItem(name: 'Fruity', intensity: 0.71),
        AccordItem(name: 'Fresh', intensity: 0.65),
      ],
      seasons: const SeasonSuitability(spring: 0.95, summer: 0.90, fall: 0.24, winter: 0.17),
      dayScore: 1.0,
      nightScore: 0.24,
      longevity: 3.4,
      sillage: 3.2,
      price: 3800,
      currency: 'EGP',
      bottleSizeMl: 90,
      categoryIds: const ['cat_summer', 'cat_daily', 'cat_work'],
      createdAt: DateTime.now(),
    ));

    // Tray
    await state.toggleMonthlyTray(p1.id);
    expect(state.trayPerfumes.length, 1);

    // Compliments + SOTD Calendar
    await state.incrementCompliment(p1.id);
    await state.logScentOfTheDay(
      perfumeIds: [p1.id, p2.id],
      note: 'Wedding night!',
      compliments: 2,
    );
    expect(state.complimentMagnet?.id, p1.id);
    expect(state.getPerfumeById(p1.id)!.complimentsCount, 3);
    expect(state.sotdLogsForDay(DateTime.now()).length, 1);

    // Maceration Timer
    await state.startMaceration(
      p1.id,
      startDate: DateTime.now().subtract(const Duration(days: 21)),
    );
    expect(state.getPerfumeById(p1.id)!.macerationWeeks, 3);

    // Collection Value & Volume
    expect(state.collectionValueByCurrency['EGP'], 6200);
    expect(state.totalBottleMl, 190);

    // Arabic search finds English note "Saffron" via "زعفران"
    state.setSearchQuery('زعفران');
    expect(state.filteredPerfumes.length, 1);
    expect(state.filteredPerfumes.first.name, 'Balas Rose');
    state.clearFilters();

    // Browse by Note
    final byNote = state.perfumesByNote;
    expect(byNote['Raspberry']?.length, 2);

    // Wardrobe Gaps
    final gaps = state.analyzeWardrobeGaps();
    expect(gaps.isNotEmpty, isTrue);

    // Travel Capsule
    final capsule = state.buildTravelCapsule(
      days: 5,
      weather: 'mild',
      categoryIds: const ['cat_daily', 'cat_evening'],
      maxBottles: 2,
    );
    expect(capsule.length, 2);

    // Top Combos by Occasion + Arabic Layering Explanation
    final topEvening = state.discoverTopCombosForCategory('cat_evening');
    expect(topEvening.length, 1);
    final rec = LayeringEngine.evaluatePair(p1, p2);
    expect(rec.reason(true).contains('توت العليق'), isTrue);

    // Smart Sort + Shelf View + Hide Prices + Archive & Restore
    state.setSortBy('price_high');
    expect(state.filteredPerfumes.first.name, 'Bright Crystal Absolu');
    await state.toggleShelfView();
    expect(state.isShelfView, isTrue);
    await state.toggleHidePrices();
    expect(state.hidePrices, isTrue);

    await state.archivePerfume(p2.id, status: 'finished', wouldRepurchase: true);
    expect(state.ownedPerfumes.length, 1);
    expect(state.archivedPerfumes.length, 1);
    expect(state.archivedPerfumes.first.wouldRepurchase, isTrue);
    await state.restoreFromArchive(p2.id);
    expect(state.ownedPerfumes.length, 2);

    // Scent Personality Archetype
    final persona = PersonalityEngine.analyze(state.ownedPerfumes);
    expect(persona, isNotNull);
    expect(persona!.title(true).isNotEmpty, isTrue);

    // Note Guide Dictionary
    final ambGuide = NoteGuideData.lookup('Ambroxan');
    expect(ambGuide.smell(true).contains('عنبر'), isTrue);
    final cedarGuide = NoteGuideData.lookup('Mystic Cedarwood');
    expect(cedarGuide.family(true), 'أخشاب جافة راقية');
    final fallbackGuide = NoteGuideData.lookup('Mystic Teakwood');
    expect(fallbackGuide.family(true), 'عائلة الأخشاب');

    // Reminder Suggested Hours
    expect(ReminderService.suggestedReapplyHours(4.6), 8);
    expect(ReminderService.suggestedReapplyHours(3.2), 4);
  });

  test('OfflineCatalogService.findSimilarInCatalog finds real dupes from 23,800+ catalog', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final target = Perfume(
      id: 'test_br',
      name: 'Baccarat Rouge 540',
      brand: 'Maison Francis Kurkdjian',
      topNotes: const ['Saffron', 'Jasmine'],
      heartNotes: const ['Amberwood', 'Ambergris'],
      baseNotes: const ['Fir Resin', 'Cedar'],
      accords: const [
        AccordItem(name: 'Woody', intensity: 1.0),
        AccordItem(name: 'Amber', intensity: 0.92),
        AccordItem(name: 'Warm Spicy', intensity: 0.72),
      ],
      createdAt: DateTime.now(),
    );
    final dupes = await OfflineCatalogService.findSimilarInCatalog(target, limit: 8);
    expect(dupes.isNotEmpty, isTrue);
    expect(dupes.first.similarityPercent, greaterThanOrEqualTo(40));
  });

  test('UpdateService version comparison and GitHub repo normalization work accurately', () {
    expect(UpdateService.normalizeVersion('v1.2.3+5'), '1.2.3');
    expect(UpdateService.normalizeVersion('V2.0.0-beta'), '2.0.0');
    expect(UpdateService.isNewerVersion('v1.1.0', '1.0.0'), isTrue);
    expect(UpdateService.isNewerVersion('1.0.10', '1.0.2'), isTrue);
    expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
    expect(UpdateService.isNewerVersion('0.9.9', '1.0.0'), isFalse);
    expect(UpdateService.compareVersions('2.0', '1.9.9'), greaterThan(0));

    expect(
      UpdateService.sanitizeRepo('https://github.com/Mohamed-Afifi545/scentora.git'),
      'Mohamed-Afifi545/scentora',
    );
    expect(
      UpdateService.sanitizeRepo('Mohamed-Afifi545/scentora'),
      'Mohamed-Afifi545/scentora',
    );
    expect(UpdateService.sanitizeRepo(''), UpdateService.defaultRepo);
  });

  test('Freeform ClosetShelf supports drag placement, multi-shelf moves, and 2D Neighbor GPS', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.init();

    final pLeft = await state.addPerfume(Perfume(
      id: '',
      name: 'Libre Intense',
      brand: 'YSL',
      createdAt: DateTime.now(),
    ));
    final pCenter = await state.addPerfume(Perfume(
      id: '',
      name: 'Delina',
      brand: 'PDM',
      createdAt: DateTime.now(),
    ));
    final pRight = await state.addPerfume(Perfume(
      id: '',
      name: 'Khamrah',
      brand: 'Lattafa',
      createdAt: DateTime.now(),
    ));
    final pFront = await state.addPerfume(Perfume(
      id: '',
      name: 'Vanilla 28',
      brand: 'Kayali',
      createdAt: DateTime.now(),
    ));

    final shelfId = state.closetShelves.first.id;
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: pLeft.id, x: 0.30, y: 0.30);
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: pCenter.id, x: 0.50, y: 0.30);
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: pRight.id, x: 0.72, y: 0.32);
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: pFront.id, x: 0.52, y: 0.60);

    final loc = state.locatePerfumeInCloset(pCenter.id);
    expect(loc, isNotNull);
    expect(loc!.leftNeighbor?.id, pLeft.id);
    expect(loc.rightNeighbor?.id, pRight.id);
    expect(loc.frontNeighbor?.id, pFront.id);
    expect(loc.depthZone(true), 'في عمق الرف (ورا)');
    expect(loc.horizZone(true), 'في الوسط');

    // Moving to a second shelf removes from first shelf cleanly
    final sh2 = await state.addClosetShelf('Vanity Tray');
    await state.placeOrMovePerfumeOnShelf(shelfId: sh2.id, perfumeId: pCenter.id, x: 0.80, y: 0.80);
    final movedLoc = state.locatePerfumeInCloset(pCenter.id);
    expect(movedLoc?.shelf.id, sh2.id);
    expect(state.closetShelves.first.placements.any((pl) => pl.perfumeId == pCenter.id), isFalse);
    expect(movedLoc!.depthZone(true), 'قدام إيدك (الأمام)');
    expect(movedLoc.horizZone(true), 'ناحية اليمين');
  });

  test('Seasonal Closet Swap, Weather-Smart Pick, and Anti-Redundancy + Budget Guard work accurately', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.init();

    final winterStar = await state.addPerfume(Perfume(
      id: '',
      name: 'Oud Satin Mood',
      brand: 'MFK',
      topNotes: const ['Bulgarian Rose', 'Violet'],
      heartNotes: const ['Turkish Rose', 'Laotian Oud'],
      baseNotes: const ['Vanilla', 'Benzoin', 'Amber'],
      accords: const [
        AccordItem(name: 'Rose', intensity: 1.0),
        AccordItem(name: 'Vanilla', intensity: 0.94),
        AccordItem(name: 'Oud', intensity: 0.86),
      ],
      seasons: const SeasonSuitability(spring: 0.3, summer: 0.1, fall: 0.95, winter: 1.0),
      dayScore: 0.2,
      nightScore: 1.0,
      price: 15000,
      currency: 'EGP',
      createdAt: DateTime.now(),
    ));

    final summerFresh = await state.addPerfume(Perfume(
      id: '',
      name: 'Wood Sage & Sea Salt',
      brand: 'Jo Malone',
      topNotes: const ['Ambrette Seeds', 'Sea Salt'],
      heartNotes: const ['Sage'],
      baseNotes: const ['Driftwood', 'Grapefruit'],
      accords: const [
        AccordItem(name: 'Aromatic', intensity: 1.0),
        AccordItem(name: 'Aquatic', intensity: 0.90),
        AccordItem(name: 'Citrus', intensity: 0.80),
      ],
      seasons: const SeasonSuitability(spring: 0.9, summer: 1.0, fall: 0.4, winter: 0.2),
      dayScore: 1.0,
      nightScore: 0.25,
      price: 6000,
      currency: 'EGP',
      createdAt: DateTime.now(),
    ));

    // #2 Seasonal Closet Swap: winterStar buried in back, summerFresh hogging front
    final shelfId = state.closetShelves.first.id;
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: winterStar.id, x: 0.3, y: 0.20);
    await state.placeOrMovePerfumeOnShelf(shelfId: shelfId, perfumeId: summerFresh.id, x: 0.6, y: 0.78);

    final plan = state.analyzeSeasonalSwap('winter');
    expect(plan.bringToFront.map((e) => e.perfume.id), contains(winterStar.id));
    expect(plan.moveToBack.map((e) => e.perfume.id), contains(summerFresh.id));

    final moved = await state.applyAllSeasonalSwaps('winter');
    expect(moved, 2);
    final afterPlan = state.analyzeSeasonalSwap('winter');
    expect(afterPlan.totalActions, 0);

    // #3 Weather-Smart Pick: hot + humid daytime favors fresh aquatic over heavy oud
    const hotHumid = LiveWeatherInfo(
      city: 'Cairo',
      temperatureC: 33.0,
      feelsLikeC: 36.0,
      humidity: 76,
      weatherCode: 0,
      isDay: true,
      weatherBucket: 'warm',
    );
    final hotPicks = state.pickWeatherSmartSingles(hotHumid);
    expect(hotPicks.first.id, summerFresh.id);
    expect(hotHumid.scentAdvice(true).contains('76%'), isTrue);

    // #5 Anti-Redundancy Buy Guard + Budget Tracker
    await state.setBudgetConfig(yearlyBudget: 25000, currency: 'EGP');
    expect(state.spentThisYearInBudgetCurrency, 21000);

    final wishDuplicate = await state.addPerfume(Perfume(
      id: '',
      name: 'Rose Oud Elixir',
      brand: 'Test House',
      topNotes: const ['Bulgarian Rose'],
      heartNotes: const ['Turkish Rose', 'Laotian Oud'],
      baseNotes: const ['Vanilla', 'Benzoin', 'Amber'],
      accords: const [
        AccordItem(name: 'Rose', intensity: 1.0),
        AccordItem(name: 'Vanilla', intensity: 0.92),
        AccordItem(name: 'Oud', intensity: 0.85),
      ],
      price: 8000,
      currency: 'EGP',
      isWishlist: true,
      createdAt: DateTime.now(),
    ));

    final rep = state.analyzeRedundancy(wishDuplicate);
    expect(rep.verdictLevel, 'high');
    expect(rep.maxOverlapPercent, greaterThanOrEqualTo(70));
    expect(rep.exceedsBudget, isTrue);
    expect(rep.remainingBudgetAfterBuy, -4000);
  });

  test('GoogleDriveSyncService photo classification, fingerprinting, and multipart body work cleanly', () async {
    expect(GoogleDriveSyncService.isLocalPersonalPhoto('https://fimgs.net/mdimg/perfume/123.jpg'), isFalse);
    expect(GoogleDriveSyncService.isLocalPersonalPhoto('cloud_photo:perfume:1'), isFalse);
    expect(GoogleDriveSyncService.isLocalPersonalPhoto('/data/user/0/app/photo.jpg'), isTrue);
    expect(GoogleDriveSyncService.isLocalPersonalPhoto('data:image/jpeg;base64,/9j/4AAQ'), isTrue);

    final sampleBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5]);
    final fp1 = GoogleDriveSyncService.computePhotoFingerprint(sampleBytes);
    final fp2 = GoogleDriveSyncService.computePhotoFingerprint(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 6]));
    expect(fp1, isNot(fp2));

    final decoded = await GoogleDriveSyncService.readLocalPhotoBytes(
      'data:image/jpeg;base64,${base64Encode(sampleBytes)}',
    );
    expect(decoded, sampleBytes);

    final mp = GoogleDriveSyncService.buildMultipartRelatedBody(
      boundary: 'test_b',
      metadata: {'name': 'scentora_wardrobe_v1.json', 'parents': ['appDataFolder']},
      contentType: 'application/json',
      contentBytes: Uint8List.fromList(utf8.encode('{"ok":true}')),
    );
    final mpStr = utf8.decode(mp);
    expect(mpStr.contains('--test_b'), isTrue);
    expect(mpStr.contains('appDataFolder'), isTrue);
    expect(mpStr.contains('{"ok":true}'), isTrue);
  });

  test('PhotoAutoRestorer extracts Fragrantica IDs and builds CDN bottle URLs', () {
    expect(
      PhotoAutoRestorer.extractFragranticaId(
        'https://www.fragrantica.com/perfume/Lattafa-Perfumes/Yara-Candy-95752.html',
      ),
      '95752',
    );
    expect(
      PhotoAutoRestorer.buildCdnPhotoUrl('95752'),
      'https://fimgs.net/mdimg/perfume/375x500.95752.jpg',
    );
    expect(
      PhotoAutoRestorer.extractFragranticaId('https://www.fragrantica.com/search/'),
      isNull,
    );
  });
}
