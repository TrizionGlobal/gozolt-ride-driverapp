import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/l10n/app_localizations.dart';

import 'core/routing/app_router.dart';
import 'core/services/app_version_service.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';

class GozoltDriverApp extends ConsumerStatefulWidget {
  const GozoltDriverApp({super.key});

  @override
  ConsumerState<GozoltDriverApp> createState() => _GozoltDriverAppState();
}

class _GozoltDriverAppState extends ConsumerState<GozoltDriverApp>
    with WidgetsBindingObserver {
  DateTime? _lastVersionCheckAt;
  bool _isCheckingVersion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAppVersionOnResume();
    }
  }

  Future<void> _checkAppVersionOnResume() async {
    if (_isCheckingVersion || !mounted) return;
    final now = DateTime.now();
    if (_lastVersionCheckAt != null &&
        now.difference(_lastVersionCheckAt!) < const Duration(seconds: 60)) {
      return;
    }

    final router = ref.read(routerProvider);
    final currentLocation = router.routeInformationProvider.value.uri.path;
    if (currentLocation == '/splash' || currentLocation == '/force-update') {
      return;
    }

    _isCheckingVersion = true;
    _lastVersionCheckAt = now;
    try {
      final versionService = ref.read(appVersionServiceProvider);
      final config = await versionService.fetchAppVersionConfig();
      if (config == null || !mounted) return;

      if (await versionService.isUpdateRequired(config.minimumVersion)) {
        router.go('/force-update', extra: {
          'iosStoreUrl': config.iosStoreUrl,
          'androidStoreUrl': config.androidStoreUrl,
        });
        return;
      }
    } finally {
      _isCheckingVersion = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return RootRestorationScope(
      restorationId: 'root',
      child: MaterialApp.router(
        title: 'Gozolt Driver',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          final isDark = themeMode == ThemeMode.dark || 
            (themeMode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
        final iconBrightness = isDark ? Brightness.light : Brightness.dark;
        
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            statusBarIconBrightness: iconBrightness,
            systemNavigationBarIconBrightness: iconBrightness,
          ),
          child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
