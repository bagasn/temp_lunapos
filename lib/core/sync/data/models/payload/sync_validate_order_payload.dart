import 'package:json_annotation/json_annotation.dart';

part 'sync_validate_order_payload.g.dart';

@JsonSerializable(explicitToJson: true)
class SyncValidateOrderPayload {
  final List<SyncValidateOrderItem> orders;
  final String appVersion;

  const SyncValidateOrderPayload({
    required this.orders,
    this.appVersion = '1',
  });

  factory SyncValidateOrderPayload.fromJson(Map<String, dynamic> json) =>
      _$SyncValidateOrderPayloadFromJson(json);

  Map<String, dynamic> toJson() => _$SyncValidateOrderPayloadToJson(this);
}

@JsonSerializable()
class SyncValidateOrderItem {
  final String id;
  final String status;
  final bool cancelledBeforeClosed;

  const SyncValidateOrderItem({
    required this.id,
    required this.status,
    required this.cancelledBeforeClosed,
  });

  factory SyncValidateOrderItem.fromJson(Map<String, dynamic> json) =>
      _$SyncValidateOrderItemFromJson(json);

  Map<String, dynamic> toJson() => _$SyncValidateOrderItemToJson(this);
}
