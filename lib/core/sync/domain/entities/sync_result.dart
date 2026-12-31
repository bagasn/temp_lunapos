import 'package:equatable/equatable.dart';

class SyncResult extends Equatable {
  final bool didPull;
  final bool didPush;
  final bool wasFullSync;
  final bool skipped;
  final DateTime? serverTime;
  final Duration duration;
  final int pulledProductCount;
  final int downloadedImageCount;
  final int skippedImageCount;
  final int failedImageCount;
  final int pushedCustomers;
  final int pushedOrders;
  final int pushedOrderLogs;
  final int pushedShiftSessions;
  final int pushedQrisHistories;

  const SyncResult({
    this.didPull = false,
    this.didPush = false,
    this.wasFullSync = false,
    this.skipped = false,
    this.serverTime,
    this.duration = Duration.zero,
    this.pulledProductCount = 0,
    this.downloadedImageCount = 0,
    this.skippedImageCount = 0,
    this.failedImageCount = 0,
    this.pushedCustomers = 0,
    this.pushedOrders = 0,
    this.pushedOrderLogs = 0,
    this.pushedShiftSessions = 0,
    this.pushedQrisHistories = 0,
  });

  factory SyncResult.skipped() => const SyncResult(skipped: true);

  @override
  List<Object?> get props => [
    didPull,
    didPush,
    wasFullSync,
    skipped,
    serverTime,
    duration,
    pulledProductCount,
    downloadedImageCount,
    skippedImageCount,
    failedImageCount,
    pushedCustomers,
    pushedOrders,
    pushedOrderLogs,
    pushedShiftSessions,
    pushedQrisHistories,
  ];
}
