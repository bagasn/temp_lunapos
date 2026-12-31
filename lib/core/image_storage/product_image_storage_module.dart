import 'package:injectable/injectable.dart';
import 'package:pos/core/image_storage/product_image_storage.dart';

@module
abstract class ProductImageStorageModule {
  @lazySingleton
  ProductImageStorageBase get productImageStorage => ProductImageStorage();
}
