import 'dart:typed_data';

import 'package:pos/core/image_storage/product_image_storage_base.dart';

class ProductImageStorage implements ProductImageStorageBase {
  @override
  Future<void> saveImage(String key, Uint8List bytes) {
    throw UnsupportedError('ProductImageStorage is not supported on this platform.');
  }

  @override
  Future<Uint8List?> getImage(String key) {
    throw UnsupportedError('ProductImageStorage is not supported on this platform.');
  }

  @override
  Future<bool> exists(String key) {
    throw UnsupportedError('ProductImageStorage is not supported on this platform.');
  }

  @override
  Future<void> deleteImage(String key) {
    throw UnsupportedError('ProductImageStorage is not supported on this platform.');
  }

  @override
  Future<void> clearAll() {
    throw UnsupportedError('ProductImageStorage is not supported on this platform.');
  }
}
