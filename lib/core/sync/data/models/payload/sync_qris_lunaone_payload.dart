import 'package:json_annotation/json_annotation.dart';

part 'sync_qris_lunaone_payload.g.dart';

@JsonSerializable(explicitToJson: true)
class SyncQrisLunaonePayload {
  final int tenantId;
  final int outletId;
  final List<SyncQrisUpdateItem> updatePayloads;

  const SyncQrisLunaonePayload({
    required this.tenantId,
    required this.outletId,
    required this.updatePayloads,
  });

  factory SyncQrisLunaonePayload.fromJson(Map<String, dynamic> json) =>
      _$SyncQrisLunaonePayloadFromJson(json);

  Map<String, dynamic> toJson() => _$SyncQrisLunaonePayloadToJson(this);
}

@JsonSerializable()
class SyncQrisUpdateItem {
  final String paymentTransactionId;
  final String orderNumber;

  const SyncQrisUpdateItem({
    required this.paymentTransactionId,
    required this.orderNumber,
  });

  factory SyncQrisUpdateItem.fromJson(Map<String, dynamic> json) =>
      _$SyncQrisUpdateItemFromJson(json);

  Map<String, dynamic> toJson() => _$SyncQrisUpdateItemToJson(this);
}
