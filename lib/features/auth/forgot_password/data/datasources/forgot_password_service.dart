import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/features/auth/forgot_password/data/models/forgot_password_request.dart';
import 'package:pos/features/auth/forgot_password/data/models/forgot_password_response.dart';
import 'package:retrofit/retrofit.dart';

part 'forgot_password_service.g.dart';

@lazySingleton
@RestApi()
abstract class ForgotPasswordService {
  @factoryMethod
  factory ForgotPasswordService(@Named('basicDio') Dio dio) {
    return _ForgotPasswordService(dio, baseUrl: ApiEndpoints.baseUrlAuth);
  }

  @POST(ApiEndpoints.forgotPassword)
  Future<ForgotPasswordResponse> requestForgotPassword(
    @Body() ForgotPasswordRequest request,
  );
}
