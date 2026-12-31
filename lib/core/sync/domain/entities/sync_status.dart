import 'package:equatable/equatable.dart';
import 'package:pos/shared/domain/entities/failure.dart';

enum SyncTriggerSource { auto, manual, boot, selectOutlet }

enum SyncPhase {
  idle,
  checkingGuards,
  pulling,
  downloadingImages,
  pushing,
  success,
  failed,
}

class SyncStatus extends Equatable {
  final bool isSyncing;
  final SyncPhase phase;
  final SyncTriggerSource? source;
  final bool isOutletSuspended;
  final DateTime? lastSyncTime;
  final Failure? lastError;

  const SyncStatus({
    this.isSyncing = false,
    this.phase = SyncPhase.idle,
    this.source,
    this.isOutletSuspended = false,
    this.lastSyncTime,
    this.lastError,
  });

  static const _sentinel = Object();

  SyncStatus copyWith({
    bool? isSyncing,
    SyncPhase? phase,
    Object? source = _sentinel,
    bool? isOutletSuspended,
    Object? lastSyncTime = _sentinel,
    Object? lastError = _sentinel,
  }) {
    return SyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      phase: phase ?? this.phase,
      source: identical(source, _sentinel)
          ? this.source
          : source as SyncTriggerSource?,
      isOutletSuspended: isOutletSuspended ?? this.isOutletSuspended,
      lastSyncTime: identical(lastSyncTime, _sentinel)
          ? this.lastSyncTime
          : lastSyncTime as DateTime?,
      lastError: identical(lastError, _sentinel)
          ? this.lastError
          : lastError as Failure?,
    );
  }

  @override
  List<Object?> get props => [
    isSyncing,
    phase,
    source,
    isOutletSuspended,
    lastSyncTime,
    lastError,
  ];
}
