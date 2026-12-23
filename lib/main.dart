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

class EnglishConnectApp extends StatelessWidget {
  const EnglishConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeColor = context.watch<ThemeManager>().currentTheme;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: DataShared.instance),
        ChangeNotifierProvider.value(value: GameSettingsService.instance),
        ChangeNotifierProvider.value(value: PlayerStatsService.instance),
        ChangeNotifierProvider.value(value: MonetizationService.instance),
      ],
      child: MaterialApp(
        title: 'English Connect',
        onGenerateTitle: (_) => 'English Connect',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: context.localizationDelegates,
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        theme: createThemeFrom(themeColor),
        navigatorKey: GlobalKeys.appRootNavigatorKey,
        navigatorObservers: [GlobalKeys.routeObserver],
        initialRoute: RouteNames.root,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
