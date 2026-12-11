import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/theme/app_theme.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/widgets/widgets/app_loading_widget.dart';

void main() {
  Widget buildOverlayApp({
    required Locale locale,
    required VoidCallback onBackgroundTap,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        return GlobalLoaderOverlay(
          overlayColor: Colors.black.withValues(alpha: 0.45),
          overlayWidgetBuilder: (progress) =>
              AppLoadingWidget(progress: progress),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              ElevatedButton(
                onPressed: () => context.loaderOverlay.show(),
                child: const Text('show-default'),
              ),
              ElevatedButton(
                onPressed: () =>
                    context.loaderOverlay.show(progress: 'Menyimpan...'),
                child: const Text('show-custom'),
              ),
              ElevatedButton(
                onPressed: onBackgroundTap,
                child: const Text('background-action'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  group('GlobalLoaderOverlay with AppLoadingWidget', () {
    testWidgets('shows localized default message, blocks background taps, and hides cleanly', (
      tester,
    ) async {
      var backgroundTapCount = 0;
      await tester.pumpWidget(
        buildOverlayApp(
          locale: const Locale('id'),
          onBackgroundTap: () => backgroundTapCount++,
        ),
      );
      await tester.pump();

      expect(find.byType(AppLoadingWidget), findsNothing);

      // Show default fullscreen loader overlay.
      await tester.tap(find.text('show-default'));
      await tester.pump();

      expect(find.byType(AppLoadingWidget), findsOneWidget);
      expect(find.text('Mohon Tunggu...'), findsOneWidget);

      // Attempting to tap background button while overlay is active should not trigger it.
      await tester.tap(
        find.text('background-action'),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(backgroundTapCount, 0);

      // Hide loader overlay and confirm background action works again.
      final element = tester.element(find.text('show-default'));
      element.loaderOverlay.hide();
      await tester.pump();

      expect(find.byType(AppLoadingWidget), findsNothing);

      await tester.tap(find.text('background-action'));
      await tester.pump();
      expect(backgroundTapCount, 1);
    });

    testWidgets('renders English fallback and custom progress string', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildOverlayApp(
          locale: const Locale('en'),
          onBackgroundTap: () {},
        ),
      );
      await tester.pump();

      await tester.tap(find.text('show-default'));
      await tester.pump();
      expect(find.text('Please Wait...'), findsOneWidget);

      final element = tester.element(find.text('show-default'));
      element.loaderOverlay.hide();
      await tester.pump();

      await tester.tap(find.text('show-custom'));
      await tester.pump();
      expect(find.text('Menyimpan...'), findsOneWidget);

      element.loaderOverlay.hide();
      await tester.pump();
    });
  });
}
