import 'package:equatable/equatable.dart';

class LoginEntity extends Equatable {
  final String accessToken;
  final String refreshToken;
  final String? outletId;
  final String? outletName;
  final String? companyId;
  final String? companyName;
  final bool hasCompany;

  const LoginEntity({
    required this.accessToken,
    required this.refreshToken,
    this.outletId,
    this.outletName,
    this.companyId,
    this.companyName,
    this.hasCompany = false,
  });

  @override
  List<Object?> get props => [
    accessToken,
    refreshToken,
    outletId,
    outletName,
    companyId,
    companyName,
    hasCompany,
  ];
}
