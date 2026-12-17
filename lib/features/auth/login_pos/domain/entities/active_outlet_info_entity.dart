import 'package:equatable/equatable.dart';

class ActiveOutletInfoEntity extends Equatable {
  final String outletName;
  final String companyName;

  const ActiveOutletInfoEntity({
    required this.outletName,
    required this.companyName,
  });

  @override
  List<Object?> get props => [outletName, companyName];
}
