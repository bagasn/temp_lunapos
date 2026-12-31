import 'package:json_annotation/json_annotation.dart';

part 'initial_data_promo_response.g.dart';

@JsonSerializable()
class InitialDataPromoResponse {
  final List<Promo>? promos;
  final List<PromoExtension>? promoExtensions;
  final List<PromoCombined>? promoCombined;
  final List<PromoToOutletRel>? promoToOutletRels;
  final List<PromoToPaymentMethodRel>? promoToPaymentMethodRels;
  final List<PromoToSalesTypeRel>? promoToSalesTypeRels;
  final List<PromoProductTerm>? promoProductTerms;
  final List<PromoProductVariantTerm>? promoProductVariantTerms;
  final List<PromoProductReward>? promoProductRewards;
  final List<PromoProductVariantReward>? promoProductVariantRewards;

  const InitialDataPromoResponse({
    this.promos,
    this.promoExtensions,
    this.promoCombined,
    this.promoToOutletRels,
    this.promoToPaymentMethodRels,
    this.promoToSalesTypeRels,
    this.promoProductTerms,
    this.promoProductVariantTerms,
    this.promoProductRewards,
    this.promoProductVariantRewards,
  });

  factory InitialDataPromoResponse.fromJson(Map<String, dynamic> json) =>
      _$InitialDataPromoResponseFromJson(json);

  Map<String, dynamic> toJson() => _$InitialDataPromoResponseToJson(this);
}

@JsonSerializable()
class Promo {
  final String id;
  final int? tenantId;
  final String? name;
  final int? type;
  final int? promoType;
  final bool? appliesMultiple;
  final bool? isMultiple;
  final bool? promoActivate;
  final String? startDate;
  final String? endDate;
  final String? startTime;
  final String? endTime;
  final String? startDateTime;
  final String? endDateTime;
  final String? startDateString;
  final String? endDateString;
  final bool? useTimespan;
  final bool? useTime;
  final bool? isFullDay;
  final bool? monday;
  final bool? tuesday;
  final bool? wednesday;
  final bool? thursday;
  final bool? friday;
  final bool? saturday;
  final bool? sunday;
  final bool? allOutlets;
  final bool? allSalesType;
  final bool? allPayment;
  final bool? canBeCombined;
  final bool? itsCombined;
  final bool? allPromoCombined;
  final dynamic inactive;
  final bool? deleted;

  const Promo({
    required this.id,
    this.tenantId,
    this.name,
    this.type,
    this.promoType,
    this.appliesMultiple,
    this.isMultiple,
    this.promoActivate,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.startDateTime,
    this.endDateTime,
    this.startDateString,
    this.endDateString,
    this.useTimespan,
    this.useTime,
    this.isFullDay,
    this.monday,
    this.tuesday,
    this.wednesday,
    this.thursday,
    this.friday,
    this.saturday,
    this.sunday,
    this.allOutlets,
    this.allSalesType,
    this.allPayment,
    this.canBeCombined,
    this.itsCombined,
    this.allPromoCombined,
    this.inactive,
    this.deleted,
  });

  bool get isInactive {
    if (inactive is bool) return inactive as bool;
    if (inactive is num) return (inactive as num) == 1;
    return false;
  }

  factory Promo.fromJson(Map<String, dynamic> json) => _$PromoFromJson(json);

  Map<String, dynamic> toJson() => _$PromoToJson(this);
}

@JsonSerializable()
class PromoExtension {
  final String id;
  final int? tenantId;
  final String promoId;
  final int? termType;
  final int? rewardType;
  final num? minimumPurchaseAmount;
  final num? maxDiscountAmount;
  final int? discountType;
  final num? discountValue;
  final String? operatorTerm;
  final String? operatorReward;
  final int? sortOrder;
  final int? termVariantLength;
  final num? discountPercentage;
  final num? discountAmount;

  const PromoExtension({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.termType,
    this.rewardType,
    this.minimumPurchaseAmount,
    this.maxDiscountAmount,
    this.discountType,
    this.discountValue,
    this.operatorTerm,
    this.operatorReward,
    this.sortOrder,
    this.termVariantLength,
    this.discountPercentage,
    this.discountAmount,
  });

  factory PromoExtension.fromJson(Map<String, dynamic> json) =>
      _$PromoExtensionFromJson(json);

  Map<String, dynamic> toJson() => _$PromoExtensionToJson(this);
}

