import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/shared/utilities/log_util.dart';

/// Timer-based background auto-sync scheduler (Server Mode).
///
/// Uses a recursive one-shot [Timer] (never `Timer.periodic`) so the next
/// countdown ALWAYS starts only AFTER the current sync execution finishes.
///
/// Intervals (matching legacy behavior):
/// - Normal (`consecutiveFailures == 0` or `>= 10`): **3 minutes**.
/// - Transient retry (`1 <= consecutiveFailures < 10`): **30 seconds**.
@singleton
class AutoSyncService {
  static const Duration defaultNormalInterval = Duration(minutes: 3);
  static const Duration defaultRetryInterval = Duration(seconds: 30);
  static const int defaultMaxFastRetryCount = 10;

  final SyncService _syncService;
  final SessionManager _sessionManager;
  final Duration _normalInterval;
  final Duration _retryInterval;
  final int _maxFastRetryCount;

  Timer? _timer;
  bool _isRunning = false;
  int _consecutiveFailures = 0;

  AutoSyncService(this._syncService, this._sessionManager)
    : _normalInterval = defaultNormalInterval,
      _retryInterval = defaultRetryInterval,
      _maxFastRetryCount = defaultMaxFastRetryCount;

  @visibleForTesting
  AutoSyncService.forTesting(
    this._syncService,
    this._sessionManager, {
    Duration normalInterval = defaultNormalInterval,
    Duration retryInterval = defaultRetryInterval,
    int maxFastRetryCount = defaultMaxFastRetryCount,
  }) : _normalInterval = normalInterval,
       _retryInterval = retryInterval,
       _maxFastRetryCount = maxFastRetryCount;

  bool get isRunning => _isRunning;

  int get consecutiveFailures => _consecutiveFailures;

  Duration get currentInterval =>
      (_consecutiveFailures > 0 && _consecutiveFailures < _maxFastRetryCount)
      ? _retryInterval
      : _normalInterval;

  /// Starts the auto-sync scheduler. Resets any previously active timer.
  void start({bool syncImmediately = false}) {
    _timer?.cancel();
    _timer = null;
    _isRunning = true;

    final nextDelay = currentInterval;
    _syncService.notifySchedulerStarted(nextDelay);
    LogUtil.d(
      'AutoSyncService: started (syncImmediately=$syncImmediately, nextDelay=$nextDelay)',
    );

    if (syncImmediately) {
      unawaited(_runCycle());
    } else {
      _scheduleNext();
    }
  }

  /// Stops the scheduler and cancels any pending timer.
  void stop() {
    if (!_isRunning && _timer == null) return;
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _consecutiveFailures = 0;
    _syncService.notifySchedulerStopped();
    LogUtil.d('AutoSyncService: stopped');
  }

  void _scheduleNext() {
    if (!_isRunning) return;
    _timer?.cancel();
    final delay = currentInterval;
    _timer = Timer(delay, () {
      unawaited(_runCycle());
    });
  }

  Future<void> _runCycle() async {
    if (!_isRunning) return;

    try {
      final hasActiveOutlet = await _sessionManager.hasActiveOutlet;
      if (!hasActiveOutlet) {
        stop();
        return;
      }

      final result = await _syncService.executeScheduledSync();
      result.fold(
        (_) => _consecutiveFailures++,
        (syncResult) {
          if (!syncResult.skipped) {
            _consecutiveFailures = 0;
          }
        },
      );
    } catch (error, stackTrace) {
      _consecutiveFailures++;
      LogUtil.w(
        'AutoSyncService: unexpected cycle error',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (_isRunning) {
        _scheduleNext();
      }
    }
  }

  @disposeMethod
  void dispose() {
    stop();
  }
}
