import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/services/auto_sync_service.dart';
import 'package:pos/features/auth/login_pos/data/datasources/login_pos_local_datasource.dart';
import 'package:pos/features/auth/login_pos/domain/entities/active_outlet_info_entity.dart';
import 'package:pos/features/auth/login_pos/domain/entities/login_pos_error_code.dart';
import 'package:pos/features/auth/login_pos/domain/entities/pos_user_entity.dart';
import 'package:pos/shared/domain/entities/failure.dart';

@lazySingleton
class LoginPosRepository {
  final LoginPosLocalDataSource _localDataSource;
  final AppDatabaseManager _databaseManager;
  final SessionManager _sessionManager;
  final AutoSyncService _autoSyncService;

  LoginPosRepository(
    this._localDataSource,
    this._databaseManager,
    this._sessionManager,
    this._autoSyncService,
  );

  Future<Either<Failure, ActiveOutletInfoEntity>> getActiveOutletInfo() async {
    try {
      final outletName = (await _sessionManager.activeOutlet.outletName()) ?? '';
      final companyName =
          (await _sessionManager.activeOutlet.companyName()) ?? '';

      return Right(
        ActiveOutletInfoEntity(
          outletName: outletName,
          companyName: companyName,
        ),
      );
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<PosUserEntity>>> getPosUsers() async {
    try {
      final users = await _localDataSource.getActiveUsers();
      return Right(users);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  Future<Either<Failure, Unit>> verifyPin({
    required String userId,
    required String pin,
  }) async {
    try {
      final user = await _localDataSource.getUserById(userId);
      if (user == null) {
        return const Left(AuthFailure(LoginPosErrorCode.userNotFound));
      }

      final storedPin = user.pinNumber;
      if (storedPin == null || storedPin.isEmpty) {
        return const Left(AuthFailure(LoginPosErrorCode.userHasNoPin));
      }

      final hashedPin = sha256.convert(utf8.encode(pin)).toString();
      if (hashedPin != storedPin) {
        return const Left(AuthFailure(LoginPosErrorCode.invalidPin));
      }

      await _sessionManager.posUser.setActiveUser(
        userId: user.id,
        userFirstName: user.firstName ?? '',
        userLastName: user.lastName ?? '',
        userFullName: user.displayName,
      );

      return const Right(unit);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  Future<Either<Failure, Unit>> changeOutlet() async {
    try {
      _autoSyncService.stop();
      await _databaseManager.closeMainDatabase();
      await _sessionManager.activeOutlet.clear();
      await _sessionManager.posUser.clear();
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
