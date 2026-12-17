import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/shared/widgets/widgets/pin_keyboard_widget.dart';

void main() {
  Future<void> pumpKeyboard(
    WidgetTester tester, {
    required Size containerSize,
    required ValueChanged<int> onKeyPressed,
    double maxWidth = PinKeyboardWidget.defaultMaxWidth,
    double maxHeight = PinKeyboardWidget.defaultMaxHeight,
    PinPadItem? bottomLeftItem,
    PinPadItem? bottomRightItem,
    bool enabled = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: containerSize.width,
              height: containerSize.height,
              child: PinKeyboardWidget(
                onKeyPressed: onKeyPressed,
                maxWidth: maxWidth,
                maxHeight: maxHeight,
                bottomLeftItem: bottomLeftItem,
                bottomRightItem: bottomRightItem,
                enabled: enabled,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('PinKeyboardWidget', () {
    testWidgets(
      'respects maxWidth & maxHeight and keeps 1:1 pad aspect ratio at maxSizeContent',
      (tester) async {
        await pumpKeyboard(
          tester,
          containerSize: const Size(600, 700),
          onKeyPressed: (_) {},
        );

        final firstCellSize = tester.getSize(find.byType(InkWell).first);
        expect(firstCellSize.width, closeTo(firstCellSize.height, 0.01));

        final sizedBox = tester.getSize(
          find
              .descendant(
                of: find.byType(PinKeyboardWidget),
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(sizedBox.width, lessThanOrEqualTo(360));
        expect(sizedBox.height, lessThanOrEqualTo(480));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'keeps 1:1 pad aspect ratio even with asymmetric maxWidth and maxHeight when space allows',
      (tester) async {
        await pumpKeyboard(
          tester,
          containerSize: const Size(700, 700),
          maxWidth: 500,
          maxHeight: 400,
          onKeyPressed: (_) {},
        );

        final cellSize = tester.getSize(find.byType(InkWell).first);
        expect(cellSize.width, closeTo(cellSize.height, 0.01));
        expect(cellSize.width, closeTo((400 - 3) / 4, 0.01));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'relaxes 1:1 aspect ratio without overflow when constrained by smaller screen bounds',
      (tester) async {
        await pumpKeyboard(
          tester,
          containerSize: const Size(360, 280),
          onKeyPressed: (_) {},
        );

        final cellSize = tester.getSize(find.byType(InkWell).first);
        expect(cellSize.width, greaterThan(cellSize.height));
        expect(tester.takeException(), isNull);

        await pumpKeyboard(
          tester,
          containerSize: const Size(260, 480),
          onKeyPressed: (_) {},
        );

        final narrowCellSize = tester.getSize(find.byType(InkWell).first);
        expect(narrowCellSize.height, greaterThan(narrowCellSize.width));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'emits 0-9 for digit keys and negative value (-1) for default delete icon key',
      (tester) async {
        final pressed = <int>[];
        await pumpKeyboard(
          tester,
          containerSize: const Size(400, 500),
          onKeyPressed: pressed.add,
        );

        expect(find.text('Hapus'), findsNothing);
        expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);

        for (var digit = 0; digit <= 9; digit++) {
          await tester.tap(find.text('$digit'));
        }
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();

        expect(pressed, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, -1]);
      },
    );

    testWidgets('supports custom widget/icon PinPadItem entries', (
      tester,
    ) async {
      final pressed = <int>[];
      await pumpKeyboard(
        tester,
        containerSize: const Size(400, 500),
        onKeyPressed: pressed.add,
        bottomLeftItem: const PinPadItem(
          value: -2,
          child: Icon(Icons.fingerprint, color: Colors.white),
        ),
        bottomRightItem: const PinPadItem(
          value: -1,
          child: Icon(Icons.delete_outline, color: Colors.white),
        ),
      );

      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      expect(pressed, [-2, -1]);
    });

    testWidgets('does not trigger callback when disabled', (tester) async {
      final pressed = <int>[];
      await pumpKeyboard(
        tester,
        containerSize: const Size(400, 500),
        enabled: false,
        onKeyPressed: pressed.add,
      );

      await tester.tap(find.text('1'));
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();

      expect(pressed, isEmpty);
    });
  });
}
