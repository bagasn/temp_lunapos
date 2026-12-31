part of 'setting_system_bloc.dart';

enum SettingSystemSyncFeedbackType { none, success, failure }

class SettingSystemState extends Equatable {
  final String outletName;
  final String appVersion;
  final DateTime? lastSyncTime;
  final bool isSyncing;
  final SettingSystemSyncFeedbackType syncFeedbackType;
  final Failure? syncFailure;
  final int syncFeedbackToken;
  final bool isRedirectToSelectOutlet;

  const SettingSystemState({
    this.outletName = '-',
    this.appVersion = '',
    this.lastSyncTime,
    this.isSyncing = false,
    this.syncFeedbackType = SettingSystemSyncFeedbackType.none,
    this.syncFailure,
    this.syncFeedbackToken = 0,
    this.isRedirectToSelectOutlet = false,
  });

  static const _sentinel = Object();

  SettingSystemState copyWith({
    String? outletName,
    String? appVersion,
    Object? lastSyncTime = _sentinel,
    bool? isSyncing,
    SettingSystemSyncFeedbackType? syncFeedbackType,
    Object? syncFailure = _sentinel,
    int? syncFeedbackToken,
    bool? isRedirectToSelectOutlet,
  }) {
    return SettingSystemState(
      outletName: outletName ?? this.outletName,
      appVersion: appVersion ?? this.appVersion,
      lastSyncTime: identical(lastSyncTime, _sentinel)
          ? this.lastSyncTime
          : lastSyncTime as DateTime?,
      isSyncing: isSyncing ?? this.isSyncing,
      syncFeedbackType: syncFeedbackType ?? this.syncFeedbackType,
      syncFailure: identical(syncFailure, _sentinel)
          ? this.syncFailure
          : syncFailure as Failure?,
      syncFeedbackToken: syncFeedbackToken ?? this.syncFeedbackToken,
      isRedirectToSelectOutlet:
          isRedirectToSelectOutlet ?? this.isRedirectToSelectOutlet,
    );
  }

  @override
  List<Object?> get props => [
    outletName,
    appVersion,
    lastSyncTime,
    isSyncing,
    syncFeedbackType,
    syncFailure,
    syncFeedbackToken,
    isRedirectToSelectOutlet,
  ];
}
