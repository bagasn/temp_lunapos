import 'package:equatable/equatable.dart';

class PosUserEntity extends Equatable {
  final String id;
  final String? firstName;
  final String? lastName;
  final String? fullName;
  final String? pinNumber;

  const PosUserEntity({
    required this.id,
    this.firstName,
    this.lastName,
    this.fullName,
    this.pinNumber,
  });

  String get displayName {
    final full = fullName?.trim();
    if (full != null && full.isNotEmpty) return full;

    final parts = [
      firstName?.trim() ?? '',
      lastName?.trim() ?? '',
    ].where((p) => p.isNotEmpty).join(' ');

    return parts;
  }

  @override
  List<Object?> get props => [id, firstName, lastName, fullName, pinNumber];
}
