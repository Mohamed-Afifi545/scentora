import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/weather_service.dart';
import '../state/app_state.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/save_combo_dialog.dart';
import 'closet_map_screen.dart';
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
  String? _weatherError;
  bool _didAutoLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didAutoLoad) {
      _didAutoLoad = true;
      final state = AppStateScope.of(context);
      Future.microtask(() => _loadSavedCityWeather(state, silent: true));
    }
  }

  Future<void> _loadSavedCityWeather(
    AppState state, {
    bool silent = false,
  }) async {
    if (!mounted) return;
    setState(() {
      _loadingWeather = true;
      _weatherError = null;
    });
    try {
      final info = await WeatherService.fetchWeatherForCoords(
        city: state.weatherCity,
        lat: state.weatherLat,
        lon: state.weatherLon,
      );
      if (!mounted) return;
      setState(() {
        _liveWeather = info;
        _weather = info.weatherBucket;
        _pickIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _weatherError = e.toString());
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Weather unavailable: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

  Future<void> _autoDetectWeather(AppState state) async {
    setState(() {
      _loadingWeather = true;
      _weatherError = null;
    });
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
      // Fallback to saved city weather
      await _loadSavedCityWeather(state, silent: false);
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

  Future<void> _showCityPickerSheet(
    BuildContext context,
    AppState state,
  ) async {
    final s = state.strings;
    final ctrl = TextEditingController();
    List<WeatherCity> results = WeatherService.presetCities;
    bool searching = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            6,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.t('Choose Your City', 'اختاري مدينتك للطقس'),
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _autoDetectWeather(state);
                    },
                    icon: const Icon(Icons.my_location_rounded, size: 16),
                    label: Text(s.t('Auto Detect', 'تحديد تلقائي')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      decoration: InputDecoration(
                        hintText: s.t(
                          'Search any city (e.g. Alexandria, Riyadh)...',
                          'ابحثي عن أي مدينة (مثلاً: الإسكندرية، الرياض)...',
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                      onSubmitted: (v) async {
                        setModal(() => searching = true);
                        final found = await WeatherService.searchCities(v);
                        if (ctx.mounted) {
                          setModal(() {
                            results = found;
                            searching = false;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: searching
                        ? null
                        : () async {
                            setModal(() => searching = true);
                            final found =
                                await WeatherService.searchCities(ctrl.text);
                            if (ctx.mounted) {
                              setModal(() {
                                results = found;
                                searching = false;
                              });
                            }
                          },
                    child: searching
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(s.t('Find', 'بحث')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = results[i];
                    final active = c.name.toLowerCase() ==
                        state.weatherCity.toLowerCase();
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.location_city_rounded,
                        color: active
                            ? Theme.of(ctx).colorScheme.primary
                            : null,
                      ),
                      title: Text(
                        c.displayLabel,
                        style: TextStyle(
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                      trailing: active
                          ? Icon(
                              Icons.check_rounded,
                              color: Theme.of(ctx).colorScheme.primary,
                            )
                          : null,
                      onTap: () async {
                        await state.setWeatherLocation(
                          city: c.name,
                          lat: c.lat,
                          lon: c.lon,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _loadSavedCityWeather(state, silent: false);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final singleCandidates = _liveWeather != null
        ? state.pickWeatherSmartSingles(
            _liveWeather!,
            categoryId: _selectedCategoryId,
          )
        : state.pickSingleCandidates(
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

    // Instant live-weather top recommendation (shown right inside the weather card!)
    final Perfume? weatherTopSingle =
        singleCandidates.isNotEmpty ? singleCandidates.first : null;
    final LayeringRecommendation? weatherTopCombo =
        comboCandidates.isNotEmpty ? comboCandidates.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Text(strings.pickForMeTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(strings.pickForMeSub, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),

        // LIVE WEATHER AUTO-PICK CARD (#3)
        Card(
          color: theme.colorScheme.primary.withValues(alpha: 0.09),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _liveWeather?.conditionEmoji ?? '🌤️',
                      style: const TextStyle(fontSize: 28),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _liveWeather != null
                                      ? '${_liveWeather!.city} • ${_liveWeather!.temperatureC.round()}°C'
                                      : state.weatherCity,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (_liveWeather != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '💧 ${_liveWeather!.humidity}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            _loadingWeather
                                ? strings.t(
                                    'Fetching live weather...',
                                    'جاري جلب طقس النهاردة...',
                                  )
                                : _liveWeather != null
                                    ? '${_liveWeather!.conditionLabel(state.isArabic)} • ${strings.t("Feels", "الإحساس")} ${_liveWeather!.feelsLikeC.round()}°C'
                                    : _weatherError != null
                                        ? strings.t(
                                            'Tap refresh to fetch live weather',
                                            'اضغط تحديث لجلب طقس النهاردة',
                                          )
                                        : strings.t(
                                            'Live weather scent advisor',
                                            'مستشار العطور حسب طقس النهاردة',
                                          ),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: strings.t('Change City', 'تغيير المدينة'),
                      onPressed: () => _showCityPickerSheet(context, state),
                      icon: const Icon(Icons.edit_location_alt_outlined,
                          size: 20),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: strings.t('Refresh Weather', 'تحديث الطقس'),
                      onPressed: _loadingWeather
                          ? null
                          : () => _loadSavedCityWeather(state, silent: false),
                      icon: _loadingWeather
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 20),
                    ),
                  ],
                ),
                if (_liveWeather != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _liveWeather!.scentAdvice(state.isArabic),
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (weatherTopSingle != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        PerfumeBottleArt(
                          perfume: weatherTopSingle,
                          width: 44,
                          height: 58,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PerfumeDetailScreen(
                                  perfumeId: weatherTopSingle.id,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.t(
                                    '✨ Best for Today\'s Weather',
                                    '✨ أنسب عطر لجو النهاردة',
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  weatherTopSingle.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (weatherTopCombo != null)
                                  Text(
                                    '${strings.t("Combo", "أو كومبو")}: ${weatherTopCombo.firstSpray.name} + ${weatherTopCombo.secondSpray.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: strings.t(
                            'Locate in Closet',
                            'مكانه في الدولاب',
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClosetMapScreen(
                                initialHighlightIds: [weatherTopSingle.id],
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.my_location_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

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

        // Step 2: Weather Override
        Text(
          strings.selectWeather,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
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
                  child: Column(
                    children: [
                      Row(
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
                                        .map((n) => ScentTranslator.note(
                                            n, state.isArabic))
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
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClosetMapScreen(
                                initialHighlightIds: [pickedSingle.id],
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.my_location_rounded, size: 17),
                          label: Text(
                            strings.t('Find in Closet', 'مكانه في الدولاب'),
                          ),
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClosetMapScreen(
                                initialHighlightIds: [
                                  pickedCombo.firstSpray.id,
                                  pickedCombo.secondSpray.id,
                                ],
                                initialHighlightRoles: [
                                  strings.t('1️⃣ Base', '1️⃣ الأولى'),
                                  strings.t('2️⃣ Top', '2️⃣ الثانية'),
                                ],
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.my_location_rounded, size: 17),
                          label: Text(
                            strings.t('Find Both', 'أماكنهم في الدولاب'),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => showSaveComboDialog(
                            context: context,
                            basePerfume: pickedCombo.firstSpray,
                            topPerfume: pickedCombo.secondSpray,
                            defaultOccasion:
                                pickedCombo.bestOccasion(state.isArabic),
                          ),
                          icon: const Icon(Icons.bookmark_add_outlined,
                              size: 18),
                          label: Text(strings.saveCombo),
                        ),
                      ],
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
