import 'package:json_annotation/json_annotation.dart';

part 'sync_push_payload.g.dart';

@JsonSerializable()
class SyncPushPayload {
  final List<Map<String, dynamic>> customers;
  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> orderLogs;
  final List<Map<String, dynamic>> shiftSessions;
  final List<Map<String, dynamic>> qrisHistories;
  final String appVersion;

  const SyncPushPayload({
    this.customers = const [],
    this.orders = const [],
    this.orderLogs = const [],
    this.shiftSessions = const [],
    this.qrisHistories = const [],
    this.appVersion = '1',
  });

  factory SyncPushPayload.fromJson(Map<String, dynamic> json) =>
      _$SyncPushPayloadFromJson(json);

  Map<String, dynamic> toJson() => _$SyncPushPayloadToJson(this);
}
