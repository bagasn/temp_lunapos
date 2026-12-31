import 'package:json_annotation/json_annotation.dart';
import 'package:pos/core/sync/data/models/response/initial_data_product_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_promo_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_response.dart';

part 'initial_data_v1_response.g.dart';

/// Defensive combined response model for `POST /pos/initial-data` (v1,
/// used when `force == false` incremental sync).
///
/// Supports core outlet fields as well as optional product & promo collections
/// if returned by the single v1 endpoint.
@JsonSerializable()
class InitialDataV1Response {
  // Core outlet data
  final OutletSetting? outletSetting;
  final List<Tax>? taxes;
  final List<User>? users;
  final List<Table>? tables;
  final List<Area>? areas;
  final List<AreaToUser>? areaToUsers;
  final List<Customer>? customers;
  final List<SalesType>? salesTypes;
  final List<Discount>? discounts;
  final List<PaymentMethod>? paymentMethods;
  final String? serverTime;

  // Optional product data
  final List<Product>? products;
  final List<Variant>? variants;
  final List<Category>? categories;
  final List<ProductToCategory>? productToCategories;
  final List<ProductToUser>? productToUsers;
  final List<Modifier>? modifiers;
  final List<ModifierItem>? modifierItems;
  final List<ProductToModifier>? productToModifiers;
  final List<PriceList>? priceList;
  final List<PriceLevelItem>? priceLevelItems;
  final List<PriceLevel>? priceLevels;
  final List<Employee>? employees;
  final List<CommisionProductToEmployeeRel>? commisionProductToEmployeeRels;
  final List<ProductTieredPrice>? productTieredPrices;
  final List<ComboSetSlot>? comboSetSlots;
  final List<ComboSetSlotItem>? comboSetSlotItems;

  // Optional promo data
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

  const InitialDataV1Response({
    this.outletSetting,
    this.taxes,
    this.users,
    this.tables,
    this.areas,
    this.areaToUsers,
    this.customers,
    this.salesTypes,
    this.discounts,
    this.paymentMethods,
    this.serverTime,
    this.products,
    this.variants,
    this.categories,
    this.productToCategories,
    this.productToUsers,
    this.modifiers,
    this.modifierItems,
    this.productToModifiers,
    this.priceList,
    this.priceLevelItems,
    this.priceLevels,
    this.employees,
    this.commisionProductToEmployeeRels,
    this.productTieredPrices,
    this.comboSetSlots,
    this.comboSetSlotItems,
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

  InitialDataResponse toCoreResponse() => InitialDataResponse(
    outletSetting: outletSetting,
    taxes: taxes,
    users: users,
    tables: tables,
    areas: areas,
    areaToUsers: areaToUsers,
    customers: customers,
    salesTypes: salesTypes,
    discounts: discounts,
    paymentMethods: paymentMethods,
    serverTime: serverTime,
  );

  InitialDataProductResponse? toProductResponseOrNull() {
    final hasAny =
        products != null ||
        variants != null ||
        categories != null ||
        productToCategories != null ||
        productToUsers != null ||
        modifiers != null ||
        modifierItems != null ||
        productToModifiers != null ||
        priceList != null ||
        priceLevelItems != null ||
        priceLevels != null ||
        employees != null ||
        commisionProductToEmployeeRels != null ||
        productTieredPrices != null ||
        comboSetSlots != null ||
        comboSetSlotItems != null;
    if (!hasAny) return null;

    return InitialDataProductResponse(
      products: products,
      variants: variants,
      categories: categories,
      productToCategories: productToCategories,
      productToUsers: productToUsers,
      modifiers: modifiers,
      modifierItems: modifierItems,
      productToModifiers: productToModifiers,
      priceList: priceList,
      priceLevelItems: priceLevelItems,
      priceLevels: priceLevels,
      employees: employees,
      commisionProductToEmployeeRels: commisionProductToEmployeeRels,
      productTieredPrices: productTieredPrices,
      comboSetSlots: comboSetSlots,
      comboSetSlotItems: comboSetSlotItems,
    );
  }

  InitialDataPromoResponse? toPromoResponseOrNull() {
    final hasAny =
        promos != null ||
        promoExtensions != null ||
        promoCombined != null ||
        promoToOutletRels != null ||
        promoToPaymentMethodRels != null ||
        promoToSalesTypeRels != null ||
        promoProductTerms != null ||
        promoProductVariantTerms != null ||
        promoProductRewards != null ||
        promoProductVariantRewards != null;
    if (!hasAny) return null;

    return InitialDataPromoResponse(
      promos: promos,
      promoExtensions: promoExtensions,
      promoCombined: promoCombined,
      promoToOutletRels: promoToOutletRels,
      promoToPaymentMethodRels: promoToPaymentMethodRels,
      promoToSalesTypeRels: promoToSalesTypeRels,
      promoProductTerms: promoProductTerms,
      promoProductVariantTerms: promoProductVariantTerms,
      promoProductRewards: promoProductRewards,
      promoProductVariantRewards: promoProductVariantRewards,
    );
  }

  factory InitialDataV1Response.fromJson(Map<String, dynamic> json) =>
      _$InitialDataV1ResponseFromJson(json);

  Map<String, dynamic> toJson() => _$InitialDataV1ResponseToJson(this);
}
