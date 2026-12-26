import 'package:flutter_test/flutter_test.dart';
import 'package:sillage_wardrobe/services/perfume_parser.dart';

void main() {
  test('Smart Paste extracts name, brand, concentration, notes & accords from "is an" prose', () {
    const sample =
        'La Vie Est Belle Vanille Nude by Lancôme is an Amber Vanilla fragrance for women. '
        'Top notes are Solar Notes and Grasse Jasmine; middle note is Madagascar Bourbon Vanilla; '
        'base notes are White Musk and Sandalwood.';
    final d = PerfumeParser.parseFromText(sample);
    expect(d.name, 'La Vie Est Belle Vanille Nude');
    expect(d.brand, 'Lancôme');
    expect(d.topNotes, containsAll(['Solar Notes', 'Grasse Jasmine']));
    expect(d.heartNotes, contains('Madagascar Bourbon Vanilla'));
    expect(d.baseNotes, containsAll(['White Musk', 'Sandalwood']));
    expect(d.accords, isNotEmpty);
    expect(d.seasons, isNotNull);
  });

  test('Smart Paste extracts name & brand from Fragrantica header without "by"', () {
    const sample = '''
Fragrantica
Perfumes
La Vie Est Belle Vanille Nude Lancôme for women
main accords
vanilla
musk
Top Notes
Solar Notes
Jasmine
''';
    final d = PerfumeParser.parseFromText(sample);
    expect(d.name, 'La Vie Est Belle Vanille Nude');
    expect(d.brand, 'Lancôme');
    expect(d.topNotes, containsAll(['Solar Notes', 'Jasmine']));
    expect(d.accords.first.name, 'Vanilla');
  });

  test('Yara Candy note-based accord inference detects Fruity & Sweet instead of Woody', () {
    final accords = PerfumeParser.inferAccordsFromNotes(
      topNotes: ['Green Mandarin', 'Black Currant'],
      heartNotes: ['Strawberry Fizz Candy', 'Gardenia'],
      baseNotes: ['Vanilla Syrup', 'Sandalwood', 'Musk', 'Amber'],
      extraText: 'Yara Candy',
    );
    expect(accords, isNotEmpty);
    expect(accords.first.name, anyOf('Fruity', 'Sweet'));
    expect(accords.any((a) => a.name == 'Fruity'), isTrue);
    expect(accords.any((a) => a.name == 'Sweet'), isTrue);
  });

  test('WHEN TO WEAR vote numbers extract exact season & day/night percentages', () {
    const sample = '''
Balas Rose Ibraheem AlQurashi for women and men
WHEN TO WEAR
winter
55
spring
28
summer
12
fall
39
day
29
night
50
''';
    final d = PerfumeParser.parseFromText(sample);
    expect(d.name, 'Balas Rose');
    expect(d.brand, 'Ibraheem AlQurashi');
    expect(d.seasons!.winter, closeTo(1.0, 0.02));
    expect(d.seasons!.spring, closeTo(28 / 55, 0.02));
    expect(d.seasons!.summer, closeTo(12 / 55, 0.02));
    expect(d.seasons!.fall, closeTo(39 / 55, 0.02));
    expect(d.dayScore, closeTo(29 / 55, 0.02));
    expect(d.nightScore, closeTo(50 / 55, 0.02));
  });
}
