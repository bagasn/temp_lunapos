import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/shared/utilities/log_util.dart';

class ProductImageStorage implements ProductImageStorageBase {
  static const String _folderName = 'product_images';

  final Future<Directory> Function() _baseDirectoryProvider;
  Future<Directory>? _dirFuture;

  ProductImageStorage({Future<Directory> Function()? baseDirectoryProvider})
    : _baseDirectoryProvider =
          baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  Future<Directory> _ensureDirectory() {
    return _dirFuture ??= () async {
      final baseDir = await _baseDirectoryProvider();
      final targetDir = Directory(p.join(baseDir.path, _folderName));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      return targetDir;
    }();
  }

  Future<File> _resolveFile(String key) async {
    final hashed = hashProductImageKey(key);
    final dir = await _ensureDirectory();
    return File(p.join(dir.path, '$hashed.img'));
  }

  @override
  Future<void> saveImage(String key, Uint8List bytes) async {
    try {
      final file = await _resolveFile(key);
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsBytes(bytes, flush: true);
    } catch (error, stackTrace) {
      LogUtil.e(
        'ProductImageStorage(native): failed to save image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<Uint8List?> getImage(String key) async {
    try {
      final file = await _resolveFile(key);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(native): failed to read image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<bool> exists(String key) async {
    try {
      final file = await _resolveFile(key);
      return await file.exists();
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(native): failed to check exists ($key)',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<void> deleteImage(String key) async {
    try {
      final file = await _resolveFile(key);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(native): failed to delete image ($key)',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final dir = await _ensureDirectory();
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File && entity.path.endsWith('.img')) {
            await entity.delete();
          }
        }
      }
    } catch (error, stackTrace) {
      LogUtil.w(
        'ProductImageStorage(native): failed to clear images',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
