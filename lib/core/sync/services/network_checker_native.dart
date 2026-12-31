import 'dart:async';
import 'dart:io';

import 'package:pos/core/sync/services/network_checker_base.dart';

class NetworkChecker implements NetworkCheckerBase {
  static const Duration _timeout = Duration(seconds: 2);
  static const List<String> _lookupHosts = [
    'google.com',
    'cloudflare.com',
  ];

  @override
  Future<bool> hasInternetConnection() async {
    for (final host in _lookupHosts) {
      try {
        final result = await InternetAddress.lookup(host).timeout(_timeout);
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          return true;
        }
      } on SocketException {
        continue;
      } on TimeoutException {
        continue;
      } catch (_) {
        continue;
      }
    }
    return false;
  }
}
