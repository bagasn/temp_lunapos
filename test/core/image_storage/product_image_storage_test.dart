import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/core/image_storage/product_image_storage_native.dart';
import 'package:pos/core/image_storage/product_image_sync_service.dart';
import 'package:pos/shared/widgets/widgets/product_image.dart';

/// Valid 1x1 transparent PNG bytes.
final Uint8List _samplePngBytes = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  ),
);

class _FakeImageHttpAdapter implements HttpClientAdapter {
  final Map<String, Uint8List> responses;
  final Set<String> failingUrls;
  final List<String> requestedUrls = [];

  _FakeImageHttpAdapter({
    this.responses = const {},
    this.failingUrls = const {},
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();
    requestedUrls.add(url);

    if (failingUrls.contains(url)) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: options, statusCode: 404),
      );
    }

    final bytes = responses[url];
    if (bytes == null) {
      return ResponseBody.fromBytes(const [], 404);
    }
    return ResponseBody.fromBytes(bytes, 200);
  }

  @override
  void close({bool force = false}) {}
}

class _InMemoryImageStorage implements ProductImageStorageBase {
  final Map<String, Uint8List> _store = {};

  @override
  Future<void> saveImage(String key, Uint8List bytes) async {
    _store[hashProductImageKey(key)] = bytes;
  }

  @override
  Future<Uint8List?> getImage(String key) async {
    return _store[hashProductImageKey(key)];
  }

  @override
  Future<bool> exists(String key) async {
    return _store.containsKey(hashProductImageKey(key));
  }

  @override
  Future<void> deleteImage(String key) async {
    _store.remove(hashProductImageKey(key));
  }

  @override
  Future<void> clearAll() async {
    _store.clear();
  }
}

void main() {
  setUpAll(() {
    if (!locator.isRegistered<Logger>()) {
      locator.registerSingleton<Logger>(Logger(level: Level.off));
    }
  });

  setUp(() {
    ProductImageMemoryCache.clear();
  });

  group('hashProductImageKey', () {
    test('always produces deterministic 64-char lowercase SHA-256 hex', () {
      final h1 = hashProductImageKey('prod-123');
      final h2 = hashProductImageKey('  prod-123  ');
      final unsafe = hashProductImageKey('../a/b\\c?x:y*z');

      expect(h1, equals(h2));
      expect(h1.length, 64);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(h1), isTrue);
      expect(unsafe.length, 64);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(unsafe), isTrue);
      expect(unsafe, isNot(equals(h1)));
    });

    test('throws ArgumentError on empty or blank key', () {
      expect(() => hashProductImageKey(''), throwsArgumentError);
      expect(() => hashProductImageKey('   '), throwsArgumentError);
    });
  });

  group('ProductImageStorage (Native)', () {
    late Directory tempDir;
    late ProductImageStorage storage;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('luna_img_storage_test_');
      storage = ProductImageStorage(
        baseDirectoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saves with hashed filename, reads, checks exists, deletes, and clears', () async {
      const key = 'product/with:unsafe?chars..1';
      final expectedHash = hashProductImageKey(key);

      expect(await storage.exists(key), isFalse);
      expect(await storage.getImage(key), isNull);

      await storage.saveImage(key, _samplePngBytes);

      final expectedFile = File(
        p.join(tempDir.path, 'product_images', '$expectedHash.img'),
      );
      expect(await expectedFile.exists(), isTrue);
      expect(await storage.exists(key), isTrue);
      expect(await storage.getImage(key), equals(_samplePngBytes));

      await storage.deleteImage(key);
      expect(await storage.exists(key), isFalse);

      await storage.saveImage('p1', _samplePngBytes);
      await storage.saveImage('p2', _samplePngBytes);
      await storage.clearAll();
      expect(await storage.exists('p1'), isFalse);
      expect(await storage.exists('p2'), isFalse);
    });
  });

  group('ProductImageSyncService', () {
    test('downloads in batches, skips existing, isolates failures, and deletes removed', () async {
      final storage = _InMemoryImageStorage();
      await storage.saveImage('p-existing', _samplePngBytes);
      await storage.saveImage('p-deleted', _samplePngBytes);

      final adapter = _FakeImageHttpAdapter(
        responses: {
          'https://cdn.example.com/p1.png': _samplePngBytes,
          'https://cdn.example.com/p2.png': _samplePngBytes,
          'https://cdn.example.com/existing.png': _samplePngBytes,
        },
        failingUrls: {'https://cdn.example.com/broken.png'},
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final syncService = ProductImageSyncService(storage, dio);

      final summary = await syncService.syncProductImages(
        activeProductImages: {
          'p-1': 'https://cdn.example.com/p1.png',
          'p-2': 'https://cdn.example.com/p2.png',
          'p-existing': 'https://cdn.example.com/existing.png',
          'p-broken': 'https://cdn.example.com/broken.png',
        },
        deletedProductIds: const ['p-deleted'],
        forceRefresh: false,
        concurrency: 2,
      );

      expect(summary.downloaded, 2);
      expect(summary.skipped, 1);
      expect(summary.failed, 1);
      expect(summary.deleted, 1);
      expect(await storage.exists('p-1'), isTrue);
      expect(await storage.exists('p-2'), isTrue);
      expect(await storage.exists('p-deleted'), isFalse);
      expect(
        adapter.requestedUrls,
        isNot(contains('https://cdn.example.com/existing.png')),
      );

      // Force refresh re-downloads existing image
      final refreshSummary = await syncService.syncProductImages(
        activeProductImages: {
          'p-existing': 'https://cdn.example.com/existing.png',
        },
        forceRefresh: true,
      );
      expect(refreshSummary.downloaded, 1);
      expect(refreshSummary.skipped, 0);
    });
  });

  group('ProductImage widget', () {
    testWidgets('renders local image from storage and caches in memory', (tester) async {
      final storage = _InMemoryImageStorage();
      await storage.saveImage('prod-ui-1', _samplePngBytes);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductImage(
              productKey: 'prod-ui-1',
              storage: storage,
              width: 48,
              height: 48,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(ProductImageMemoryCache.get('prod-ui-1'), isNotNull);
    });

    testWidgets('renders errorWidget when offline with no local image or url', (tester) async {
      final storage = _InMemoryImageStorage();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductImage(
              productKey: 'prod-missing',
              storage: storage,
              errorWidget: const Icon(Icons.storefront, key: Key('custom-err')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom-err')), findsOneWidget);
    });
  });
}
