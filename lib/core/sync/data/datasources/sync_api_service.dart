import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/core/sync/data/models/payload/sync_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_push_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_validate_order_payload.dart';
import 'package:pos/core/sync/data/models/response/initial_data_product_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_promo_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_v1_response.dart';
import 'package:pos/core/sync/data/models/response/outlet_info_response.dart';
import 'package:pos/core/sync/data/models/response/sync_push_response.dart';
import 'package:pos/core/sync/data/models/response/sync_validate_order_response.dart';
import 'package:retrofit/retrofit.dart';

part 'sync_api_service.g.dart';

@singleton
@RestApi()
abstract class SyncApiService {
  @factoryMethod
  factory SyncApiService(@Named('authDio') Dio dio) {
    return _SyncApiService(dio, baseUrl: ApiEndpoints.baseUrlPos);
  }

  @GET(ApiEndpoints.outletInfo)
  Future<OutletInfoResponse> getOutletInfo();

  @POST(ApiEndpoints.posInitialData)
  Future<InitialDataV1Response> getInitialDataV1(@Body() SyncPayload body);

  @POST(ApiEndpoints.posInitialDataV2)
  Future<InitialDataResponse> getInitialDataV2(@Body() SyncPayload body);

  @POST(ApiEndpoints.posInitialDataProduct)
  Future<InitialDataProductResponse> getInitialProduct(
    @Body() SyncPayload body,
  );

  @POST(ApiEndpoints.posInitialDataPromo)
  Future<InitialDataPromoResponse> getInitialPromo(@Body() SyncPayload body);

  @POST(ApiEndpoints.syncVersion2)
  Future<SyncPushResponse> pushSyncData(@Body() SyncPushPayload body);

  @POST(ApiEndpoints.syncValidateOrder)
  Future<SyncValidateOrderResponse> validateSyncOrders(
    @Body() SyncValidateOrderPayload body,
  );
}
