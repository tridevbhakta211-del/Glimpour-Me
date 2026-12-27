import 'package:watersort/core/updates/play_in_app_update_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/ui/text_boot_loader.dart';
import 'core/ads/daily_app_open_ad.dart';
import 'glimpour_daily_actions.dart';
import 'package:material_ui/material_ui.dart' hide Colors, ThemeMode, MaterialApp, ThemeData, ScaffoldMessengerState, GlobalMaterialLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:watersort/data/services/hive_service.dart';
import 'package:watersort/l10n/app_localizations.dart';
import 'package:watersort/ui/core/theme/app_theme.dart';
import 'package:watersort/ui/providers.dart';
import 'package:watersort/ui/features/home/views/home_view.dart';
import 'package:watersort/core/ui/trik_watermark.dart';
import 'core/feedback/glimpour_wiring.dart';

import 'package:watersort/core/audio/bgm_player.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DailyAppOpenAd.showIfNeeded();

  final hiveService = HiveService();
  await hiveService.init();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  await glimpourBootstrap();
  BgmPlayer.instance.ensurePlaying();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    PlayInAppUpdateService.instance.checkAndStartFlexibleUpdate();
  });
  runApp(
    ProviderScope(
      overrides: [
        hiveServiceProvider.overrideWithValue(hiveService),
      ],
      child: const WaterSortApp(),
    ),
  );
  Future.microtask(() => GlimPourDailyActions.runFirstOpenDailyAdIfNeeded());
}

class WaterSortApp extends ConsumerStatefulWidget {
  const WaterSortApp({super.key});

  @override
  ConsumerState<WaterSortApp> createState() => _WaterSortAppState();
}

class _WaterSortAppState extends ConsumerState<WaterSortApp> with WidgetsBindingObserver {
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
      BgmPlayer.instance.resumeFromLifecycle();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      BgmPlayer.instance.pauseForLifecycle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final localeCode = ref.watch(
      homeViewModelProvider.select((state) => state.localeCode),
    );

    return MaterialApp(
      builder: (context, child) => TrikWatermark(child: child ?? const SizedBox.shrink()),
      scaffoldMessengerKey: GlimPourDailyActions.messengerKey,
      locale: localeCode != null ? Locale(localeCode) : null,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: TextBootLoader(
            onInit: () async {},
            builder: (_) => const HomeView(),
          ),
      debugShowCheckedModeBanner: false,
    );
  }
}
