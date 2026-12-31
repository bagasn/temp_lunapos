export 'product_image_storage_base.dart';
export 'product_image_storage_stub.dart'
    if (dart.library.ffi) 'product_image_storage_native.dart'
    if (dart.library.js_interop) 'product_image_storage_web.dart';
