import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/generated/colors.gen.dart';

/// Represents a single interactive key cell in [PinKeyboardWidget].
///
/// Use non-negative values (`0`–`9`) for numeric digits and negative values
/// (e.g. [PinKeyboardWidget.deleteKeyValue]) for special actions such as delete.
class PinPadItem {
  /// Numeric identifier emitted to [PinKeyboardWidget.onKeyPressed].
  final int value;

  /// Arbitrary widget rendered inside the key cell (e.g. [Text] or [Icon]).
  final Widget child;

  /// Optional accessibility label for screen readers.
  final String? semanticLabel;

  const PinPadItem({
    required this.value,
    required this.child,
    this.semanticLabel,
  });
}

/// A reusable numeric PIN keyboard widget.
///
/// Displays a 4x3 grid of keys (`1`–`9`, optional bottom-left action, `0`, and
/// delete icon) separated by inner divider lines.
///
/// The keyboard caps its size at [maxWidth] and [maxHeight], sizing each pad to
/// a `1:1` aspect ratio when the full max content size fits within the parent's
/// constraints. When constrained by smaller screen bounds, the keyboard adapts
/// to the available space without forcing a `1:1` ratio.
class PinKeyboardWidget extends StatelessWidget {
  /// Default negative key value emitted when the delete/backspace key is tapped.
  static const int deleteKeyValue = -1;

  /// Default maximum width for a 3-column keyboard (pairs with [defaultMaxHeight]
  /// for 1:1 cells).
  static const double defaultMaxWidth = 360;

  /// Default maximum height for a 4-row keyboard (pairs with [defaultMaxWidth]
  /// for 1:1 cells).
  static const double defaultMaxHeight = 480;

  static const double _dividerThickness = 1.0;

  /// Called when a key is pressed with its [PinPadItem.value].
  ///
  /// Digits emit `0`–`9`; delete emits [deleteKeyValue] (`-1`) or any negative
  /// value configured on a custom action [PinPadItem].
  final ValueChanged<int> onKeyPressed;

  /// Maximum allowed width of the keyboard.
  final double maxWidth;

  /// Maximum allowed height of the keyboard.
  final double maxHeight;

  /// Optional action item placed in the bottom-left cell (empty by default).
  final PinPadItem? bottomLeftItem;

  /// Optional custom action item placed in the bottom-right cell.
  /// Defaults to a backspace icon emitting [deleteKeyValue].
  final PinPadItem? bottomRightItem;

  /// Optional full grid override for custom key layouts.
  final List<List<PinPadItem?>>? rows;

  /// Text style used for default numeric digit keys.
  final TextStyle? keyTextStyle;

  /// Color of the inner grid divider lines.
  final Color? dividerColor;

  /// Whether key taps are enabled.
  final bool enabled;

  const PinKeyboardWidget({
    super.key,
    required this.onKeyPressed,
    this.maxWidth = defaultMaxWidth,
    this.maxHeight = defaultMaxHeight,
    this.bottomLeftItem,
    this.bottomRightItem,
    this.rows,
    this.keyTextStyle,
    this.dividerColor,
    this.enabled = true,
  });

  List<List<PinPadItem?>> _buildEffectiveRows(TextStyle textStyle) {
    if (rows != null && rows!.isNotEmpty) {
      return rows!;
    }

    PinPadItem digit(int number) => PinPadItem(
      value: number,
      child: Text('$number', style: textStyle),
    );

    final deleteItem =
        bottomRightItem ??
        PinPadItem(
          value: deleteKeyValue,
          child: Icon(
            Icons.backspace_outlined,
            size: 28,
            color: textStyle.color ?? AppColors.textWhite,
          ),
        );

    return [
      [digit(1), digit(2), digit(3)],
      [digit(4), digit(5), digit(6)],
      [digit(7), digit(8), digit(9)],
      [bottomLeftItem, digit(0), deleteItem],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTextStyle =
        keyTextStyle ??
        AppTextStyles.displayLarge.copyWith(
          fontWeight: FontWeight.w400,
          color: AppColors.textWhite,
        );
    final effectiveDividerColor =
        dividerColor ?? Colors.white.withValues(alpha: 0.15);
    final effectiveRows = _buildEffectiveRows(effectiveTextStyle);

    final rowCount = effectiveRows.length;
    final colCount = effectiveRows.fold<int>(
      0,
      (maxCols, row) => math.max(maxCols, row.length),
    );
    if (rowCount == 0 || colCount == 0) {
      return const SizedBox.shrink();
    }

    final totalHDividers = (rowCount - 1) * _dividerThickness;
    final totalVDividers = (colCount - 1) * _dividerThickness;

    final maxCellWidth = (maxWidth - totalVDividers) / colCount;
    final maxCellHeight = (maxHeight - totalHDividers) / rowCount;
    final maxCellSize = math.max(0.0, math.min(maxCellWidth, maxCellHeight));

    final idealWidth = maxCellSize * colCount + totalVDividers;
    final idealHeight = maxCellSize * rowCount + totalHDividers;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : idealWidth;
        final availableHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : idealHeight;

        final targetWidth = math.min(availableWidth, idealWidth);
        final targetHeight = math.min(availableHeight, idealHeight);

        return Center(
          child: SizedBox(
            width: targetWidth,
            height: targetHeight,
            child: Column(
              children: [
                for (var rowIndex = 0; rowIndex < rowCount; rowIndex++) ...[
                  if (rowIndex > 0)
                    Divider(
                      height: _dividerThickness,
                      thickness: _dividerThickness,
                      color: effectiveDividerColor,
                    ),
                  Expanded(
                    child: Row(
                      children: [
                        for (
                          var colIndex = 0;
                          colIndex < colCount;
                          colIndex++
                        ) ...[
                          if (colIndex > 0)
                            VerticalDivider(
                              width: _dividerThickness,
                              thickness: _dividerThickness,
                              color: effectiveDividerColor,
                            ),
                          Expanded(
                            child: _buildKey(
                              colIndex < effectiveRows[rowIndex].length
                                  ? effectiveRows[rowIndex][colIndex]
                                  : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildKey(PinPadItem? item) {
    if (item == null) return const SizedBox.expand();

    Widget content = Center(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FittedBox(fit: BoxFit.scaleDown, child: item.child),
      ),
    );

    if (item.semanticLabel != null) {
      content = Semantics(
        button: true,
        label: item.semanticLabel,
        child: content,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? () => onKeyPressed(item.value) : null,
        splashColor: Colors.white.withValues(alpha: 0.1),
        highlightColor: Colors.white.withValues(alpha: 0.08),
        child: content,
      ),
    );
  }
}
