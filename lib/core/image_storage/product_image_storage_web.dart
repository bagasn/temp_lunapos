import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/shared/utilities/log_util.dart';
import 'package:web/web.dart' as web;

class ProductImageStorage implements ProductImageStorageBase {
  static const String _dbName = 'pos_product_images';
  static const String _storeName = 'images';
  static const int _dbVersion = 1;

  Future<web.IDBDatabase?>? _dbFuture;
  bool _persistRequested = false;

  Future<web.IDBDatabase?> _openDatabase() {
    return _dbFuture ??= _initDatabase();
  }

  Future<web.IDBDatabase?> _initDatabase() async {
    if (!_persistRequested) {
      _persistRequested = true;
      _requestPersistentStorageBestEffort();
    }

    try {
      final openRequest = web.window.indexedDB.open(_dbName, _dbVersion);
      final completer = Completer<web.IDBDatabase?>();

      openRequest.onupgradeneeded = ((web.IDBVersionChangeEvent _) {
        try {
          final db = openRequest.result as web.IDBDatabase;
          if (!db.objectStoreNames.contains(_storeName)) {
            db.createObjectStore(_storeName);
          }
        } catch (error, stackTrace) {
          LogUtil.w(
            'ProductImageStorage(web): onupgradeneeded failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }).toJS;

      openRequest.onsuccess = ((web.Event _) {
        final db = openRequest.result as web.IDBDatabase;
        db.onclose = ((web.Event _) {
          _dbFuture = null;
        }).toJS;
        db.onversionchange = ((web.IDBVersionChangeEvent _) {
          db.close();
          _dbFuture = null;
        }).toJS;
        if (!completer.isCompleted) {
          completer.complete(db);
        }
      }).toJS;

      openRequest.onerror = ((web.Event _) {
        _dbFuture = null;
        LogUtil.w(
          'ProductImageStorage(web): failed to open IndexedDB (${openRequest.error?.message})',
        );
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      }).toJS;

      openRequest.onblocked = ((web.Event _) {
        _dbFuture = null;
        LogUtil.w('ProductImageStorage(web): IndexedDB open blocked');
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      }).toJS;

      return await completer.future;
    } catch (error, stackTrace) {
      _dbFuture = null;
      LogUtil.w(
        'ProductImageStorage(web): IndexedDB unavailable',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  void _requestPersistentStorageBestEffort() {
    try {
      web.window.navigator.storage.persist().toDart.catchError((Object _) {
        return false.toJS;
      });
    } catch (_) {
      // Ignore if navigator.storage.persist is unsupported or rejected.
    }
  }

  Future<T?> _awaitRequest<T>(
    web.IDBRequest request,
    T? Function(JSAny? result) mapper,
  ) {
    final completer = Completer<T?>();
    request.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) {
        try {
          completer.complete(mapper(request.result));
        } catch (error) {
          completer.completeError(error);
        }
      }
    }).toJS;
    request.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError(request.error?.message ?? 'IndexedDB request error'),
        );
      }
    }).toJS;
    return completer.future;
  }

  @override
  Future<void> saveImage(String key, Uint8List bytes) async {
    try {
      final hashed = hashProductImageKey(key);
      final db = await _openDatabase();
      if (db == null) return;

      final tx = db.transaction(_storeName.toJS, 'readwrite');
      final store = tx.objectStore(_storeName);
      final request = store.put(bytes.toJS, hashed.toJS);
      await _awaitRequest<void>(request, (_) {});
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(web): failed to save image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<Uint8List?> getImage(String key) async {
    try {
      final hashed = hashProductImageKey(key);
      final db = await _openDatabase();
      if (db == null) return null;

      final tx = db.transaction(_storeName.toJS, 'readonly');
      final store = tx.objectStore(_storeName);
      final request = store.get(hashed.toJS);
      return await _awaitRequest<Uint8List?>(request, (result) {
        if (result == null || result.isUndefinedOrNull) return null;
        if (result.isA<JSUint8Array>()) {
          final data = (result as JSUint8Array).toDart;
          return data.isEmpty ? null : data;
        }
        if (result.isA<JSArrayBuffer>()) {
          final data = (result as JSArrayBuffer).toDart.asUint8List();
          return data.isEmpty ? null : data;
        }
        return null;
      });
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(web): failed to read image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<bool> exists(String key) async {
    try {
      final hashed = hashProductImageKey(key);
      final db = await _openDatabase();
      if (db == null) return false;

      final tx = db.transaction(_storeName.toJS, 'readonly');
      final store = tx.objectStore(_storeName);
      final request = store.count(hashed.toJS);
      final count = await _awaitRequest<int>(request, (result) {
        if (result == null || result.isUndefinedOrNull) return 0;
        if (result.isA<JSNumber>()) {
          return (result as JSNumber).toDartInt;
        }
        return 0;
      });
      return (count ?? 0) > 0;
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(web): failed to check exists ($key)',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<void> deleteImage(String key) async {
    try {
      final hashed = hashProductImageKey(key);
      final db = await _openDatabase();
      if (db == null) return;

      final tx = db.transaction(_storeName.toJS, 'readwrite');
      final store = tx.objectStore(_storeName);
      final request = store.delete(hashed.toJS);
      await _awaitRequest<void>(request, (_) {});
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(web): failed to delete image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final db = await _openDatabase();
      if (db == null) return;

      final tx = db.transaction(_storeName.toJS, 'readwrite');
      final store = tx.objectStore(_storeName);
      final request = store.clear();
      await _awaitRequest<void>(request, (_) {});
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(web): failed to clear images',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
