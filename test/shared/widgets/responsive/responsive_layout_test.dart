import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/shared/widgets/responsive/responsive_layout.dart';

void main() {
  Future<void> pumpAtSize(
    WidgetTester tester, {
    required Size size,
    WidgetBuilder? medium,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveLayout(
            compact: (_) => const Text('compact-view'),
            medium: medium,
            expanded: (_) => const Text('expanded-view'),
          ),
        ),
      ),
    );
  }

  group('ResponsiveLayout & AppBreakpoints', () {
    testWidgets('renders compact on phone portrait (390x844)', (tester) async {
      await pumpAtSize(tester, size: const Size(390, 844));

      expect(find.text('compact-view'), findsOneWidget);
      expect(find.text('expanded-view'), findsNothing);
    });

    testWidgets('renders compact on narrow phone landscape (780x390)', (
      tester,
    ) async {
      await pumpAtSize(tester, size: const Size(780, 390));

      expect(find.text('compact-view'), findsOneWidget);
      expect(find.text('expanded-view'), findsNothing);
    });

    testWidgets('renders expanded on wide phone landscape (844x390)', (
      tester,
    ) async {
      await pumpAtSize(tester, size: const Size(844, 390));

      expect(find.text('expanded-view'), findsOneWidget);
      expect(find.text('compact-view'), findsNothing);
    });

    testWidgets(
      'renders compact on tablet portrait (768x1024 & 1024x1366) when medium is omitted',
      (tester) async {
        await pumpAtSize(tester, size: const Size(768, 1024));
        expect(find.text('compact-view'), findsOneWidget);

        await pumpAtSize(tester, size: const Size(1024, 1366));
        expect(find.text('compact-view'), findsOneWidget);
      },
    );

    testWidgets(
      'renders medium on tablet portrait (768x1024) when medium builder is provided',
      (tester) async {
        await pumpAtSize(
          tester,
          size: const Size(768, 1024),
          medium: (_) => const Text('medium-view'),
        );

        expect(find.text('medium-view'), findsOneWidget);
        expect(find.text('compact-view'), findsNothing);
        expect(find.text('expanded-view'), findsNothing);
      },
    );

    testWidgets('renders expanded on tablet landscape (1024x768)', (
      tester,
    ) async {
      await pumpAtSize(tester, size: const Size(1024, 768));

      expect(find.text('expanded-view'), findsOneWidget);
      expect(find.text('compact-view'), findsNothing);
    });

    testWidgets(
      'renders expanded on desktop (1440x900) and switches dynamically on resize',
      (tester) async {
        await pumpAtSize(tester, size: const Size(1440, 900));
        expect(find.text('expanded-view'), findsOneWidget);

        tester.view.physicalSize = const Size(500, 900);
        await tester.pump();
        expect(find.text('compact-view'), findsOneWidget);

        tester.view.physicalSize = const Size(1280, 800);
        await tester.pump();
        expect(find.text('expanded-view'), findsOneWidget);
      },
    );
  });
}
