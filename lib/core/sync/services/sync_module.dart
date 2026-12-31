import 'package:injectable/injectable.dart';
import 'package:pos/core/sync/services/network_checker.dart';

@module
abstract class SyncModule {
  @lazySingleton
  NetworkCheckerBase get networkChecker => NetworkChecker();
}
