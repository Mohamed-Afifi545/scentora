import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SillageApp());
}

class SillageApp extends StatefulWidget {
  const SillageApp({super.key});

  @override
  State<SillageApp> createState() => _SillageAppState();
}

class _SillageAppState extends State<SillageApp> {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    _appState.init();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: _appState,
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          final isArabic = _appState.isArabic;
          return MaterialApp(
            title: 'Scentora — Perfume Wardrobe',
            debugShowCheckedModeBanner: false,
            locale: isArabic ? const Locale('ar') : const Locale('en'),
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light(isArabic),
            darkTheme: AppTheme.dark(isArabic),
            themeMode: _appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: _appState.isLoading
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : const HomeShell(),
          );
        },
      ),
    );
  }
}
