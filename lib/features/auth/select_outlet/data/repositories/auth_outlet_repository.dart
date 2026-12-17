import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/features/auth/select_outlet/data/datasources/auth_outlet_local_datasource.dart';
import 'package:pos/features/auth/select_outlet/data/datasources/auth_outlet_service.dart';
import 'package:pos/features/auth/select_outlet/domain/entities/auth_outlet_entity.dart';
import 'package:pos/shared/data/datasources/token_service.dart';
import 'package:pos/shared/domain/entities/failure.dart';

@lazySingleton
class AuthOutletRepository {
  final AuthOutletService _outletService;
  final AuthOutletLocalDataSource _localDataSource;
  final TokenService _tokenService;
  final SessionManager _sessionManager;
  final AppDatabaseManager _databaseManager;

  AuthOutletRepository(
    this._outletService,
    this._localDataSource,
    this._tokenService,
    this._sessionManager,
    this._databaseManager,
  );

  Future<Either<Failure, bool>> hasLocalOutlets() async {
    try {
      final hasData = await _localDataSource.hasOutlets();
      return Right(hasData);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<AuthOutletEntity>>> getLocalOutlets() async {
    try {
      final outlets = await _localDataSource.getActiveOutlets();
      return Right(outlets);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<AuthOutletEntity>>> fetchAndCacheOutlets() async {
    try {
      final userToken = await _sessionManager.auth.userAccessToken();
      if (userToken == null) {
        return const Left(AuthFailure('Cannot find authorization'));
      }

      final response = await _outletService.getOutlets(
        tokenAuth: 'Bearer $userToken',
      );
      final outlets = response
          .map(
            (outlet) => AuthOutletEntity(
              outletId: outlet.outletId,
              outletName: outlet.outletName,
              companyId: outlet.tenantId,
              companyName: outlet.companyName,
              posAuthKey: outlet.posAuthKey,
              outletPictureUrl: outlet.outletPicture?.fileUrl,
              subscriptionDueDate: outlet.subscriptionDueDate,
            ),
          )
          .toList();

      await _localDataSource.saveOutlets(outlets);
      return Right(outlets);
    } catch (error, stackTrace) {
      return Left(NetworkFailure.error(error, stackTrace: stackTrace));
    }
  }

  Future<Either<Failure, Unit>> selectOutlet(AuthOutletEntity outlet) async {
    try {
      final response = await _tokenService.loginLongAuthKey(
        outletAuthKey: outlet.posAuthKey,
      );

      await _sessionManager.setupOutletLogin(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        haveLunaone: response.haveLunaone,
        lunaoneToken: response.tokenLunaone,
        lunaoneRefreshToken: response.refreshTokenLunaone,
        selectedOutlet: outlet,
      );

      await _databaseManager.openMainDatabase(
        tenantId: outlet.companyId,
        outletId: outlet.outletId,
      );

      return const Right(unit);
    } on DatabaseFailure catch (error) {
      return Left(error);
    } catch (error, stackTrace) {
      return Left(NetworkFailure.error(error, stackTrace: stackTrace));
    }
  }

  Future<Either<Failure, Unit>> logout() async {
    try {
      await _localDataSource.clearOutlets();
      await _sessionManager.clearSession();
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
