import 'package:flutter/material.dart';

class AppBreakpoints {
  AppBreakpoints._();

  /// Compact width threshold (phone portrait).
  static const double compact = 600;

  /// Expanded width threshold (tablet landscape / desktop).
  static const double expanded = 840;

  /// Minimum height required for multi-pane expanded layout.
  // static const double minExpandedHeight = 500;

  /// Returns true when the available window space fits an expanded (multi-pane)
  /// layout: wide enough, landscape-oriented, and tall enough to avoid cramping.
  static bool isExpandedLayout(BoxConstraints constraints) {
    return constraints.maxWidth >= expanded &&
        constraints.maxWidth > constraints.maxHeight;
  }

  /// Returns true when the available window space is medium-sized (e.g. tablet
  /// portrait or foldable) and does not qualify for expanded layout.
  static bool isMediumLayout(BoxConstraints constraints) {
    return !isExpandedLayout(constraints) && constraints.maxWidth >= compact;
  }

  /// Size-based helper matching [isExpandedLayout].
  static bool isExpandedSize(Size size) {
    return size.width >= expanded && size.width > size.height;
  }
}

/// Switches between [compact], optional [medium], and [expanded] layouts based
/// on the available constraints from [LayoutBuilder].
class ResponsiveLayout extends StatelessWidget {
  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder expanded;

  const ResponsiveLayout({
    super.key,
    required this.compact,
    this.medium,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (AppBreakpoints.isExpandedLayout(constraints)) {
          return expanded(context);
        }
        if (medium != null && AppBreakpoints.isMediumLayout(constraints)) {
          return medium!(context);
        }
        return compact(context);
      },
    );
  }
}
