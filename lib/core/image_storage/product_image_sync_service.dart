import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/shared/utilities/log_util.dart';

class ProductImageSyncSummary extends Equatable {
  final int downloaded;
  final int skipped;
  final int failed;
  final int deleted;

  const ProductImageSyncSummary({
    this.downloaded = 0,
    this.skipped = 0,
    this.failed = 0,
    this.deleted = 0,
  });

  @override
  List<Object?> get props => [downloaded, skipped, failed, deleted];
}

@lazySingleton
class ProductImageSyncService {
  static const int defaultConcurrency = 4;

  final ProductImageStorageBase _storage;
  final Dio _dio;

  ProductImageSyncService(
    this._storage,
    @Named('basicDio') this._dio,
  );

  /// Downloads and stores product images in small concurrent batches.
  ///
  /// Keys are product identifiers (automatically SHA-256 hashed by
  /// [ProductImageStorageBase]). Individual failures (timeout, 404, CORS on
  /// Web) are logged and skipped without failing the overall sync.
  Future<ProductImageSyncSummary> syncProductImages({
    required Map<String, String> activeProductImages,
    List<String> deletedProductIds = const [],
    bool forceRefresh = false,
    int concurrency = defaultConcurrency,
  }) async {
    int downloaded = 0;
    int skipped = 0;
    int failed = 0;
    int deleted = 0;

    // 1. Clean up local images for deleted products.
    for (final productId in deletedProductIds) {
      if (productId.trim().isEmpty) continue;
      try {
        if (await _storage.exists(productId)) {
          await _storage.deleteImage(productId);
          ProductImageMemoryCache.evict(productId);
          deleted++;
        }
      } catch (error, stackTrace) {
        LogUtil.w(
          'ProductImageSyncService: failed to delete image for $productId',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    // 2. Filter valid active entries.
    final entries = activeProductImages.entries
        .where((e) => e.key.trim().isNotEmpty && e.value.trim().isNotEmpty)
        .toList();

    if (entries.isEmpty) {
      return ProductImageSyncSummary(deleted: deleted);
    }

    final batchSize = concurrency < 1 ? 1 : concurrency;

    for (var i = 0; i < entries.length; i += batchSize) {
      final end = (i + batchSize < entries.length) ? i + batchSize : entries.length;
      final batch = entries.sublist(i, end);

      final results = await Future.wait(
        batch.map(
          (entry) => _downloadSingle(
            key: entry.key,
            url: entry.value.trim(),
            forceRefresh: forceRefresh,
          ),
        ),
      );

      for (final status in results) {
        switch (status) {
          case _ImageDownloadOutcome.downloaded:
            downloaded++;
          case _ImageDownloadOutcome.skipped:
            skipped++;
          case _ImageDownloadOutcome.failed:
            failed++;
        }
      }
    }

    return ProductImageSyncSummary(
      downloaded: downloaded,
      skipped: skipped,
      failed: failed,
      deleted: deleted,
    );
  }

  Future<void> deleteProductImage(String productId) async {
    if (productId.trim().isEmpty) return;
    await _storage.deleteImage(productId);
    ProductImageMemoryCache.evict(productId);
  }

  Future<void> clearAllImages() async {
    await _storage.clearAll();
    ProductImageMemoryCache.clear();
  }

  Future<_ImageDownloadOutcome> _downloadSingle({
    required String key,
    required String url,
    required bool forceRefresh,
  }) async {
    try {
      if (!forceRefresh && await _storage.exists(key)) {
        return _ImageDownloadOutcome.skipped;
      }

      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 20),
        ),
      );

      final rawBytes = response.data;
      if (rawBytes == null || rawBytes.isEmpty) {
        LogUtil.w('ProductImageSyncService: empty image response for $key');
        return _ImageDownloadOutcome.failed;
      }

      final bytes = Uint8List.fromList(rawBytes);
      await _storage.saveImage(key, bytes);
      ProductImageMemoryCache.evict(key);
      return _ImageDownloadOutcome.downloaded;
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageSyncService: failed to download image ($key) from $url',
        error: error,
        stackTrace: stackTrace,
      );
      return _ImageDownloadOutcome.failed;
    }
  }
}

enum _ImageDownloadOutcome { downloaded, skipped, failed }
