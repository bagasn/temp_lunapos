import 'package:json_annotation/json_annotation.dart';

part 'sync_push_response.g.dart';

@JsonSerializable()
class SyncPushResponse {
  final List<String> orderIds;
  final List<String> orderLogIds;

  const SyncPushResponse({
    this.orderIds = const [],
    this.orderLogIds = const [],
  });

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncPushResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SyncPushResponseToJson(this);
}
