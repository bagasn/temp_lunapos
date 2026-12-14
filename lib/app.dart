import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/navigation/app_router.dart';
import 'package:pos/core/theme/app_theme.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/services/language_service.dart';
import 'package:pos/shared/widgets/widgets/app_loading_widget.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class Application extends StatelessWidget {
  const Application({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: locator<LanguageService>(),
      child: const LunaposApp(),
    );
  }
}

class LunaposApp extends StatefulWidget {
  const LunaposApp({super.key});

  @override
  State<LunaposApp> createState() => _LunaposAppState();
}

class _LunaposAppState extends State<LunaposApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(locator<SessionManager>());
  }

  @override
  Widget build(BuildContext mContext) {
    return ToastificationWrapper(
      config: const ToastificationConfig(
        alignment: Alignment.topCenter,
        maxToastLimit: 1,
        animationDuration: Duration(milliseconds: 200),
      ),
      child: MaterialApp.router(
        title: Env.isDev ? 'Luna POS Dev' : 'Luna POS',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
        builder: (context, child) {
          return GlobalLoaderOverlay(
            overlayColor: Colors.black.withValues(alpha: 0.45),
            overlayWidgetBuilder: (progress) =>
                AppLoadingWidget(progress: progress),
            child: child ?? const SizedBox.shrink(),
          );
        },
        locale: mContext.watch<LanguageService>().currentLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: LanguageService.supportedLocales,
        localeResolutionCallback: (locale, supportedLocales) {
          if (locale == null) return LanguageService.localeEN;
          for (final supportedLocale in supportedLocales) {
            if (supportedLocale.languageCode == locale.languageCode &&
                supportedLocale.countryCode == locale.countryCode) {
              return supportedLocale;
            }
          }
          for (final supportedLocale in supportedLocales) {
            if (supportedLocale.languageCode == locale.languageCode &&
                supportedLocale.countryCode == null) {
              return supportedLocale;
            }
          }
          return LanguageService.localeEN;
        },
      ),
    );
  }
}
