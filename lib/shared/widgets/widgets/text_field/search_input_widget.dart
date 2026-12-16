import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';

class SearchInputWidget extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSearch;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final Duration debounceDuration;
  final String? hintText;
  final TextStyle? hintStyle;
  final TextStyle? style;
  final double height;
  final Color backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final BoxBorder? border;
  final EdgeInsetsGeometry? contentPadding;
  final Widget? prefixIcon;
  final Widget? clearIcon;
  final bool showClearButton;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;

  const SearchInputWidget({
    super.key,
    this.controller,
    this.focusNode,
    this.onSearch,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.debounceDuration = const Duration(milliseconds: 350),
    this.hintText,
    this.hintStyle,
    this.style,
    this.height = 46,
    this.backgroundColor = AppColors.charcoal100,
    this.borderRadius,
    this.border,
    this.contentPadding,
    this.prefixIcon,
    this.clearIcon,
    this.showClearButton = true,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.search,
    this.inputFormatters,
  });

  @override
  State<SearchInputWidget> createState() => _SearchInputWidgetState();
}

class _SearchInputWidgetState extends State<SearchInputWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late bool _ownsController;
  late bool _ownsFocusNode;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
  }

  @override
  void didUpdateWidget(covariant SearchInputWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? TextEditingController();
    }

    if (oldWidget.focusNode != widget.focusNode) {
      if (_ownsFocusNode) {
        _focusNode.dispose();
      }
      _ownsFocusNode = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_ownsController) {
      _controller.dispose();
    }
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onTextChanged(String query) {
    widget.onChanged?.call(query);
    _debounce?.cancel();

    if (widget.onSearch == null) return;

    if (widget.debounceDuration <= Duration.zero) {
      widget.onSearch!(query);
      return;
    }

    _debounce = Timer(widget.debounceDuration, () {
      if (!mounted) return;
      widget.onSearch?.call(query);
    });
  }

  void _onSubmitted(String query) {
    _debounce?.cancel();
    widget.onSubmitted?.call(query);
    widget.onSearch?.call(query);
  }

  void _onClear() {
    _debounce?.cancel();
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
    widget.onSearch?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveHintText =
        widget.hintText ?? AppLocalizations.of(context)?.txt_inputKeyword;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
        border: widget.border,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (widget.prefixIcon != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: _buildIcon(widget.prefixIcon!),
            ),
          ],
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onChanged: _onTextChanged,
              onSubmitted: _onSubmitted,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              autofocus: widget.autofocus,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              inputFormatters: widget.inputFormatters,
              style: widget.style,
              maxLines: 1,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: effectiveHintText,
                hintStyle: TextTheme.of(
                  context,
                ).bodyLarge?.copyWith(color: AppColors.charcoal500),
              ),
            ),
          ),
          if (widget.showClearButton)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) {
                if (!widget.enabled || widget.readOnly || value.text.isEmpty) {
                  return const SizedBox.shrink();
                }

                return IconButton(
                  onPressed: _onClear,
                  style: IconButton.styleFrom(
                    shape: const RoundedRectangleBorder(),
                  ),
                  icon:
                      widget.clearIcon ??
                      const Icon(Icons.close, color: AppColors.charcoal700),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildIcon(Widget icon) {
    return IconTheme(
      data: IconThemeData(size: 24, color: AppColors.charcoal800),
      child: icon,
    );
  }
}
