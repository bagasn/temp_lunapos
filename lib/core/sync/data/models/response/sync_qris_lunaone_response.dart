import 'package:json_annotation/json_annotation.dart';

part 'sync_qris_lunaone_response.g.dart';

@JsonSerializable()
class SyncQrisLunaoneResponse {
  final List<String> qrisHistoryIds;

  const SyncQrisLunaoneResponse({this.qrisHistoryIds = const []});

  factory SyncQrisLunaoneResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncQrisLunaoneResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SyncQrisLunaoneResponseToJson(this);
}
