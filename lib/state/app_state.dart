import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/seed_data.dart';
import '../l10n/app_strings.dart';
import '../l10n/scent_translator.dart';
import '../models/closet_shelf.dart';
import '../models/perfume.dart';
import '../services/google_drive_sync_service.dart';
import '../services/layering_engine.dart';
import '../services/photo_auto_restorer.dart';
import '../services/reminder_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../services/weather_service.dart';

class RedundancyReport {
  final int maxOverlapPercent;
  final String verdictLevel; // 'high' | 'moderate' | 'unique'
  final List<SimilarityMatch> matches;
  final bool budgetConfigured;
  final double? remainingBudgetAfterBuy;

  const RedundancyReport({
    required this.maxOverlapPercent,
    required this.verdictLevel,
    required this.matches,
    required this.budgetConfigured,
    this.remainingBudgetAfterBuy,
  });

  bool get exceedsBudget =>
      budgetConfigured &&
      remainingBudgetAfterBuy != null &&
      remainingBudgetAfterBuy! < 0;
}

class ClosetSwapSuggestion {
  final Perfume perfume;
  final ClosetShelf shelf;
  final ClosetPlacement placement;
  final double seasonScore;

  const ClosetSwapSuggestion({
    required this.perfume,
    required this.shelf,
    required this.placement,
    required this.seasonScore,
  });
}

class SeasonalSwapPlan {
  final String seasonKey; // 'winter' | 'spring' | 'summer' | 'fall'
  final List<ClosetSwapSuggestion> bringToFront;
  final List<ClosetSwapSuggestion> moveToBack;
  final int alreadyWellPlacedCount;

  const SeasonalSwapPlan({
    required this.seasonKey,
    required this.bringToFront,
    required this.moveToBack,
    required this.alreadyWellPlacedCount,
  });

  int get totalActions => bringToFront.length + moveToBack.length;
}

