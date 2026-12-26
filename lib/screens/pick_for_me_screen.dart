import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/weather_service.dart';
import '../state/app_state.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/save_combo_dialog.dart';
import 'perfume_detail_screen.dart';
import 'scent_wheel_screen.dart';
import 'travel_capsule_screen.dart';

class PickForMeScreen extends StatefulWidget {
  const PickForMeScreen({super.key});

  @override
  State<PickForMeScreen> createState() => _PickForMeScreenState();
}

class _PickForMeScreenState extends State<PickForMeScreen> {
  String? _selectedCategoryId;
  String _weather = 'mild'; // warm | mild | cool
  bool _wantCombo = false;
  int _pickIndex = 0;
  bool _revealed = false;
  bool _loadingWeather = false;
  LiveWeatherInfo? _liveWeather;

  Future<void> _detectWeather() async {
    setState(() => _loadingWeather = true);
    try {
      final info = await WeatherService.fetchCurrentWeather();
      if (!mounted) return;
      setState(() {
        _liveWeather = info;
        _weather = info.weatherBucket;
        _pickIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Weather unavailable: $e')),
      );
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final singleCandidates = state.pickSingleCandidates(
      categoryId: _selectedCategoryId,
      weather: _weather,
    );
    final comboCandidates = state.pickComboCandidates(
      categoryId: _selectedCategoryId,
      weather: _weather,
    );

    final Perfume? pickedSingle = singleCandidates.isNotEmpty
        ? singleCandidates[_pickIndex % singleCandidates.length]
        : null;
    final LayeringRecommendation? pickedCombo = comboCandidates.isNotEmpty
        ? comboCandidates[_pickIndex % comboCandidates.length]
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Text(strings.pickForMeTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(strings.pickForMeSub, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        // Quick Cards: Travel Capsule + Spin the Scent Wheel
        Row(
          children: [
            Expanded(
              child: Card(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TravelCapsuleScreen(),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.isBoutiqueStyle ? '🧳' : '✈️',
                          style: const TextStyle(fontSize: 22),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.t('Travel Bag', 'حقيبة السفر'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          strings.t('2–3 smart bottles', 'أصغر 2-3 عطور'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Card(
                color: const Color(0xFFC95A74).withValues(alpha: 0.09),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ScentWheelScreen(),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🎡', style: TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(
                          strings.t('Spin Wheel', 'عجلة الحظ'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          strings.t('Surprise pick!', 'مفاجأة النهاردة!'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Step 1: Occasion
        Text(
          strings.selectOccasion,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(strings.allFilter),
              selected: _selectedCategoryId == null,
              onSelected: (_) => setState(() {
                _selectedCategoryId = null;
                _pickIndex = 0;
              }),
            ),
            ...state.categories.map((cat) {
              return ChoiceChip(
                label: Text(cat.label(state.isArabic)),
                selected: _selectedCategoryId == cat.id,
                onSelected: (_) => setState(() {
                  _selectedCategoryId = cat.id;
                  _pickIndex = 0;
                }),
              );
            }),
          ],
        ),

        const SizedBox(height: 18),

        // Step 2: Weather + Live Auto-Detect
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              strings.selectWeather,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            TextButton.icon(
              onPressed: _loadingWeather ? null : _detectWeather,
              icon: _loadingWeather
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded, size: 16),
              label: Text(
                _liveWeather != null
                    ? '${_liveWeather!.city} • ${_liveWeather!.temperatureC.round()}°C'
                    : strings.t('Auto Weather', 'الجو دلوقتي'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
              value: 'warm',
              icon: const Icon(Icons.wb_sunny_outlined, size: 17),
              label: Text(strings.weatherWarm),
            ),
            ButtonSegment(
              value: 'mild',
              icon: const Icon(Icons.cloud_outlined, size: 17),
              label: Text(strings.weatherMild),
            ),
            ButtonSegment(
              value: 'cool',
              icon: const Icon(Icons.ac_unit_rounded, size: 17),
              label: Text(strings.weatherCool),
            ),
          ],
          selected: {_weather},
          onSelectionChanged: (v) => setState(() {
            _weather = v.first;
            _pickIndex = 0;
          }),
        ),

        const SizedBox(height: 18),

        // Step 3: Single vs Combo
        Text(
          strings.selectStyle,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.spa_outlined, size: 17),
              label: Text(strings.singleScent),
            ),
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.layers_outlined, size: 17),
              label: Text(strings.layeringCombo),
            ),
          ],
          selected: {_wantCombo},
          onSelectionChanged: (v) => setState(() {
            _wantCombo = v.first;
            _pickIndex = 0;
          }),
        ),

        const SizedBox(height: 20),

        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: state.perfumes.isEmpty
                ? null
                : () {
                    setState(() {
                      if (_revealed) {
                        _pickIndex++;
                      } else {
                        _revealed = true;
                        _pickIndex = 0;
                      }
                    });
                  },
            icon: Icon(
              _revealed ? Icons.shuffle_rounded : Icons.auto_awesome_rounded,
            ),
            label: Text(_revealed ? strings.shufflePick : strings.revealPick),
          ),
        ),

        if (_revealed) ...[
          const SizedBox(height: 22),
          if (!_wantCombo && pickedSingle != null)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PerfumeDetailScreen(perfumeId: pickedSingle.id),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      PerfumeBottleArt(
                        perfume: pickedSingle,
                        width: 86,
                        height: 118,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pickedSingle.brand.toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              pickedSingle.name,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${ScentTranslator.accord(pickedSingle.primaryAccord, state.isArabic)} • ${ScentTranslator.concentration(pickedSingle.concentration, state.isArabic)}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            if (pickedSingle.allNotes.isNotEmpty)
                              Text(
                                pickedSingle.allNotes
                                    .take(4)
                                    .map((n) => ScentTranslator.note(n, state.isArabic))
                                    .join(' · '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (_wantCombo && pickedCombo != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          pickedCombo.harmonyTag(state.isArabic),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${pickedCombo.compatibilityScore}% ${strings.matchScore}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              PerfumeBottleArt(
                                perfume: pickedCombo.firstSpray,
                                width: 82,
                                height: 106,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '1️⃣ ${pickedCombo.firstSpray.name}',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.add_rounded, size: 28),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              PerfumeBottleArt(
                                perfume: pickedCombo.secondSpray,
                                width: 82,
                                height: 106,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '2️⃣ ${pickedCombo.secondSpray.name}',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      pickedCombo.reason(state.isArabic),
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pickedCombo.sprayTip(state.isArabic),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonalIcon(
                        onPressed: () => showSaveComboDialog(
                          context: context,
                          basePerfume: pickedCombo.firstSpray,
                          topPerfume: pickedCombo.secondSpray,
                          defaultOccasion:
                              pickedCombo.bestOccasion(state.isArabic),
                        ),
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: Text(strings.saveCombo),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(strings.needMoreForLayering),
              ),
            ),
        ],
      ],
    );
  }
}
