import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';

/// Multi-platform offline-first product image widget.
///
/// Lookup priority:
/// 1. In-memory LRU cache ([ProductImageMemoryCache]).
/// 2. Local storage ([ProductImageStorageBase]: native file / Web IndexedDB).
/// 3. Network fallback via [Image.network] (never `cached_network_image`).
/// 4. [errorWidget] or default placeholder icon.
class ProductImage extends StatefulWidget {
  final String productKey;
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;
  final ProductImageStorageBase? storage;

  const ProductImage({
    super.key,
    required this.productKey,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
    this.storage,
  });

  @override
  State<ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<ProductImage> {
  Uint8List? _localBytes;
  bool _isLoadingLocal = false;
  int _requestToken = 0;

  ProductImageStorageBase get _storage =>
      widget.storage ?? locator<ProductImageStorageBase>();

  @override
  void initState() {
    super.initState();
    _loadLocalImage();
  }

  @override
  void didUpdateWidget(covariant ProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productKey != widget.productKey ||
        oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.storage != widget.storage) {
      _loadLocalImage();
    }
  }

  Future<void> _loadLocalImage() async {
    final key = widget.productKey.trim();
    if (key.isEmpty) {
      _localBytes = null;
      _isLoadingLocal = false;
      return;
    }

    final cached = ProductImageMemoryCache.get(key);
    if (cached != null) {
      _localBytes = cached;
      _isLoadingLocal = false;
      return;
    }

    final token = ++_requestToken;
    _localBytes = null;
    _isLoadingLocal = true;

    try {
      final bytes = await _storage.getImage(key);
      if (!mounted || token != _requestToken) return;

      if (bytes != null && bytes.isNotEmpty) {
        ProductImageMemoryCache.put(key, bytes);
      }

      setState(() {
        _localBytes = bytes;
        _isLoadingLocal = false;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _localBytes = null;
        _isLoadingLocal = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildImageContent();
    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: content);
    }
    return content;
  }

  Widget _buildImageContent() {
    final bytes = _localBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildFallbackOrError(),
      );
    }

    if (_isLoadingLocal) {
      return _buildPlaceholder();
    }

    return _buildFallbackOrError();
  }

  Widget _buildFallbackOrError() {
    final url = widget.imageUrl?.trim();
    if (url != null && url.isNotEmpty && _isValidHttpUrl(url)) {
      return Image.network(
        url,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        gaplessPlayback: true,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholder();
        },
        errorBuilder: (_, _, _) => _buildErrorWidget(),
      );
    }
    return _buildErrorWidget();
  }

  Widget _buildPlaceholder() {
    return widget.placeholder ??
        SizedBox(
          width: widget.width,
          height: widget.height,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFFF3F4F6)),
            child: Center(
              child: Icon(
                Icons.image_outlined,
                color: Color(0xFF9CA3AF),
                size: 24,
              ),
            ),
          ),
        );
  }

  Widget _buildErrorWidget() {
    return widget.errorWidget ??
        widget.placeholder ??
        SizedBox(
          width: widget.width,
          height: widget.height,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFFF3F4F6)),
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Color(0xFF9CA3AF),
                size: 24,
              ),
            ),
          ),
        );
  }

  bool _isValidHttpUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