class AppState extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final GoogleDriveSyncService _cloudSync = GoogleDriveSyncService();
  final Uuid _uuid = const Uuid();
  Timer? _autoSyncTimer;
  bool _isRestoringFromCloud = false;

  List<Perfume> _perfumes = [];
  List<PerfumeCategory> _categories = [];
  List<SavedCombo> _savedCombos = [];
  List<ScentOfTheDayEntry> _sotdLogs = [];
  List<ClosetShelf> _closetShelves = [];
  bool _isArabic = false;
  bool _isDarkMode = false;
  bool _isBoutiqueStyle = true;
  bool _useOfflineDatabase = true;
  bool _hidePrices = false;
  bool _isShelfView = false;
  bool _dailyReminderEnabled = false;
  String _geminiApiKey = '';
  String _tavilyApiKey = '';
  String _githubRepo = UpdateService.defaultRepo;
  String _dismissedUpdateTag = '';
  String _weatherCity = 'Cairo';
  double _weatherLat = 30.0444;
  double _weatherLon = 31.2357;
  double _yearlyBudget = 0.0;
  String _budgetCurrency = 'EGP';
  CloudUserProfile? _cloudUser;
  bool _isCloudSyncing = false;
  DateTime? _lastCloudSyncAt;
  bool _cloudAutoSyncEnabled = true;
  String _googleWebClientId = '';
  String? _cloudSyncError;
  AppUpdateInfo? _availableUpdate;
  bool _updateCheckedThisSession = false;
  bool _isLoading = true;

  // Active wardrobe filters & sort
  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _favoritesOnly = false;
  bool _wishlistOnly = false;
  bool _trayOnly = false;
  bool _archiveOnly = false;
  String _sortBy = 'newest'; // newest | compliments | longevity | fill_low | price_high | name
  String? _selectedNoteFilter;

  List<Perfume> get perfumes => List.unmodifiable(_perfumes);
  List<Perfume> get ownedPerfumes =>
      _perfumes.where((p) => !p.isWishlist && !p.isArchived).toList();
  List<Perfume> get wishlistPerfumes =>
      _perfumes.where((p) => p.isWishlist && !p.isArchived).toList();
  List<Perfume> get archivedPerfumes =>
      _perfumes.where((p) => p.isArchived).toList();
  List<Perfume> get trayPerfumes => _perfumes
      .where((p) => !p.isWishlist && !p.isArchived && p.inMonthlyTray)
      .toList();
  List<PerfumeCategory> get categories => List.unmodifiable(_categories);
  List<SavedCombo> get savedCombos => List.unmodifiable(_savedCombos);
  List<ScentOfTheDayEntry> get sotdLogs => List.unmodifiable(_sotdLogs);
  List<ClosetShelf> get closetShelves => List.unmodifiable(_closetShelves);
  bool get isArabic => _isArabic;
  bool get isDarkMode => _isDarkMode;
  bool get isBoutiqueStyle => _isBoutiqueStyle;
  bool get useOfflineDatabase => _useOfflineDatabase;
  bool get hidePrices => _hidePrices;
  bool get isShelfView => _isShelfView;
  bool get dailyReminderEnabled => _dailyReminderEnabled;
  String get geminiApiKey => _geminiApiKey;
  String get tavilyApiKey => _tavilyApiKey;
  String get githubRepo => _githubRepo;
  String get weatherCity => _weatherCity;
  double get weatherLat => _weatherLat;
  double get weatherLon => _weatherLon;
  double get yearlyBudget => _yearlyBudget;
  double get monthlyBudget => _yearlyBudget > 0 ? _yearlyBudget / 12.0 : 0.0;
  String get budgetCurrency => _budgetCurrency;
  CloudUserProfile? get cloudUser => _cloudUser;
  bool get isSignedInToGoogle => _cloudUser != null;
  bool get isCloudSyncing => _isCloudSyncing;
  DateTime? get lastCloudSyncAt => _lastCloudSyncAt;
  bool get cloudAutoSyncEnabled => _cloudAutoSyncEnabled;
  String get googleWebClientId => _googleWebClientId;
  String? get cloudSyncError => _cloudSyncError;
  AppUpdateInfo? get availableUpdate => _availableUpdate;
  bool get shouldShowUpdateBanner =>
      _availableUpdate != null &&
      _availableUpdate!.tagName != _dismissedUpdateTag;
  bool get isLoading => _isLoading;
  AppStrings get strings => AppStrings(_isArabic);

  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  bool get favoritesOnly => _favoritesOnly;
  bool get wishlistOnly => _wishlistOnly;
  bool get trayOnly => _trayOnly;
  bool get archiveOnly => _archiveOnly;
  String get sortBy => _sortBy;
  String? get selectedNoteFilter => _selectedNoteFilter;

  bool get hasSamplePerfumes => _perfumes.any((p) => p.isSample);

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    final initialized = await _storage.isInitialized();
    _isArabic = await _storage.loadIsArabic();
    _isDarkMode = await _storage.loadIsDarkMode();
    _isBoutiqueStyle = await _storage.loadIsBoutiqueStyle();
    _useOfflineDatabase = await _storage.loadUseOfflineDb();
    _hidePrices = await _storage.loadHidePrices();
    _isShelfView = await _storage.loadShelfView();
    _dailyReminderEnabled = await _storage.loadDailyReminder();
    _geminiApiKey = await _storage.loadGeminiApiKey();
    _tavilyApiKey = await _storage.loadTavilyApiKey();
    final savedRepo = await _storage.loadGithubRepo();
    _githubRepo = savedRepo.isEmpty
        ? UpdateService.defaultRepo
        : UpdateService.sanitizeRepo(savedRepo);
    _dismissedUpdateTag = await _storage.loadDismissedUpdateTag();
    final loc = await _storage.loadWeatherLocation();
    _weatherCity = loc.$1;
    _weatherLat = loc.$2;
    _weatherLon = loc.$3;
    final bCfg = await _storage.loadBudgetConfig();
    _yearlyBudget = bCfg.$1;
    _budgetCurrency = bCfg.$2;
    _lastCloudSyncAt = await _storage.loadLastCloudSync();
    _cloudAutoSyncEnabled = await _storage.loadCloudAutoSync();
    _googleWebClientId = await _storage.loadGoogleWebClientId();

    if (!initialized) {
      _categories = SeedData.defaultCategories();
      if (kIsWeb) {
        // Web preview comes pre-loaded with rich sample data for live exploration
        _perfumes = SeedData.sampleWardrobe();
        _savedCombos = SeedData.sampleCombos();
        _sotdLogs = SeedData.sampleSotdLogs();
        _closetShelves = SeedData.sampleClosetShelves();
        if (_yearlyBudget <= 0) {
          _yearlyBudget = 100000.0;
          _budgetCurrency = 'EGP';
          await _storage.saveBudgetConfig(_yearlyBudget, _budgetCurrency);
        }
        await _storage.saveSavedCombos(_savedCombos);
        await _storage.saveSotdLogs(_sotdLogs);
        await _storage.saveClosetShelves(_closetShelves);
        await _storage.markWebSeeded();
      } else {
        // Android APK starts completely empty — 0 sample perfumes
        _perfumes = [];
        _savedCombos = [];
        _sotdLogs = [];
        _closetShelves = SeedData.defaultEmptyClosetShelves();
        await _storage.saveClosetShelves(_closetShelves);
      }
      await _storage.saveCategories(_categories);
      await _storage.savePerfumes(_perfumes);
      await _storage.markInitialized();
    } else {
      _categories = await _storage.loadCategories();
      if (_categories.isEmpty) {
        _categories = SeedData.defaultCategories();
        await _storage.saveCategories(_categories);
      }
      _perfumes = await _storage.loadPerfumes();
      _savedCombos = await _storage.loadSavedCombos();
      _sotdLogs = await _storage.loadSotdLogs();
      _closetShelves = await _storage.loadClosetShelves();

      // If Web preview was previously initialized empty, seed rich samples once
      if (kIsWeb && _perfumes.isEmpty && !(await _storage.isWebSeeded())) {
        _perfumes = SeedData.sampleWardrobe();
        if (_savedCombos.isEmpty) _savedCombos = SeedData.sampleCombos();
        if (_sotdLogs.isEmpty) _sotdLogs = SeedData.sampleSotdLogs();
        _closetShelves = SeedData.sampleClosetShelves();
        if (_yearlyBudget <= 0) {
          _yearlyBudget = 100000.0;
          _budgetCurrency = 'EGP';
          await _storage.saveBudgetConfig(_yearlyBudget, _budgetCurrency);
        }
        await _storage.savePerfumes(_perfumes);
        await _storage.saveSavedCombos(_savedCombos);
        await _storage.saveSotdLogs(_sotdLogs);
        await _storage.saveClosetShelves(_closetShelves);
        await _storage.markWebSeeded();
      }

      if (_closetShelves.isEmpty) {
        final hasSampleIds = _perfumes.any((p) => p.id.startsWith('sample_'));
        _closetShelves = (kIsWeb && hasSampleIds)
            ? SeedData.sampleClosetShelves()
            : SeedData.defaultEmptyClosetShelves();
        await _storage.saveClosetShelves(_closetShelves);
      }
    }

    _isLoading = false;
    notifyListeners();

    // Non-blocking silent Google restore if user signed in previously
    unawaited(_trySilentGoogleRestore());
  }

  Future<void> _trySilentGoogleRestore() async {
    try {
      final profile = await _cloudSync.trySilentSignIn(
        webClientId: _googleWebClientId,
      );
      if (profile != null) {
        _cloudUser = profile;
        notifyListeners();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }

  void _scheduleAutoCloudSync() {
    if (!isSignedInToGoogle || !_cloudAutoSyncEnabled || _isRestoringFromCloud) {
      return;
    }
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(seconds: 3), () {
      unawaited(syncNowToCloud(silent: true));
    });
  }

  Future<void> setCloudAutoSyncEnabled(bool enabled) async {
    if (_cloudAutoSyncEnabled == enabled) return;
    _cloudAutoSyncEnabled = enabled;
    notifyListeners();
    await _storage.saveCloudAutoSync(enabled);
  }

  Future<void> setGoogleWebClientId(String id) async {
    _googleWebClientId = id.trim();
    notifyListeners();
    await _storage.saveGoogleWebClientId(_googleWebClientId);
  }

  /// Signs in with Google and immediately checks whether a cloud backup already
  /// exists in Google Drive `appDataFolder` so the UI can prompt Restore / Merge.
  Future<(CloudUserProfile?, CloudBackupSummary?)> signInWithGoogle() async {
    _cloudSyncError = null;
    notifyListeners();
    final profile = await _cloudSync.signIn(webClientId: _googleWebClientId);
    if (profile == null) return (null, null);
    _cloudUser = profile;
    notifyListeners();
    try {
      final summary = await _cloudSync.fetchBackupSummary(
        webClientId: _googleWebClientId,
      );
      return (profile, summary);
    } catch (e) {
      _cloudSyncError = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return (profile, null);
    }
  }

  Future<void> signOutFromGoogle() async {
    _autoSyncTimer?.cancel();
    await _cloudSync.signOut();
    _cloudUser = null;
    _cloudSyncError = null;
    notifyListeners();
  }

  Future<CloudBackupSummary?> checkCloudBackup() async {
    if (!isSignedInToGoogle) return null;
    return _cloudSync.fetchBackupSummary(webClientId: _googleWebClientId);
  }

  Map<String, dynamic> exportWardrobePayload() => {
        'app': 'Scentora Perfume Wardrobe',
        'exportedAt': DateTime.now().toIso8601String(),
        'perfumes': _perfumes.map((p) => p.toJson()).toList(),
        'categories': _categories.map((c) => c.toJson()).toList(),
        'savedCombos': _savedCombos.map((c) => c.toJson()).toList(),
        'sotdLogs': _sotdLogs.map((l) => l.toJson()).toList(),
        'closetShelves': _closetShelves.map((s) => s.toJson()).toList(),
        'yearlyBudget': _yearlyBudget,
        'budgetCurrency': _budgetCurrency,
        'weatherCity': _weatherCity,
        'weatherLat': _weatherLat,
        'weatherLon': _weatherLon,
      };

  /// Uploads wardrobe JSON + all personal bottle & closet shelf photos to Google Drive.
  Future<CloudSyncStats?> syncNowToCloud({bool silent = false}) async {
    if (!isSignedInToGoogle || _isCloudSyncing) return null;
    _isCloudSyncing = true;
    _cloudSyncError = null;
    notifyListeners();
    try {
      final stats = await _cloudSync.uploadWardrobeAndPhotos(
        exportWardrobePayload(),
        webClientId: _googleWebClientId,
      );
      _lastCloudSyncAt = stats.syncedAt;
      await _storage.saveLastCloudSync(_lastCloudSyncAt);
      return stats;
    } catch (e) {
      _cloudSyncError = e.toString().replaceFirst('Exception: ', '');
      if (!silent) rethrow;
      return null;
    } finally {
      _isCloudSyncing = false;
      notifyListeners();
    }
  }

  /// Restores (or merges) a cloud backup from Google Drive including all personal photos!
  Future<int> restoreFromCloudBackup(
    CloudBackupSummary summary, {
    required bool replaceLocal,
    void Function(int done, int total)? onPhotoProgress,
  }) async {
    _isCloudSyncing = true;
    _isRestoringFromCloud = true;
    _cloudSyncError = null;
    notifyListeners();
    try {
      final hydrated = await _cloudSync.hydrateBackupWithPhotos(
        summary,
        webClientId: _googleWebClientId,
        onPhotoProgress: onPhotoProgress,
      );

      if (replaceLocal) {
        final rawCats = (hydrated['categories'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PerfumeCategory.fromJson)
            .toList();
        _categories =
            rawCats.isNotEmpty ? rawCats : SeedData.defaultCategories();

        _perfumes = (hydrated['perfumes'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((m) => Perfume.fromJson(m).copyWith(isSample: false))
            .toList();

        _savedCombos = (hydrated['savedCombos'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SavedCombo.fromJson)
            .toList();

        _sotdLogs = (hydrated['sotdLogs'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ScentOfTheDayEntry.fromJson)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final rawShelves =
            (hydrated['closetShelves'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(ClosetShelf.fromJson)
                .toList();
        _closetShelves = rawShelves.isNotEmpty
            ? rawShelves
            : SeedData.defaultEmptyClosetShelves();

        if (hydrated['yearlyBudget'] is num) {
          _yearlyBudget = (hydrated['yearlyBudget'] as num).toDouble();
        }
        if (hydrated['budgetCurrency'] is String &&
            (hydrated['budgetCurrency'] as String).isNotEmpty) {
          _budgetCurrency = hydrated['budgetCurrency'] as String;
        }
        if (hydrated['weatherCity'] is String &&
            hydrated['weatherLat'] is num &&
            hydrated['weatherLon'] is num) {
          _weatherCity = hydrated['weatherCity'] as String;
          _weatherLat = (hydrated['weatherLat'] as num).toDouble();
          _weatherLon = (hydrated['weatherLon'] as num).toDouble();
          await _storage.saveWeatherLocation(
            _weatherCity,
            _weatherLat,
            _weatherLon,
          );
        }

        await _storage.saveCategories(_categories);
        await _storage.savePerfumes(_perfumes);
        await _storage.saveSavedCombos(_savedCombos);
        await _storage.saveSotdLogs(_sotdLogs);
        await _storage.saveClosetShelves(_closetShelves);
        await _storage.saveBudgetConfig(_yearlyBudget, _budgetCurrency);
        _lastCloudSyncAt = DateTime.now();
        await _storage.saveLastCloudSync(_lastCloudSyncAt);
        return _perfumes.length;
      } else {
        final added = await importWardrobeJson(jsonEncode(hydrated));
        _lastCloudSyncAt = DateTime.now();
        await _storage.saveLastCloudSync(_lastCloudSyncAt);
        return added;
      }
    } catch (e) {
      _cloudSyncError = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isRestoringFromCloud = false;
      _isCloudSyncing = false;
      notifyListeners();
    }
  }

  // --- Theme & Language ---
  Future<void> toggleLanguage() async {
    _isArabic = !_isArabic;
    notifyListeners();
    await _storage.saveIsArabic(_isArabic);
  }

  Future<void> setLanguage(bool arabic) async {
    if (_isArabic == arabic) return;
    _isArabic = arabic;
    notifyListeners();
    await _storage.saveIsArabic(_isArabic);
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _storage.saveIsDarkMode(_isDarkMode);
  }

  Future<void> setDarkMode(bool dark) async {
    if (_isDarkMode == dark) return;
    _isDarkMode = dark;
    notifyListeners();
    await _storage.saveIsDarkMode(_isDarkMode);
  }

  Future<void> setBoutiqueStyle(bool boutique) async {
    if (_isBoutiqueStyle == boutique) return;
    _isBoutiqueStyle = boutique;
    notifyListeners();
    await _storage.saveIsBoutiqueStyle(_isBoutiqueStyle);
  }

  Future<void> setUseOfflineDatabase(bool enabled) async {
    if (_useOfflineDatabase == enabled) return;
    _useOfflineDatabase = enabled;
    notifyListeners();
    await _storage.saveUseOfflineDb(_useOfflineDatabase);
  }

  Future<void> setHidePrices(bool hidden) async {
    if (_hidePrices == hidden) return;
    _hidePrices = hidden;
    notifyListeners();
    await _storage.saveHidePrices(_hidePrices);
  }

  Future<void> toggleHidePrices() => setHidePrices(!_hidePrices);

  Future<void> setShelfView(bool shelf) async {
    if (_isShelfView == shelf) return;
    _isShelfView = shelf;
    notifyListeners();
    await _storage.saveShelfView(_isShelfView);
  }

  Future<void> toggleShelfView() => setShelfView(!_isShelfView);

  Future<void> setDailyReminderEnabled(bool enabled) async {
    if (_dailyReminderEnabled == enabled) return;
    _dailyReminderEnabled = enabled;
    notifyListeners();
    await _storage.saveDailyReminder(_dailyReminderEnabled);
  }

  Future<void> setGeminiApiKey(String key) async {
    _geminiApiKey = key.trim();
    notifyListeners();
    await _storage.saveGeminiApiKey(_geminiApiKey);
  }

  Future<void> setTavilyApiKey(String key) async {
    _tavilyApiKey = key.trim();
    notifyListeners();
    await _storage.saveTavilyApiKey(_tavilyApiKey);
  }

  Future<void> setGithubRepo(String repo) async {
    _githubRepo = UpdateService.sanitizeRepo(repo);
    _updateCheckedThisSession = false;
    notifyListeners();
    await _storage.saveGithubRepo(_githubRepo);
  }

  Future<void> setWeatherLocation({
    required String city,
    required double lat,
    required double lon,
  }) async {
    _weatherCity = city.trim().isEmpty ? 'Cairo' : city.trim();
    _weatherLat = lat;
    _weatherLon = lon;
    notifyListeners();
    await _storage.saveWeatherLocation(_weatherCity, _weatherLat, _weatherLon);
  }

  Future<void> setBudgetConfig({
    required double yearlyBudget,
    required String currency,
  }) async {
    _yearlyBudget = yearlyBudget < 0 ? 0.0 : yearlyBudget;
    _budgetCurrency = currency.trim().isEmpty ? 'EGP' : currency.trim();
    notifyListeners();
    await _storage.saveBudgetConfig(_yearlyBudget, _budgetCurrency);
    _scheduleAutoCloudSync();
  }

  Future<void> dismissUpdateBanner() async {
    final tag = _availableUpdate?.tagName;
    if (tag == null || tag.isEmpty) return;
    _dismissedUpdateTag = tag;
    notifyListeners();
    await _storage.saveDismissedUpdateTag(tag);
  }

  Future<UpdateCheckResult> checkForUpdates({bool silent = false}) async {
    if (silent && _updateCheckedThisSession) {
      final current = await UpdateService.getCurrentVersion();
      return UpdateCheckResult(
        status: _availableUpdate != null
            ? UpdateCheckStatus.updateAvailable
            : UpdateCheckStatus.upToDate,
        currentVersion: current,
        update: _availableUpdate,
      );
    }
    _updateCheckedThisSession = true;
    final result = await UpdateService.checkForUpdate(repo: _githubRepo);
    if (result.status == UpdateCheckStatus.updateAvailable &&
        result.update != null) {
      _availableUpdate = result.update;
      notifyListeners();
      if (silent && _availableUpdate!.tagName != _dismissedUpdateTag) {
        final v = _availableUpdate!.latestVersion;
        await ReminderService.showInstantNotification(
          id: 7701,
          title: _isArabic
              ? '✨ تحديث جديد لسينتورا متاح (v$v)'
              : '✨ Scentora Update v$v Available',
          body: _isArabic
              ? 'افتحي التطبيق للتحميل والتحديث فوراً بدون مسح عطورك!'
              : 'Open Scentora to download & update in-place — your wardrobe stays safe!',
        );
      }
    } else if (result.status == UpdateCheckStatus.upToDate) {
      if (_availableUpdate != null) {
        _availableUpdate = null;
        notifyListeners();
      }
    }
    return result;
  }

  // --- Filters ---
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    _favoritesOnly = value;
    notifyListeners();
  }

  void setWishlistOnly(bool value) {
    _wishlistOnly = value;
    notifyListeners();
  }

  void setTrayOnly(bool value) {
    _trayOnly = value;
    if (value) _archiveOnly = false;
    notifyListeners();
  }

  void setArchiveOnly(bool value) {
    _archiveOnly = value;
    if (value) {
      _wishlistOnly = false;
      _favoritesOnly = false;
      _trayOnly = false;
    }
    notifyListeners();
  }

  void setSortBy(String sort) {
    if (_sortBy == sort) return;
    _sortBy = sort;
    notifyListeners();
  }

  void setNoteFilter(String? note) {
    _selectedNoteFilter = note;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _favoritesOnly = false;
    _wishlistOnly = false;
    _trayOnly = false;
    _archiveOnly = false;
    _selectedNoteFilter = null;
    notifyListeners();
  }

  static String _foldText(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ñ', 'n');
  }

  List<Perfume> get filteredPerfumes {
    final list = _perfumes.where((p) {
      if (_archiveOnly) {
        if (!p.isArchived) return false;
      } else {
        if (p.isArchived) return false;
        if (_wishlistOnly != p.isWishlist) return false;
      }
      if (_favoritesOnly && !p.isFavorite) return false;
      if (_trayOnly && !p.inMonthlyTray) return false;
      if (_selectedCategoryId != null &&
          !p.categoryIds.contains(_selectedCategoryId)) {
        return false;
      }
      if (_selectedNoteFilter != null && _selectedNoteFilter!.isNotEmpty) {
        final target = _foldText(_selectedNoteFilter!);
        final matchNote = p.allNotes.any(
              (n) => _foldText(n).contains(target) || ScentTranslator.matchesNoteOrAccord(n, target),
            ) ||
            p.accords.any(
              (a) => _foldText(a.name).contains(target) || ScentTranslator.matchesNoteOrAccord(a.name, target),
            );
        if (!matchNote) return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _foldText(_searchQuery.trim());
        final inName = _foldText(p.name).contains(q);
        final inBrand = _foldText(p.brand).contains(q);
        final inNotes = p.allNotes.any(
          (n) => _foldText(n).contains(q) || ScentTranslator.matchesNoteOrAccord(n, q),
        );
        final inAccords = p.accords.any(
          (a) => _foldText(a.name).contains(q) || ScentTranslator.matchesNoteOrAccord(a.name, q),
        );
        if (!inName && !inBrand && !inNotes && !inAccords) return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'compliments':
        list.sort((a, b) => b.complimentsCount.compareTo(a.complimentsCount));
        break;
      case 'longevity':
        list.sort((a, b) => b.longevity.compareTo(a.longevity));
        break;
      case 'fill_low':
        list.sort((a, b) => a.fillLevel.compareTo(b.fillLevel));
        break;
      case 'price_high':
        list.sort((a, b) => (b.price ?? 0).compareTo(a.price ?? 0));
        break;
      case 'name':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case 'newest':
      default:
        break;
    }
    return list;
  }

  Perfume? getPerfumeById(String id) {
    for (final p in _perfumes) {
      if (p.id == id) return p;
    }
    return null;
  }

  PerfumeCategory? getCategoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  int countPerfumesInCategory(String categoryId) {
    return _perfumes.where((p) => p.categoryIds.contains(categoryId)).length;
  }

  // --- Perfume CRUD (Real-Time) ---
  Future<Perfume> addPerfume(Perfume perfume) async {
    final created = perfume.copyWith(
      id: perfume.id.isEmpty ? _uuid.v4() : perfume.id,
      isSample: false,
      createdAt: DateTime.now(),
    );
    _perfumes.insert(0, created);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
    return created;
  }

  Future<void> updatePerfume(Perfume updated) async {
    final idx = _perfumes.indexWhere((p) => p.id == updated.id);
    if (idx == -1) return;
    _perfumes[idx] = updated;
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
  }

  Future<void> deletePerfume(String id) async {
    _perfumes.removeWhere((p) => p.id == id);
    _savedCombos.removeWhere(
      (c) => c.basePerfumeId == id || c.topPerfumeId == id,
    );
    _closetShelves = _closetShelves
        .map((s) => s.copyWith(
              placements: s.placements.where((pl) => pl.perfumeId != id).toList(),
            ))
        .toList();
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    await _storage.saveSavedCombos(_savedCombos);
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> toggleFavorite(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(isFavorite: !_perfumes[idx].isFavorite);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
  }

  Future<void> updatePerfumePhoto(String id, String? imagePath) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = imagePath == null
        ? _perfumes[idx].copyWith(clearImagePath: true)
        : _perfumes[idx].copyWith(imagePath: imagePath);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
  }

  /// Auto-fetches official bottle photos for a single perfume (URL ID -> Offline DB -> Live lookup).
  Future<bool> autoRestorePhotoForPerfume(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return false;
    final p = _perfumes[idx];
    final match = await PhotoAutoRestorer.findBottlePhoto(
      p,
      tavilyApiKey: _tavilyApiKey,
    );
    if (match == null) return false;
    _perfumes[idx] = p.copyWith(
      imagePath: match.imageUrl,
      fragranticaUrl: (p.fragranticaUrl.trim().isEmpty &&
              match.fragranticaUrl != null &&
              match.fragranticaUrl!.isNotEmpty)
          ? match.fragranticaUrl
          : null,
    );
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
    return true;
  }

  /// Scans the entire wardrobe for perfumes with missing or dead local photos
  /// (e.g. after JSON migration/reinstall) and auto-fetches official bottle photos!
  Future<BatchPhotoRestoreResult> autoRestoreMissingPhotos({
    void Function(int done, int total, String currentName)? onProgress,
  }) async {
    final missingIndices = <int>[];
    for (int i = 0; i < _perfumes.length; i++) {
      final ok = await PhotoAutoRestorer.hasValidPhoto(_perfumes[i]);
      if (!ok) missingIndices.add(i);
    }

    if (missingIndices.isEmpty) {
      return const BatchPhotoRestoreResult(
        scannedMissing: 0,
        restoredCount: 0,
        stillMissing: [],
      );
    }

    int restored = 0;
    final stillMissing = <Perfume>[];

    for (int step = 0; step < missingIndices.length; step++) {
      final idx = missingIndices[step];
      final p = _perfumes[idx];
      onProgress?.call(step + 1, missingIndices.length, p.name);
      final match = await PhotoAutoRestorer.findBottlePhoto(
        p,
        tavilyApiKey: _tavilyApiKey,
      );
      if (match != null) {
        _perfumes[idx] = p.copyWith(
          imagePath: match.imageUrl,
          fragranticaUrl: (p.fragranticaUrl.trim().isEmpty &&
                  match.fragranticaUrl != null &&
                  match.fragranticaUrl!.isNotEmpty)
              ? match.fragranticaUrl
              : null,
        );
        restored++;
      } else {
        stillMissing.add(p);
      }
    }

    if (restored > 0) {
      notifyListeners();
      await _storage.savePerfumes(_perfumes);
      _scheduleAutoCloudSync();
    }

    return BatchPhotoRestoreResult(
      scannedMissing: missingIndices.length,
      restoredCount: restored,
      stillMissing: stillMissing,
    );
  }

  Future<void> updateFillLevel(String id, double level) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(fillLevel: level.clamp(0.0, 1.0));
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  Future<void> moveWishlistToWardrobe(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(isWishlist: false, fillLevel: 1.0);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  // --- Empties & Decluttered Archive ---
  Future<void> archivePerfume(
    String id, {
    required String status, // 'finished' | 'decluttered'
    bool? wouldRepurchase,
  }) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(
      isArchived: true,
      archiveStatus: status,
      wouldRepurchase: wouldRepurchase,
      clearWouldRepurchase: wouldRepurchase == null,
      inMonthlyTray: false,
      fillLevel: status == 'finished' ? 0.0 : _perfumes[idx].fillLevel,
    );
    _closetShelves = _closetShelves
        .map((s) => s.copyWith(
              placements: s.placements.where((pl) => pl.perfumeId != id).toList(),
            ))
        .toList();
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> restoreFromArchive(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(
      isArchived: false,
      archiveStatus: '',
      clearWouldRepurchase: true,
    );
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    _scheduleAutoCloudSync();
  }

  // --- Monthly Tray, Compliments & Maceration ---
  Future<void> toggleMonthlyTray(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(
      inMonthlyTray: !_perfumes[idx].inMonthlyTray,
    );
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  Future<void> incrementCompliment(String id, {int delta = 1}) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final next = (_perfumes[idx].complimentsCount + delta).clamp(0, 99999);
    _perfumes[idx] = _perfumes[idx].copyWith(complimentsCount: next);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  Future<void> startMaceration(String id, {DateTime? startDate}) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(
      macerationStartDate: startDate ?? DateTime.now(),
    );
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  Future<void> stopMaceration(String id) async {
    final idx = _perfumes.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _perfumes[idx] = _perfumes[idx].copyWith(clearMaceration: true);
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
  }

  // --- Scent of the Day (SOTD) ---
  Future<void> logScentOfTheDay({
    required List<String> perfumeIds,
    String note = '',
    DateTime? date,
    int compliments = 0,
  }) async {
    if (perfumeIds.isEmpty) return;
    final entry = ScentOfTheDayEntry(
      id: _uuid.v4(),
      date: date ?? DateTime.now(),
      perfumeIds: perfumeIds,
      note: note.trim(),
      compliments: compliments.clamp(0, 99),
    );
    _sotdLogs.insert(0, entry);
    _sotdLogs.sort((a, b) => b.date.compareTo(a.date));
    if (compliments > 0) {
      for (final pid in perfumeIds) {
        final idx = _perfumes.indexWhere((p) => p.id == pid);
        if (idx != -1) {
          _perfumes[idx] = _perfumes[idx].copyWith(
            complimentsCount: _perfumes[idx].complimentsCount + compliments,
          );
        }
      }
      await _storage.savePerfumes(_perfumes);
    }
    notifyListeners();
    await _storage.saveSotdLogs(_sotdLogs);
    _scheduleAutoCloudSync();
  }

  List<ScentOfTheDayEntry> sotdLogsForDay(DateTime day) {
    return _sotdLogs
        .where((e) =>
            e.date.year == day.year &&
            e.date.month == day.month &&
            e.date.day == day.day)
        .toList();
  }

  Perfume? get complimentMagnet {
    Perfume? best;
    int maxC = 0;
    for (final p in ownedPerfumes) {
      if (p.complimentsCount > maxC) {
        maxC = p.complimentsCount;
        best = p;
      }
    }
    return best;
  }

  int get totalCompliments =>
      ownedPerfumes.fold(0, (sum, p) => sum + p.complimentsCount);

  Map<String, double> get collectionValueByCurrency {
    final map = <String, double>{};
    for (final p in ownedPerfumes) {
      if (p.price != null && p.price! > 0) {
        map[p.currency] = (map[p.currency] ?? 0) + p.price!;
      }
    }
    return map;
  }

  int get totalBottleMl =>
      ownedPerfumes.fold(0, (sum, p) => sum + (p.bottleSizeMl ?? 0));

  List<Perfume> get forgottenPerfumes {
    final now = DateTime.now();
    final list = ownedPerfumes.where((p) {
      final last = lastWornFor(p.id);
      if (last == null) return true;
      return now.difference(last).inDays >= 21;
    }).toList();
    list.sort((a, b) {
      final la = lastWornFor(a.id);
      final lb = lastWornFor(b.id);
      if (la == null && lb == null) return a.createdAt.compareTo(b.createdAt);
      if (la == null) return -1;
      if (lb == null) return 1;
      return la.compareTo(lb);
    });
    return list;
  }

  /// Note Explorer map: canonical note -> list of owned perfumes containing it
  Map<String, List<Perfume>> get perfumesByNote {
    final map = <String, List<Perfume>>{};
    final canonical = <String, String>{};
    for (final p in ownedPerfumes) {
      final seenInBottle = <String>{};
      for (final raw in p.allNotes) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) continue;
        final key = trimmed.toLowerCase();
        if (!seenInBottle.add(key)) continue;
        final label = canonical.putIfAbsent(key, () => trimmed);
        map.putIfAbsent(label, () => []).add(p);
      }
    }
    final sortedKeys = map.keys.toList()
      ..sort((a, b) {
        final cmp = map[b]!.length.compareTo(map[a]!.length);
        return cmp != 0 ? cmp : a.toLowerCase().compareTo(b.toLowerCase());
      });
    return {for (final k in sortedKeys) k: map[k]!};
  }

  /// Wardrobe Gaps Analyzer: highlights strengths & missing scent profiles
  List<WardrobeGap> analyzeWardrobeGaps() {
    final owned = ownedPerfumes;
    if (owned.isEmpty) return [];
    final gaps = <WardrobeGap>[];

    final freshDay = owned.where((p) =>
        p.seasons.summer >= 0.65 && p.dayScore >= 0.65).length;
    final warmWinter = owned.where((p) =>
        p.seasons.winter >= 0.65 && p.nightScore >= 0.65).length;
    final officeClean = owned.where((p) =>
        p.categoryIds.contains('cat_work') ||
        (p.dayScore >= 0.7 && p.sillage <= 3.6)).length;
    final eveningStatement = owned.where((p) =>
        p.categoryIds.contains('cat_evening') ||
        p.categoryIds.contains('cat_formal') ||
        (p.nightScore >= 0.75 && p.longevity >= 4.0)).length;

    bool hasAccordFamily(List<String> keys) => owned.any((p) => p.accords
        .take(3)
        .any((a) => keys.any((k) => a.name.toLowerCase().contains(k))));

    final hasCitrusFresh = hasAccordFamily(['citrus', 'aquatic', 'marine', 'fresh']);
    final hasGourmandSweet = hasAccordFamily(['vanilla', 'sweet', 'gourmand', 'caramel']);
    final hasFloralRose = hasAccordFamily(['floral', 'rose', 'white floral']);
    final hasWoodyOud = hasAccordFamily(['oud', 'woody', 'amber', 'leather', 'smoky']);

    if (freshDay == 0 || !hasCitrusFresh) {
      gaps.add(const WardrobeGap(
        emoji: '🍋',
        titleEn: 'Missing a Bright Summer / Daytime Freshie',
        titleAr: 'ناقصك عطر صيفي فريش للنهار',
        descEn: 'You have very few crisp citrus or aquatic scents for hot sunny days.',
        descAr: 'خزانتك مفيهاش عطور حمضيات أو مائية منعشة لحر الصيف والنهار.',
        suggestionEn: 'Look for Bergamot, Yuzu, Neroli, Sea Salt, or White Tea notes.',
        suggestionAr: 'دوّري على نوتات البرغموت، اليوزو، النيرولي، ملح البحر، أو الشاي الأبيض.',
      ));
    } else {
      gaps.add(WardrobeGap(
        emoji: '☀️',
        titleEn: 'Strong Daytime & Summer Coverage ($freshDay)',
        titleAr: 'تغطية ممتازة للنهار والصيف ($freshDay)',
        descEn: 'You have plenty of breezy options ready for warm weather.',
        descAr: 'عندك اختيارات منعشة جاهزة للجو الحار والخروجات الصباحية.',
        suggestionEn: 'Try layering your citrus freshies over a soft White Musk base.',
        suggestionAr: 'جربي تعملي لايرنج لعطورك المنعشة فوق قاعدة مسك أبيض ناعم.',
        isStrength: true,
      ));
    }

    if (warmWinter == 0 || !hasGourmandSweet) {
      gaps.add(const WardrobeGap(
        emoji: '🍦',
        titleEn: 'Missing a Cozy Vanilla / Amber Winter Scent',
        titleAr: 'ناقصك عطر شتوي دافي بالفانيليا أو العنبر',
        descEn: 'Cold nights shine with creamy vanilla, tonka, or amber warmth.',
        descAr: 'الليالي الباردة بتحتاج عطور دافية فيها فانيليا أو عنبر أو تونكا.',
        suggestionEn: 'Explore Madagascar Vanilla, Tonka Bean, Amber, or Praline.',
        suggestionAr: 'استكشفي نوتات فانيليا مدغشقر، حبوب التونكا، العنبر، أو البرالين.',
      ));
    } else {
      gaps.add(WardrobeGap(
        emoji: '🔥',
        titleEn: 'Cozy Winter & Sweet Strength ($warmWinter)',
        titleAr: 'قوة مميزة في العطور الشتوية والدافية ($warmWinter)',
        descEn: 'Your cold-weather & warm gourmand lineup is well stocked.',
        descAr: 'مجموعتك غنية جداً بالعطور الدافية المناسبة للشتاء والسهرات.',
        suggestionEn: 'Great base anchors for layering with florals or fruity mists!',
        suggestionAr: 'ممتازين كقاعدة للايرنج مع عطور الورد أو الفواكه!',
        isStrength: true,
      ));
    }

    if (officeClean == 0) {
      gaps.add(const WardrobeGap(
        emoji: '💼',
        titleEn: 'Missing a Clean Work / Everyday Reach',
        titleAr: 'ناقصك عطر نضيف وهادي للشغل',
        descEn: 'No subtle, polished, moderate-sillage daytime bottle stands out yet.',
        descAr: 'مفيش عطر نهاري شيك وهادي مناسب للمكتب والاستخدام اليومي بدون إزعاج.',
        suggestionEn: 'Look for White Musk, Iris, Peony, Bergamot, or Soft Woods.',
        suggestionAr: 'جربي نوتات المسك الأبيض، السوسن، الفاوانيا، أو الأخشاب الناعمة.',
      ));
    }

    if (eveningStatement == 0) {
      gaps.add(const WardrobeGap(
        emoji: '🌙',
        titleEn: 'Missing a Show-Stopping Evening / Event Scent',
        titleAr: 'ناقصك عطر سهرة ومناسبات فواح',
        descEn: 'Add a long-lasting bold signature for weddings and night-outs.',
        descAr: 'ضيفي عطر ثابت وفواح يسيب أثر مميز في الأفراح والسهرات.',
        suggestionEn: 'Try Rose + Oud, Saffron + Amber, or Spiced Vanilla.',
        suggestionAr: 'جربي الورد مع العود، الزعفران مع العنبر، أو الفانيليا المتبّلة.',
      ));
    }

    if (!hasFloralRose) {
      gaps.add(const WardrobeGap(
        emoji: '🌹',
        titleEn: 'Light on Floral & Rose Scents',
        titleAr: 'عطور الورد والزهور قليلة في خزانتك',
        descEn: 'Adding a modern Rose or Jasmine scent unlocks tons of layering combos.',
        descAr: 'إضافة عطر ورد أو ياسمين عصري هتفتحلك عشرات كومبوهات اللايرنج الجديدة.',
        suggestionEn: 'Try Turkish Rose, Peony, Jasmine Sambac, or Orange Blossom.',
        suggestionAr: 'جربي الورد التركي، الفاوانيا، الفل، أو زهر البرتقال.',
      ));
    }

    if (!hasWoodyOud) {
      gaps.add(const WardrobeGap(
        emoji: '🪵',
        titleEn: 'Missing a Woody / Oud Anchor',
        titleAr: 'ناقصك عطر خشبي أو عود للعمق والثبات',
        descEn: 'Woody & Oud scents add luxury depth and boost any sweet perfume.',
        descAr: 'الأخشاب والعود بيدّوا فخامة وثبات رهيب خصوصاً لو اتعملوا لايرنج مع الفانيليا.',
        suggestionEn: 'Try Sandalwood, Cedarwood, Cashmeran, or Smooth Oud.',
        suggestionAr: 'جربي خشب الصندل، خشب الأرز، الكشميران، أو عود ناعم.',
      ));
    }

    return gaps;
  }

  /// Travel Capsule Optimizer: picks 2–3 versatile perfumes that maximize
  /// weather fit + occasion coverage + internal layering synergy!
  List<Perfume> buildTravelCapsule({
    required int days,
    required String weather, // warm | mild | cool
    required List<String> categoryIds,
    int maxBottles = 3,
  }) {
    final pool = ownedPerfumes;
    if (pool.isEmpty) return [];
    final targetCount = maxBottles.clamp(1, pool.length);

    double fitScore(Perfume p, Set<String> uncoveredCats) {
      double s = 0;
      if (weather == 'warm') {
        s += p.seasons.summer * 36 + p.seasons.spring * 14;
      } else if (weather == 'cool') {
        s += p.seasons.winter * 36 + p.seasons.fall * 14;
      } else {
        s += p.seasons.spring * 24 + p.seasons.fall * 24;
      }
      for (final c in uncoveredCats) {
        if (p.categoryIds.contains(c)) s += 26;
      }
      // Bonus for versatility (day + night balance) and good fill level
      s += (p.dayScore + p.nightScore) * 8;
      s += p.fillLevel * 6;
      if (p.isFavorite) s += 5;
      return s;
    }

    final chosen = <Perfume>[];
    final remaining = List<Perfume>.from(pool);
    final uncovered = Set<String>.from(categoryIds);

    while (chosen.length < targetCount && remaining.isNotEmpty) {
      Perfume? best;
      double bestScore = -1e9;
      for (final cand in remaining) {
        double s = fitScore(cand, uncovered);
        // Layering synergy bonus with already-packed bottles!
        if (chosen.isNotEmpty) {
          double avgSyn = 0;
          for (final packed in chosen) {
            final rec = LayeringEngine.evaluatePair(packed, cand);
            avgSyn += rec.compatibilityScore;
          }
          avgSyn /= chosen.length;
          s += (avgSyn - 60) * 0.7;
          // Encourage day/night contrast if bottle #1 leans one way
          final firstLeansNight = chosen.first.nightScore > chosen.first.dayScore + 0.15;
          if (firstLeansNight && cand.dayScore > cand.nightScore) s += 16;
          if (!firstLeansNight && cand.nightScore > cand.dayScore) s += 16;
        }
        if (s > bestScore) {
          bestScore = s;
          best = cand;
        }
      }
      if (best == null) break;
      chosen.add(best);
      remaining.remove(best);
      uncovered.removeAll(best.categoryIds);
    }
    return chosen;
  }

  /// Discovers top layering combos across the whole wardrobe, optionally filtered by occasion/category.
  List<LayeringRecommendation> discoverTopCombosForCategory(
    String? categoryId, {
    int limit = 10,
  }) {
    final all = LayeringEngine.discoverTopPairs(ownedPerfumes, limit: 60);
    if (categoryId == null) return all.take(limit).toList();
    final scored = all.where((rec) {
      return rec.firstSpray.categoryIds.contains(categoryId) ||
          rec.secondSpray.categoryIds.contains(categoryId);
    }).toList();
    // Prioritize pairs where BOTH match the occasion, then by compatibility score
    scored.sort((a, b) {
      final bothA = (a.firstSpray.categoryIds.contains(categoryId) &&
              a.secondSpray.categoryIds.contains(categoryId))
          ? 1
          : 0;
      final bothB = (b.firstSpray.categoryIds.contains(categoryId) &&
              b.secondSpray.categoryIds.contains(categoryId))
          ? 1
          : 0;
      if (bothA != bothB) return bothB.compareTo(bothA);
      return b.compatibilityScore.compareTo(a.compatibilityScore);
    });
    return scored.take(limit).toList();
  }

  Future<void> deleteSotdEntry(String id) async {
    _sotdLogs.removeWhere((e) => e.id == id);
    notifyListeners();
    await _storage.saveSotdLogs(_sotdLogs);
    _scheduleAutoCloudSync();
  }

  int wearCountFor(String perfumeId) {
    return _sotdLogs.where((e) => e.perfumeIds.contains(perfumeId)).length;
  }

  DateTime? lastWornFor(String perfumeId) {
    for (final e in _sotdLogs) {
      if (e.perfumeIds.contains(perfumeId)) return e.date;
    }
    return null;
  }

  // --- Freeform Closet Map (Unlimited Bottles per Shelf + 2D Neighbor GPS) ---
  List<Perfume> get unplacedOwnedPerfumes {
    final placedIds = <String>{};
    for (final s in _closetShelves) {
      for (final pl in s.placements) {
        placedIds.add(pl.perfumeId);
      }
    }
    return ownedPerfumes.where((p) => !placedIds.contains(p.id)).toList();
  }

  Future<ClosetShelf> addClosetShelf(String name) async {
    final trimmed = name.trim().isEmpty
        ? 'Shelf ${_closetShelves.length + 1}'
        : name.trim();
    final shelf = ClosetShelf(
      id: 'shelf_${_uuid.v4().substring(0, 8)}',
      name: trimmed,
      placements: const [],
    );
    _closetShelves.add(shelf);
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
    return shelf;
  }

  Future<void> renameClosetShelf(String shelfId, String newName) async {
    final idx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (idx == -1 || newName.trim().isEmpty) return;
    _closetShelves[idx] = _closetShelves[idx].copyWith(name: newName.trim());
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> setClosetShelfPhoto(String shelfId, String? photoPath) async {
    final idx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (idx == -1) return;
    _closetShelves[idx] = photoPath == null
        ? _closetShelves[idx].copyWith(clearPhoto: true)
        : _closetShelves[idx].copyWith(photoPath: photoPath);
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> setClosetShelfIconScale(String shelfId, double scale) async {
    final idx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (idx == -1) return;
    _closetShelves[idx] = _closetShelves[idx].copyWith(
      iconScale: scale.clamp(0.55, 1.45),
    );
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> deleteClosetShelf(String shelfId) async {
    if (_closetShelves.length <= 1) return;
    _closetShelves.removeWhere((s) => s.id == shelfId);
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> placeOrMovePerfumeOnShelf({
    required String shelfId,
    required String perfumeId,
    required double x,
    required double y,
  }) async {
    final targetIdx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (targetIdx == -1) return;

    // Remove bottle from any existing shelf so every bottle exists in exactly one physical spot
    final cleaned = _closetShelves
        .map((s) => s.copyWith(
              placements: s.placements
                  .where((pl) => pl.perfumeId != perfumeId)
                  .toList(),
            ))
        .toList();

    final target = cleaned[targetIdx];
    final nextPlacements = [
      ...target.placements,
      ClosetPlacement(
        perfumeId: perfumeId,
        x: x.clamp(0.04, 0.96),
        y: y.clamp(0.08, 0.89),
      ),
    ];
    cleaned[targetIdx] = target.copyWith(placements: nextPlacements);
    _closetShelves = cleaned;
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
    _scheduleAutoCloudSync();
  }

  Future<void> removePerfumeFromCloset(String perfumeId) async {
    _closetShelves = _closetShelves
        .map((s) => s.copyWith(
              placements: s.placements
                  .where((pl) => pl.perfumeId != perfumeId)
                  .toList(),
            ))
        .toList();
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
  }

  Future<void> placeAllUnplacedOnShelf(String shelfId) async {
    final idx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (idx == -1) return;
    final missing = unplacedOwnedPerfumes;
    if (missing.isEmpty) return;

    final current = List<ClosetPlacement>.from(_closetShelves[idx].placements);
    final total = current.length + missing.length;
    final cols = math.min(10, math.max(4, math.sqrt(total * 2.0).ceil()));
    final rows = (total / cols).ceil();

    for (int i = 0; i < missing.length; i++) {
      final slot = current.length;
      final r = slot ~/ cols;
      final c = slot % cols;
      final x = cols == 1 ? 0.5 : 0.08 + (c / (cols - 1)) * 0.84;
      final y = rows <= 1 ? 0.56 : 0.16 + (r / (rows - 1)) * 0.68;
      current.add(ClosetPlacement(perfumeId: missing[i].id, x: x, y: y));
    }

    _closetShelves[idx] = _closetShelves[idx].copyWith(placements: current);
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
  }

  Future<void> autoTidyClosetShelf(String shelfId) async {
    final idx = _closetShelves.indexWhere((s) => s.id == shelfId);
    if (idx == -1) return;
    final current = List<ClosetPlacement>.from(_closetShelves[idx].placements);
    final n = current.length;
    if (n <= 1) return;

    // Preserve approximate physical clusters (back-to-front bands, then left-to-right)
    current.sort((a, b) {
      final bandA = (a.y * 4).floor();
      final bandB = (b.y * 4).floor();
      return bandA != bandB ? bandA.compareTo(bandB) : a.x.compareTo(b.x);
    });

    final cols = math.min(10, math.max(3, math.sqrt(n * 2.2).ceil()));
    final rows = (n / cols).ceil();
    final tidied = <ClosetPlacement>[];
    for (int i = 0; i < n; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final rowCount = (r == rows - 1 && n % cols != 0) ? (n % cols) : cols;
      final x = rowCount == 1 ? 0.5 : 0.08 + (c / (rowCount - 1)) * 0.84;
      final y = rows == 1 ? 0.56 : 0.18 + (r / (rows - 1)) * 0.64;
      tidied.add(current[i].copyWith(x: x, y: y));
    }

    _closetShelves[idx] = _closetShelves[idx].copyWith(placements: tidied);
    notifyListeners();
    await _storage.saveClosetShelves(_closetShelves);
  }

  /// Computes live 2D spatial GPS region + closest Left, Right & Front neighbors
  /// for a bottle anywhere on any freeform shelf (even among 40+ perfumes!).
  ClosetLocationInfo? locatePerfumeInCloset(String perfumeId) {
    final perfume = getPerfumeById(perfumeId);
    if (perfume == null) return null;

    for (int sIdx = 0; sIdx < _closetShelves.length; sIdx++) {
      final shelf = _closetShelves[sIdx];
      ClosetPlacement? found;
      for (final pl in shelf.placements) {
        if (pl.perfumeId == perfumeId) {
          found = pl;
          break;
        }
      }
      if (found == null) continue;

      Perfume? leftN;
      double leftDist = double.infinity;
      Perfume? rightN;
      double rightDist = double.infinity;
      Perfume? frontN;
      double frontDist = double.infinity;

      for (final otherPl in shelf.placements) {
        if (otherPl.perfumeId == perfumeId) continue;
        final otherP = getPerfumeById(otherPl.perfumeId);
        if (otherP == null) continue;

        final dx = otherPl.x - found.x;
        final dy = otherPl.y - found.y;
        final dist = math.sqrt(dx * dx + dy * dy);

        // Same rough depth band -> Left / Right neighbor
        if (dy.abs() < 0.20) {
          if (dx < -0.025 && dist < leftDist) {
            leftDist = dist;
            leftN = otherP;
          } else if (dx > 0.025 && dist < rightDist) {
            rightDist = dist;
            rightN = otherP;
          }
        }
        // Directly in front (larger y, close horizontally)
        if (dy > 0.07 && dx.abs() < 0.18 && dist < frontDist) {
          frontDist = dist;
          frontN = otherP;
        }
      }

      return ClosetLocationInfo(
        shelf: shelf,
        shelfIndex: sIdx,
        placement: found,
        perfume: perfume,
        frontNeighbor: frontN,
        leftNeighbor: leftN,
        rightNeighbor: rightN,
      );
    }
    return null;
  }

  // --- #2 Seasonal Closet Swap Planner ---
  static String currentCalendarSeasonKey([DateTime? now]) {
    final m = (now ?? DateTime.now()).month;
    if (m == 12 || m <= 2) return 'winter';
    if (m >= 3 && m <= 5) return 'spring';
    if (m >= 6 && m <= 8) return 'summer';
    return 'fall';
  }

  static double _seasonScoreFor(Perfume p, String seasonKey) {
    switch (seasonKey) {
      case 'winter':
        return p.seasons.winter;
      case 'spring':
        return p.seasons.spring;
      case 'summer':
        return p.seasons.summer;
      case 'fall':
      default:
        return p.seasons.fall;
    }
  }

  SeasonalSwapPlan analyzeSeasonalSwap(String seasonKey) {
    final bringToFront = <ClosetSwapSuggestion>[];
    final moveToBack = <ClosetSwapSuggestion>[];
    int wellPlaced = 0;

    for (final shelf in _closetShelves) {
      for (final pl in shelf.placements) {
        final p = getPerfumeById(pl.perfumeId);
        if (p == null || p.isWishlist || p.isArchived) continue;
        final score = _seasonScoreFor(p, seasonKey);
        if (score >= 0.65 && pl.y < 0.50) {
          bringToFront.add(ClosetSwapSuggestion(
            perfume: p,
            shelf: shelf,
            placement: pl,
            seasonScore: score,
          ));
        } else if (score <= 0.35 && pl.y >= 0.52) {
          moveToBack.add(ClosetSwapSuggestion(
            perfume: p,
            shelf: shelf,
            placement: pl,
            seasonScore: score,
          ));
        } else {
          wellPlaced++;
        }
      }
    }

    bringToFront.sort((a, b) => b.seasonScore.compareTo(a.seasonScore));
    moveToBack.sort((a, b) => a.seasonScore.compareTo(b.seasonScore));

    return SeasonalSwapPlan(
      seasonKey: seasonKey,
      bringToFront: bringToFront,
      moveToBack: moveToBack,
      alreadyWellPlacedCount: wellPlaced,
    );
  }

  /// Shifts a bottle forward (y -> ~0.76) or backward (y -> ~0.22) on its shelf.
  Future<void> applyClosetSwapMove({
    required String perfumeId,
    required bool moveToFront,
  }) async {
    final loc = locatePerfumeInCloset(perfumeId);
    if (loc == null) return;
    final targetY = moveToFront ? 0.76 : 0.22;
    await placeOrMovePerfumeOnShelf(
      shelfId: loc.shelf.id,
      perfumeId: perfumeId,
      x: loc.placement.x,
      y: targetY,
    );
  }

  /// Automatically brings all seasonal stars to the front edge and tucks off-season
  /// bottles into the back depth of their respective shelves in 1 tap.
  Future<int> applyAllSeasonalSwaps(String seasonKey) async {
    final plan = analyzeSeasonalSwap(seasonKey);
    int moved = 0;
    for (int i = 0; i < plan.bringToFront.length; i++) {
      final item = plan.bringToFront[i];
      final y = (0.72 + (i % 3) * 0.05).clamp(0.68, 0.85);
      await placeOrMovePerfumeOnShelf(
        shelfId: item.shelf.id,
        perfumeId: item.perfume.id,
        x: item.placement.x,
        y: y,
      );
      moved++;
    }
    for (int i = 0; i < plan.moveToBack.length; i++) {
      final item = plan.moveToBack[i];
      final y = (0.18 + (i % 3) * 0.05).clamp(0.14, 0.34);
      await placeOrMovePerfumeOnShelf(
        shelfId: item.shelf.id,
        perfumeId: item.perfume.id,
        x: item.placement.x,
        y: y,
      );
      moved++;
    }
    return moved;
  }

  // --- #5 Anti-Redundancy Guard & Perfume Budget Tracker ---
  double get spentThisYearInBudgetCurrency {
    final year = DateTime.now().year;
    double sum = 0;
    for (final p in ownedPerfumes) {
      if (p.price != null &&
          p.price! > 0 &&
          p.currency == _budgetCurrency &&
          p.createdAt.year == year) {
        sum += p.price!;
      }
    }
    return sum;
  }

  double get spentThisMonthInBudgetCurrency {
    final now = DateTime.now();
    double sum = 0;
    for (final p in ownedPerfumes) {
      if (p.price != null &&
          p.price! > 0 &&
          p.currency == _budgetCurrency &&
          p.createdAt.year == now.year &&
          p.createdAt.month == now.month) {
        sum += p.price!;
      }
    }
    return sum;
  }

  double get wishlistTotalInBudgetCurrency {
    double sum = 0;
    for (final p in wishlistPerfumes) {
      if (p.price != null && p.price! > 0 && p.currency == _budgetCurrency) {
        sum += p.price!;
      }
    }
    return sum;
  }

  RedundancyReport analyzeRedundancy(Perfume candidate) {
    final pool =
        ownedPerfumes.where((p) => p.id != candidate.id).toList();
    final matches = LayeringEngine.findSimilarOwned(
      candidate,
      pool,
      limit: 5,
    );
    final maxPct =
        matches.isNotEmpty ? matches.first.similarityPercent : 0;
    final verdict = maxPct >= 70
        ? 'high'
        : maxPct >= 45
            ? 'moderate'
            : 'unique';

    final hasBudget = _yearlyBudget > 0;
    double? remainingAfter;
    if (hasBudget) {
      final candidateCost =
          (candidate.price != null && candidate.currency == _budgetCurrency)
              ? candidate.price!
              : 0.0;
      remainingAfter =
          _yearlyBudget - spentThisYearInBudgetCurrency - candidateCost;
    }

    return RedundancyReport(
      maxOverlapPercent: maxPct,
      verdictLevel: verdict,
      matches: matches,
      budgetConfigured: hasBudget,
      remainingBudgetAfterBuy: remainingAfter,
    );
  }

  // --- #3 Weather-Smart Auto-Pick (Temperature + Humidity + Day/Night!) ---
  List<Perfume> pickWeatherSmartSingles(
    LiveWeatherInfo weather, {
    String? categoryId,
  }) {
    final pool = ownedPerfumes;
    if (pool.isEmpty) return [];

    final scored = pool.map((p) {
      double s = 0;
      if (categoryId != null && p.categoryIds.contains(categoryId)) s += 45;

      // Temperature fit
      if (weather.temperatureC >= 26) {
        s += p.seasons.summer * 36 + p.seasons.spring * 14;
      } else if (weather.temperatureC <= 17) {
        s += p.seasons.winter * 36 + p.seasons.fall * 16;
      } else {
        s += p.seasons.spring * 24 + p.seasons.fall * 24;
      }

      // Day vs Night fit
      s += (weather.isDay ? p.dayScore : p.nightScore) * 18;

      // High heat + high humidity penalty for heavy gourmand/oud/boozy, boost for citrus/fresh/aquatic
      if (weather.temperatureC >= 27 && weather.isHighHumidity) {
        final topAcc = p.accords.take(3).map((a) => a.name.toLowerCase()).toList();
        final isFresh = topAcc.any((a) =>
            a.contains('citrus') ||
            a.contains('aquatic') ||
            a.contains('fresh') ||
            a.contains('aromatic'));
        final isHeavy = topAcc.any((a) =>
            a.contains('oud') ||
            a.contains('gourmand') ||
            a.contains('boozy') ||
            a.contains('sweet') ||
            a.contains('vanilla'));
        if (isFresh) s += 16;
        if (isHeavy) s -= 14;
      }

      if (p.isFavorite) s += 6;
      return MapEntry(p, s);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return scored.map((e) => e.key).toList();
  }

  // --- Sample Data Helpers ---
  Future<void> clearSamplePerfumes() async {
    _perfumes.removeWhere((p) => p.isSample);
    final validIds = _perfumes.map((p) => p.id).toSet();
    _savedCombos.removeWhere(
      (c) => !validIds.contains(c.basePerfumeId) || !validIds.contains(c.topPerfumeId),
    );
    _closetShelves = _closetShelves
        .map((s) => s.copyWith(
              placements: s.placements
                  .where((pl) => validIds.contains(pl.perfumeId))
                  .toList(),
            ))
        .toList();
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    await _storage.saveSavedCombos(_savedCombos);
    await _storage.saveClosetShelves(_closetShelves);
  }

  Future<void> restoreSamplePerfumes() async {
    final existingIds = _perfumes.map((p) => p.id).toSet();
    final samples = SeedData.sampleWardrobe()
        .where((s) => !existingIds.contains(s.id))
        .toList();
    _perfumes.addAll(samples);
    final existingComboIds = _savedCombos.map((c) => c.id).toSet();
    for (final c in SeedData.sampleCombos()) {
      if (existingComboIds.add(c.id)) _savedCombos.add(c);
    }
    final existingLogIds = _sotdLogs.map((l) => l.id).toSet();
    for (final l in SeedData.sampleSotdLogs()) {
      if (existingLogIds.add(l.id)) _sotdLogs.add(l);
    }
    _sotdLogs.sort((a, b) => b.date.compareTo(a.date));
    final placedCount = _closetShelves.fold<int>(0, (s, sh) => s + sh.placements.length);
    if (placedCount == 0) {
      _closetShelves = SeedData.sampleClosetShelves();
      await _storage.saveClosetShelves(_closetShelves);
    }
    notifyListeners();
    await _storage.savePerfumes(_perfumes);
    await _storage.saveSavedCombos(_savedCombos);
    await _storage.saveSotdLogs(_sotdLogs);
  }

  // --- JSON Import & Export ---
  String exportWardrobeJson() {
    return const JsonEncoder.withIndent('  ').convert(exportWardrobePayload());
  }

  Future<int> importWardrobeJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    final List<dynamic> rawPerfumes;
    final List<dynamic> rawCats;
    final List<dynamic> rawCombos;
    final List<dynamic> rawLogs;

    if (decoded is List) {
      rawPerfumes = decoded;
      rawCats = const [];
      rawCombos = const [];
      rawLogs = const [];
    } else if (decoded is Map<String, dynamic>) {
      rawPerfumes = (decoded['perfumes'] as List<dynamic>?) ?? const [];
      rawCats = (decoded['categories'] as List<dynamic>?) ?? const [];
      rawCombos = (decoded['savedCombos'] as List<dynamic>?) ?? const [];
      rawLogs = (decoded['sotdLogs'] as List<dynamic>?) ?? const [];
      final rawShelves = (decoded['closetShelves'] as List<dynamic>?) ?? const [];
      if (rawShelves.isNotEmpty) {
        final importedShelves = rawShelves
            .whereType<Map<String, dynamic>>()
            .map(ClosetShelf.fromJson)
            .toList();
        if (importedShelves.isNotEmpty) {
          _closetShelves = importedShelves;
          await _storage.saveClosetShelves(_closetShelves);
        }
      }
    } else {
      throw Exception('Unsupported JSON structure');
    }

    final existingCatIds = _categories.map((c) => c.id).toSet();
    for (final c in rawCats.whereType<Map<String, dynamic>>()) {
      final cat = PerfumeCategory.fromJson(c);
      if (existingCatIds.add(cat.id)) _categories.add(cat);
    }

    int addedCount = 0;
    final existingKeys = _perfumes
        .map((p) => '${p.brand.toLowerCase()}::${p.name.toLowerCase()}')
        .toSet();
    for (final raw in rawPerfumes.whereType<Map<String, dynamic>>()) {
      final map = Map<String, dynamic>.from(raw);
      if ((map['name']?.toString().trim().isEmpty ?? true)) continue;
      map['id'] = (map['id']?.toString().isNotEmpty ?? false)
          ? map['id']
          : _uuid.v4();
      final perfume = Perfume.fromJson(map).copyWith(isSample: false);
      final key = '${perfume.brand.toLowerCase()}::${perfume.name.toLowerCase()}';
      if (existingKeys.add(key)) {
        _perfumes.insert(0, perfume);
        addedCount++;
      }
    }

    final existingComboIds = _savedCombos.map((c) => c.id).toSet();
    for (final c in rawCombos.whereType<Map<String, dynamic>>()) {
      final combo = SavedCombo.fromJson(c);
      if (existingComboIds.add(combo.id)) _savedCombos.add(combo);
    }

    final existingLogIds = _sotdLogs.map((l) => l.id).toSet();
    for (final l in rawLogs.whereType<Map<String, dynamic>>()) {
      final log = ScentOfTheDayEntry.fromJson(l);
      if (existingLogIds.add(log.id)) _sotdLogs.add(log);
    }
    _sotdLogs.sort((a, b) => b.date.compareTo(a.date));

    notifyListeners();
    await _storage.saveCategories(_categories);
    await _storage.savePerfumes(_perfumes);
    await _storage.saveSavedCombos(_savedCombos);
    await _storage.saveSotdLogs(_sotdLogs);
    return addedCount;
  }

  // --- Categories CRUD ---
  Future<PerfumeCategory> addCategory({
    required String nameEn,
    required String nameAr,
    String descriptionEn = '',
    String descriptionAr = '',
    String iconKey = 'sparkles',
    int colorValue = 0xFFB8924A,
  }) async {
    final cat = PerfumeCategory(
      id: 'cat_${_uuid.v4().substring(0, 8)}',
      nameEn: nameEn.trim(),
      nameAr: nameAr.trim().isEmpty ? nameEn.trim() : nameAr.trim(),
      descriptionEn: descriptionEn.trim(),
      descriptionAr: descriptionAr.trim().isEmpty ? descriptionEn.trim() : descriptionAr.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
    );
    _categories.add(cat);
    notifyListeners();
    await _storage.saveCategories(_categories);
    return cat;
  }

  Future<void> updateCategory(PerfumeCategory updated) async {
    final idx = _categories.indexWhere((c) => c.id == updated.id);
    if (idx == -1) return;
    _categories[idx] = updated;
    notifyListeners();
    await _storage.saveCategories(_categories);
  }

  Future<void> deleteCategory(String id) async {
    _categories.removeWhere((c) => c.id == id);
    _perfumes = _perfumes
        .map((p) => p.copyWith(
              categoryIds: p.categoryIds.where((cid) => cid != id).toList(),
            ))
        .toList();
    if (_selectedCategoryId == id) _selectedCategoryId = null;
    notifyListeners();
    await _storage.saveCategories(_categories);
    await _storage.savePerfumes(_perfumes);
  }

  // --- Layering Engine & Saved Combos ---
  List<LayeringRecommendation> layeringMatchesFor(Perfume perfume) {
    return LayeringEngine.recommendFor(perfume, ownedPerfumes);
  }

  List<LayeringRecommendation> discoverTopCombos() {
    return LayeringEngine.discoverTopPairs(ownedPerfumes);
  }

  List<SimilarityMatch> similarityCheckForWishlist(Perfume candidate) {
    return LayeringEngine.findSimilarOwned(candidate, ownedPerfumes);
  }

  Future<void> saveCombo({
    required String basePerfumeId,
    required String topPerfumeId,
    required double rating,
    String userNote = '',
    String occasion = '',
  }) async {
    final combo = SavedCombo(
      id: _uuid.v4(),
      basePerfumeId: basePerfumeId,
      topPerfumeId: topPerfumeId,
      rating: rating,
      userNote: userNote.trim(),
      occasion: occasion.trim(),
      createdAt: DateTime.now(),
    );
    _savedCombos.insert(0, combo);
    notifyListeners();
    await _storage.saveSavedCombos(_savedCombos);
    _scheduleAutoCloudSync();
  }

  Future<void> updateSavedCombo(SavedCombo updated) async {
    final idx = _savedCombos.indexWhere((c) => c.id == updated.id);
    if (idx == -1) return;
    _savedCombos[idx] = updated;
    notifyListeners();
    await _storage.saveSavedCombos(_savedCombos);
  }

  Future<void> deleteSavedCombo(String id) async {
    _savedCombos.removeWhere((c) => c.id == id);
    notifyListeners();
    await _storage.saveSavedCombos(_savedCombos);
  }

  // --- Pick For Me Today ---
  List<Perfume> pickSingleCandidates({
    required String? categoryId,
    required String weather, // 'warm' | 'mild' | 'cool'
  }) {
    final pool = ownedPerfumes;
    if (pool.isEmpty) return [];
    final scored = pool.map((p) {
      double s = 0;
      if (categoryId != null && p.categoryIds.contains(categoryId)) s += 50;
      if (weather == 'warm') {
        s += p.seasons.summer * 35 + p.seasons.spring * 15;
      } else if (weather == 'cool') {
        s += p.seasons.winter * 35 + p.seasons.fall * 15;
      } else {
        s += p.seasons.spring * 25 + p.seasons.fall * 25;
      }
      if (p.isFavorite) s += 8;
      return MapEntry(p, s);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return scored.map((e) => e.key).toList();
  }

  List<LayeringRecommendation> pickComboCandidates({
    required String? categoryId,
    required String weather,
  }) {
    final allPairs = LayeringEngine.discoverTopPairs(ownedPerfumes, limit: 25);
    if (allPairs.isEmpty) return [];
    final scored = allPairs.map((rec) {
      double s = rec.compatibilityScore.toDouble();
      if (categoryId != null) {
        if (rec.firstSpray.categoryIds.contains(categoryId)) s += 18;
        if (rec.secondSpray.categoryIds.contains(categoryId)) s += 18;
      }
      if (weather == 'warm') {
        s += ((rec.firstSpray.seasons.summer + rec.secondSpray.seasons.summer) / 2) * 20;
      } else if (weather == 'cool') {
        s += ((rec.firstSpray.seasons.winter + rec.secondSpray.seasons.winter) / 2) * 20;
      } else {
        s += ((rec.firstSpray.seasons.spring + rec.secondSpray.seasons.fall) / 2) * 15;
      }
      return MapEntry(rec, s);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return scored.map((e) => e.key).toList();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in widget tree');
    return scope!.notifier!;
  }
}
