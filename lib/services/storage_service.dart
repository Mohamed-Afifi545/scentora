import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/closet_shelf.dart';
import '../models/perfume.dart';

class StorageService {
  static const _kPerfumes = 'sillage_perfumes_v1';
  static const _kCategories = 'sillage_categories_v1';
  static const _kSavedCombos = 'sillage_saved_combos_v1';
  static const _kSotdLogs = 'sillage_sotd_logs_v1';
  static const _kClosetShelves = 'sillage_closet_shelves_v1';
  static const _kIsArabic = 'sillage_is_arabic_v1';
  static const _kIsDarkMode = 'sillage_is_dark_mode_v1';
  static const _kIsBoutiqueStyle = 'sillage_is_boutique_style_v1';
  static const _kUseOfflineDb = 'sillage_use_offline_db_v1';
  static const _kHidePrices = 'sillage_hide_prices_v1';
  static const _kShelfView = 'sillage_shelf_view_v1';
  static const _kDailyReminder = 'sillage_daily_reminder_v1';
  static const _kGeminiApiKey = 'sillage_gemini_api_key_v1';
  static const _kTavilyApiKey = 'sillage_tavily_api_key_v1';
  static const _kGithubRepo = 'sillage_github_repo_v1';
  static const _kDismissedUpdateTag = 'sillage_dismissed_update_tag_v1';
  static const _kWeatherCity = 'sillage_weather_city_v1';
  static const _kWeatherLat = 'sillage_weather_lat_v1';
  static const _kWeatherLon = 'sillage_weather_lon_v1';
  static const _kYearlyBudget = 'sillage_yearly_budget_v1';
  static const _kBudgetCurrency = 'sillage_budget_currency_v1';
  static const _kLastCloudSync = 'sillage_last_cloud_sync_v1';
  static const _kCloudAutoSync = 'sillage_cloud_auto_sync_v1';
  static const _kGoogleWebClientId = 'sillage_google_web_client_id_v1';
  static const _kWebSeeded = 'sillage_web_seeded_v1';
  static const _kInitialized = 'sillage_initialized_v1';

  Future<bool> isInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kInitialized) ?? false;
  }

  Future<void> markInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kInitialized, true);
  }

  Future<bool> isWebSeeded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kWebSeeded) ?? false;
  }

  Future<void> markWebSeeded() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kWebSeeded, true);
  }

  Future<List<Perfume>> loadPerfumes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPerfumes);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Perfume.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePerfumes(List<Perfume> perfumes) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(perfumes.map((p) => p.toJson()).toList());
    await prefs.setString(_kPerfumes, encoded);
  }

  Future<List<PerfumeCategory>> loadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCategories);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PerfumeCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCategories(List<PerfumeCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
    await prefs.setString(_kCategories, encoded);
  }

  Future<List<SavedCombo>> loadSavedCombos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSavedCombos);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SavedCombo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSavedCombos(List<SavedCombo> combos) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(combos.map((c) => c.toJson()).toList());
    await prefs.setString(_kSavedCombos, encoded);
  }

  Future<List<ScentOfTheDayEntry>> loadSotdLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSotdLogs);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ScentOfTheDayEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSotdLogs(List<ScentOfTheDayEntry> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(logs.map((l) => l.toJson()).toList());
    await prefs.setString(_kSotdLogs, encoded);
  }

  Future<List<ClosetShelf>> loadClosetShelves() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kClosetShelves);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ClosetShelf.fromJson)
        .toList();
  }

  Future<void> saveClosetShelves(List<ClosetShelf> shelves) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(shelves.map((s) => s.toJson()).toList());
    await prefs.setString(_kClosetShelves, encoded);
  }

  Future<bool> loadIsArabic() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsArabic) ?? false; // English default
  }

  Future<void> saveIsArabic(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsArabic, value);
  }

  Future<bool> loadIsDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsDarkMode) ?? false; // Warm Boutique Light default
  }

  Future<void> saveIsDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsDarkMode, value);
  }

  Future<bool> loadIsBoutiqueStyle() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsBoutiqueStyle) ?? true; // Sleek browser style default
  }

  Future<void> saveIsBoutiqueStyle(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsBoutiqueStyle, value);
  }

  Future<bool> loadUseOfflineDb() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kUseOfflineDb) ?? true;
  }

  Future<void> saveUseOfflineDb(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUseOfflineDb, value);
  }

  Future<bool> loadHidePrices() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kHidePrices) ?? false;
  }

  Future<void> saveHidePrices(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHidePrices, value);
  }

  Future<bool> loadShelfView() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kShelfView) ?? false;
  }

  Future<void> saveShelfView(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kShelfView, value);
  }

  Future<bool> loadDailyReminder() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kDailyReminder) ?? false;
  }

  Future<void> saveDailyReminder(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDailyReminder, value);
  }

  Future<String> loadGeminiApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kGeminiApiKey) ?? '';
  }

  Future<void> saveGeminiApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGeminiApiKey, key.trim());
  }

  Future<String> loadTavilyApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTavilyApiKey) ?? '';
  }

  Future<void> saveTavilyApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTavilyApiKey, key.trim());
  }

  Future<String> loadGithubRepo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kGithubRepo) ?? '';
  }

  Future<void> saveGithubRepo(String repo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGithubRepo, repo.trim());
  }

  Future<String> loadDismissedUpdateTag() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kDismissedUpdateTag) ?? '';
  }

  Future<void> saveDismissedUpdateTag(String tag) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDismissedUpdateTag, tag.trim());
  }

  Future<(String, double, double)> loadWeatherLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString(_kWeatherCity) ?? 'Cairo';
    final lat = prefs.getDouble(_kWeatherLat) ?? 30.0444;
    final lon = prefs.getDouble(_kWeatherLon) ?? 31.2357;
    return (city, lat, lon);
  }

  Future<void> saveWeatherLocation(String city, double lat, double lon) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kWeatherCity, city.trim());
    await prefs.setDouble(_kWeatherLat, lat);
    await prefs.setDouble(_kWeatherLon, lon);
  }

  Future<(double, String)> loadBudgetConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final yearly = prefs.getDouble(_kYearlyBudget) ?? 0.0;
    final currency = prefs.getString(_kBudgetCurrency) ?? 'EGP';
    return (yearly, currency);
  }

  Future<void> saveBudgetConfig(double yearlyBudget, String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kYearlyBudget, yearlyBudget);
    await prefs.setString(_kBudgetCurrency, currency);
  }

  Future<DateTime?> loadLastCloudSync() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastCloudSync);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveLastCloudSync(DateTime? dt) async {
    final prefs = await SharedPreferences.getInstance();
    if (dt == null) {
      await prefs.remove(_kLastCloudSync);
    } else {
      await prefs.setString(_kLastCloudSync, dt.toIso8601String());
    }
  }

  Future<bool> loadCloudAutoSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kCloudAutoSync) ?? true;
  }

  Future<void> saveCloudAutoSync(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCloudAutoSync, enabled);
  }

  Future<String> loadGoogleWebClientId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kGoogleWebClientId) ?? '';
  }

  Future<void> saveGoogleWebClientId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGoogleWebClientId, id.trim());
  }
}
