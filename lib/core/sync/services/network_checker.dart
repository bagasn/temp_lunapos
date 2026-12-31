export 'network_checker_base.dart';
export 'network_checker_stub.dart'
    if (dart.library.ffi) 'network_checker_native.dart'
    if (dart.library.js_interop) 'network_checker_web.dart';
