import 'package:equatable/equatable.dart';
import 'package:pos/core/sync/domain/entities/sync_result.dart';
import 'package:pos/core/sync/domain/entities/sync_status.dart';
import 'package:pos/shared/domain/entities/failure.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

final class SyncStartedEvent extends SyncEvent {
  final SyncTriggerSource source;
  final bool pull;
  final bool push;
  final bool force;

  const SyncStartedEvent({
    required this.source,
    required this.pull,
    required this.push,
    required this.force,
  });

  @override
  List<Object?> get props => [source, pull, push, force];
}

final class SyncCompletedEvent extends SyncEvent {
  final SyncTriggerSource source;
  final SyncResult result;

  const SyncCompletedEvent({required this.source, required this.result});

  @override
  List<Object?> get props => [source, result];
}

final class SyncFailedEvent extends SyncEvent {
  final SyncTriggerSource source;
  final Failure failure;

  const SyncFailedEvent({required this.source, required this.failure});

  @override
  List<Object?> get props => [source, failure];
}

final class OutletSuspendedEvent extends SyncEvent {
  const OutletSuspendedEvent();
}

final class OutletUnsuspendedEvent extends SyncEvent {
  const OutletUnsuspendedEvent();
}

final class SyncSchedulerStartedEvent extends SyncEvent {
  final Duration nextInterval;

  const SyncSchedulerStartedEvent(this.nextInterval);

  @override
  List<Object?> get props => [nextInterval];
}

final class SyncSchedulerStoppedEvent extends SyncEvent {
  const SyncSchedulerStoppedEvent();
}
