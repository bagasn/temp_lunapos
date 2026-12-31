import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Hashes every product image key using SHA-256 into a deterministic
/// 64-character lowercase hex string that is safe across all filesystems
/// (Android, iOS, Windows, macOS, Linux) and Web IndexedDB.
String hashProductImageKey(String rawKey) {
  final normalized = rawKey.trim();
  if (normalized.isEmpty) {
    throw ArgumentError.value(
      rawKey,
      'rawKey',
      'Product image key must not be empty',
    );
  }
  return sha256.convert(utf8.encode(normalized)).toString();
}

/// Platform-agnostic contract for storing product image bytes offline.
abstract class ProductImageStorageBase {
  Future<void> saveImage(String key, Uint8List bytes);

  Future<Uint8List?> getImage(String key);

  Future<bool> exists(String key);

  Future<void> deleteImage(String key);

  Future<void> clearAll();
}

/// Lightweight bounded LRU in-memory cache to avoid redundant disk / IndexedDB
/// reads while scrolling product lists or grids.
class ProductImageMemoryCache {
  ProductImageMemoryCache._();

  static const int maxEntries = 100;
  static final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();

  static Uint8List? get(String rawKey) {
    final hashed = _tryHash(rawKey);
    if (hashed == null) return null;
    final bytes = _cache.remove(hashed);
    if (bytes != null) {
      _cache[hashed] = bytes;
    }
    return bytes;
  }

  static void put(String rawKey, Uint8List bytes) {
    final hashed = _tryHash(rawKey);
    if (hashed == null || bytes.isEmpty) return;
    _cache.remove(hashed);
    _cache[hashed] = bytes;
    while (_cache.length > maxEntries) {
      _cache.remove(_cache.keys.first);
    }
  }

  static void evict(String rawKey) {
    final hashed = _tryHash(rawKey);
    if (hashed == null) return;
    _cache.remove(hashed);
  }

  static void clear() {
    _cache.clear();
  }

  static String? _tryHash(String rawKey) {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) return null;
    return hashProductImageKey(trimmed);
  }
}
