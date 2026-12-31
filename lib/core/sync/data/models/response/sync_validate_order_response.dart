import 'package:json_annotation/json_annotation.dart';

part 'sync_validate_order_response.g.dart';

@JsonSerializable()
class SyncValidateOrderResponse {
  final List<String> unexistOrderIds;

  const SyncValidateOrderResponse({this.unexistOrderIds = const []});

  factory SyncValidateOrderResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncValidateOrderResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SyncValidateOrderResponseToJson(this);
}