@JsonSerializable()
class PromoCombined {
  final String id;
  final int? tenantId;
  final String promoId;
  final String promoCombinedId;
  final int? sortOrder;
  final bool? deleted;

  const PromoCombined({
    required this.id,
    this.tenantId,
    required this.promoId,
    required this.promoCombinedId,
    this.sortOrder,
    this.deleted,
  });

  factory PromoCombined.fromJson(Map<String, dynamic> json) =>
      _$PromoCombinedFromJson(json);

  Map<String, dynamic> toJson() => _$PromoCombinedToJson(this);
}

@JsonSerializable()
class PromoToOutletRel {
  final String id;
  final int? tenantId;
  final String promoId;
  final int? outletId;
  final int? sortOrder;

  const PromoToOutletRel({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.outletId,
    this.sortOrder,
  });

  factory PromoToOutletRel.fromJson(Map<String, dynamic> json) =>
      _$PromoToOutletRelFromJson(json);

  Map<String, dynamic> toJson() => _$PromoToOutletRelToJson(this);
}

@JsonSerializable()
class PromoToPaymentMethodRel {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? paymentMethodId;
  final int? sortOrder;

  const PromoToPaymentMethodRel({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.paymentMethodId,
    this.sortOrder,
  });

  factory PromoToPaymentMethodRel.fromJson(Map<String, dynamic> json) =>
      _$PromoToPaymentMethodRelFromJson(json);

  Map<String, dynamic> toJson() => _$PromoToPaymentMethodRelToJson(this);
}

@JsonSerializable()
class PromoToSalesTypeRel {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? salesTypeId;
  final int? sortOrder;

  const PromoToSalesTypeRel({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.salesTypeId,
    this.sortOrder,
  });

  factory PromoToSalesTypeRel.fromJson(Map<String, dynamic> json) =>
      _$PromoToSalesTypeRelFromJson(json);

  Map<String, dynamic> toJson() => _$PromoToSalesTypeRelToJson(this);
}

@JsonSerializable()
class PromoProductTerm {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? promoItemId;
  final String? productId;
  final String? categoryProductId;
  final int? sortOrder;
  final bool? allVariants;

  const PromoProductTerm({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.promoItemId,
    this.productId,
    this.categoryProductId,
    this.sortOrder,
    this.allVariants,
  });

  factory PromoProductTerm.fromJson(Map<String, dynamic> json) =>
      _$PromoProductTermFromJson(json);

  Map<String, dynamic> toJson() => _$PromoProductTermToJson(this);
}

@JsonSerializable()
class PromoProductVariantTerm {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? promoProductTermId;
  final String? productId;
  final String? productVariantId;
  final int? qty;
  final int? sortOrder;
  final bool? allVariants;

  const PromoProductVariantTerm({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.promoProductTermId,
    this.productId,
    this.productVariantId,
    this.qty,
    this.sortOrder,
    this.allVariants,
  });

  factory PromoProductVariantTerm.fromJson(Map<String, dynamic> json) =>
      _$PromoProductVariantTermFromJson(json);

  Map<String, dynamic> toJson() => _$PromoProductVariantTermToJson(this);
}

@JsonSerializable()
class PromoProductReward {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? promoItemId;
  final String? productId;
  final int? sortOrder;
  final bool? allVariants;

  const PromoProductReward({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.promoItemId,
    this.productId,
    this.sortOrder,
    this.allVariants,
  });

  factory PromoProductReward.fromJson(Map<String, dynamic> json) =>
      _$PromoProductRewardFromJson(json);

  Map<String, dynamic> toJson() => _$PromoProductRewardToJson(this);
}

@JsonSerializable()
class PromoProductVariantReward {
  final String id;
  final int? tenantId;
  final String promoId;
  final String? promoProductRewardId;
  final String? productId;
  final String? productVariantId;
  final int? qty;
  final int? sortOrder;
  final bool? allVariants;

  const PromoProductVariantReward({
    required this.id,
    this.tenantId,
    required this.promoId,
    this.promoProductRewardId,
    this.productId,
    this.productVariantId,
    this.qty,
    this.sortOrder,
    this.allVariants,
  });

  factory PromoProductVariantReward.fromJson(Map<String, dynamic> json) =>
      _$PromoProductVariantRewardFromJson(json);

  Map<String, dynamic> toJson() => _$PromoProductVariantRewardToJson(this);
}
