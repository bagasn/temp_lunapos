import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/features/auth/login_pos/domain/entities/pos_user_entity.dart';
import 'package:pos/shared/domain/entities/failure.dart';

final class LoginPosErrorCode {
  const LoginPosErrorCode._();

  static const databaseUnavailable = 'database_unavailable';
  static const userNotFound = 'user_not_found';
  static const userHasNoPin = 'user_has_no_pin';
  static const invalidPin = 'invalid_pin';
}

@lazySingleton
class LoginPosLocalDataSource {
  final AppDatabaseManager _databaseManager;

  LoginPosLocalDataSource(this._databaseManager);

  Future<List<PosUserEntity>> getActiveUsers() async {
    final db = await _databaseManager.mainDb;
    if (db == null) {
      throw const DatabaseFailure(LoginPosErrorCode.databaseUnavailable);
    }

    final rows = await db.managers.tableUser
        .filter((f) => f.deleted(false))
        .get();

    return rows
        .map(
          (row) => PosUserEntity(
            id: row.id,
            firstName: row.firstName,
            lastName: row.lastName,
            fullName: row.fullName,
            pinNumber: row.pinNumber,
          ),
        )
        .toList();
  }

  Future<PosUserEntity?> getUserById(String userId) async {
    final db = await _databaseManager.mainDb;
    if (db == null) {
      throw const DatabaseFailure(LoginPosErrorCode.databaseUnavailable);
    }

    final rows = await db.managers.tableUser
        .filter((f) => f.id(userId))
        .get();

    if (rows.isEmpty) return null;

    final row = rows.first;
    return PosUserEntity(
      id: row.id,
      firstName: row.firstName,
      lastName: row.lastName,
      fullName: row.fullName,
      pinNumber: row.pinNumber,
    );
  }
}
