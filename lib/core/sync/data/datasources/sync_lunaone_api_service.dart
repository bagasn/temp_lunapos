import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/core/sync/data/models/payload/sync_qris_lunaone_payload.dart';
import 'package:pos/core/sync/data/models/response/sync_qris_lunaone_response.dart';
import 'package:retrofit/retrofit.dart';

part 'sync_lunaone_api_service.g.dart';

@singleton
@RestApi()
abstract class SyncLunaoneApiService {
  @factoryMethod
  factory SyncLunaoneApiService(@Named('lunaoneDio') Dio dio) {
    return _SyncLunaoneApiService(dio, baseUrl: ApiEndpoints.baseUrlLunaone);
  }

  @POST(ApiEndpoints.lunaoneUpdateInvoiceNumber)
  Future<SyncQrisLunaoneResponse> updateQrisInvoiceNumbers(
    @Body() SyncQrisLunaonePayload body,
  );
}
