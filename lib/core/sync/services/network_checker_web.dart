import 'package:pos/core/sync/services/network_checker_base.dart';
import 'package:web/web.dart' as web;

class NetworkChecker implements NetworkCheckerBase {
  @override
  Future<bool> hasInternetConnection() async {
    try {
      return web.window.navigator.onLine;
    } catch (_) {
      return false;
    }
  }
}
