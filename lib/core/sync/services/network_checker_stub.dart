import 'package:pos/core/sync/services/network_checker_base.dart';

class NetworkChecker implements NetworkCheckerBase {
  @override
  Future<bool> hasInternetConnection() async => false;
}
