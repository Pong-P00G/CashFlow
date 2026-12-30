import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/config/firebase_options.dart';
import 'core/language/app_localizations.dart';
import 'core/motion/app_motion.dart';
import 'core/theme/app_theme.dart';
import 'providers/router_provider.dart';
import 'providers/core_providers.dart';
import 'providers/settings_providers.dart';

/// Root app widget that sets up theming, Firebase, and routing.
class CashFlowApp extends ConsumerWidget {
  const CashFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsControllerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppConfig.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      locale: Locale(settings.languageCode),
      supportedLocales: AppLanguage.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MotionScope(
        reduceMotion: settings.reduceMotion,
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: router,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase if configured. Android and iOS can also read the
  // native config files (google-services.json / GoogleService-Info.plist),
  // so try the default app there when no --dart-define values are set.
  bool firebaseReady = false;
  try {
    if (DefaultFirebaseOptions.isConfigured) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
    } else if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      await Firebase.initializeApp();
      firebaseReady = true;
    }
  } catch (e) {
    // Firebase not available on this platform
    firebaseReady = false;
  }

  // Load shared preferences
  final prefs = await SharedPreferences.getInstance();

  // Run the app with provider overrides
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseInitializedProvider.overrideWithValue(firebaseReady),
      ],
      child: const CashFlowApp(),
    ),
  );
}