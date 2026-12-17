import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/features/auth/forgot_password/data/datasources/forgot_password_service.dart';
import 'package:pos/features/auth/forgot_password/data/models/forgot_password_request.dart';
import 'package:pos/shared/domain/entities/failure.dart';

@lazySingleton
class ForgotPasswordRepository {
  final ForgotPasswordService _forgotPasswordService;

  ForgotPasswordRepository(this._forgotPasswordService);

  Future<Either<Failure, Unit>> requestForgotPassword({
    required String email,
  }) async {
    try {
      final response = await _forgotPasswordService.requestForgotPassword(
        ForgotPasswordRequest(email: email),
      );
      if (!response.result) {
        return Left(ServerFailure(response.resultMessage?.trim() ?? ''));
      }
      return const Right(unit);
    } catch (e, stack) {
      return Left(NetworkFailure.error(e, stackTrace: stack));
    }
  }
}
