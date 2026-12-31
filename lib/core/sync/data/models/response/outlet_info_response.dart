import 'package:json_annotation/json_annotation.dart';

part 'outlet_info_response.g.dart';

@JsonSerializable()
class OutletInfoResponse {
  final bool isSuspended;

  const OutletInfoResponse({this.isSuspended = false});

  factory OutletInfoResponse.fromJson(Map<String, dynamic> json) =>
      _$OutletInfoResponseFromJson(json);

  Map<String, dynamic> toJson() => _$OutletInfoResponseToJson(this);
}
