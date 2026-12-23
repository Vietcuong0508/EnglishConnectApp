import 'package:easy_localization/easy_localization.dart';
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';

import 'app_route.dart';

GetIt locator = GetIt.instance;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeManager = ThemeManager();
  await Future.wait([
    themeManager.loadThemeFromPrefs(),
    GameSettingsService.instance.load(),
    PlayerStatsService.instance.load(),
    MonetizationService.instance.load(),
    EasyLocalization.ensureInitialized(),
  ]);
  ServiceLocator.instance.registerDependencies();

  // Start looping background music if enabled (Web browsers defer until first tap).
  BackgroundMusicService.instance.syncWithSettings();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('vi')],
      path: 'assets/locales',
      fallbackLocale: const Locale('en'),
      child: ChangeNotifierProvider.value(
        value: themeManager,
        child: const EnglishConnectApp(),
      ),
    ),
  );
}

class EnglishConnectApp extends StatefulWidget {
  const EnglishConnectApp({super.key});

  @override
  State<EnglishConnectApp> createState() => _EnglishConnectAppState();
}

class _EnglishConnectAppState extends State<EnglishConnectApp>
    with WidgetsBindingObserver {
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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      BackgroundMusicService.instance.setAppPaused(true);
    } else if (state == AppLifecycleState.resumed) {
      BackgroundMusicService.instance.setAppPaused(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = context.watch<ThemeManager>().currentTheme;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: DataShared.instance),
        ChangeNotifierProvider.value(value: GameSettingsService.instance),
        ChangeNotifierProvider.value(value: PlayerStatsService.instance),
        ChangeNotifierProvider.value(value: MonetizationService.instance),
        ChangeNotifierProvider.value(value: BackgroundMusicService.instance),
      ],
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          // Unlocks WebAudio BGM seamlessly on the user's very first interaction.
          BackgroundMusicService.instance.ensurePlayingOnUserInteraction();
        },
        child: Consumer<GameSettingsService>(
          builder: (context, settings, _) {
            return MaterialApp(
              title: 'English Connect',
              onGenerateTitle: (_) => 'English Connect',
              debugShowCheckedModeBanner: false,
              localizationsDelegates: context.localizationDelegates,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              theme: createThemeFrom(
                themeColor,
                liquidGlass: settings.liquidGlassEnabled,
              ),
              navigatorKey: GlobalKeys.appRootNavigatorKey,
              navigatorObservers: [GlobalKeys.routeObserver],
              initialRoute: RouteNames.root,
              onGenerateInitialRoutes: AppRouter.onGenerateInitialRoutes,
              onGenerateRoute: AppRouter.onGenerateRoute,
            );
          },
        ),
      ),
    );
  }
}
