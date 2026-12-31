import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/models/payload/sync_push_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_validate_order_payload.dart';

class SyncPushOrderSummary extends Equatable {
  final int pushedOrders;
  final int pushedOrderLogs;
  final int markedInvalidOrders;

  const SyncPushOrderSummary({
    this.pushedOrders = 0,
    this.pushedOrderLogs = 0,
    this.markedInvalidOrders = 0,
  });

  @override
  List<Object?> get props => [
    pushedOrders,
    pushedOrderLogs,
    markedInvalidOrders,
  ];
}

@lazySingleton
class SyncPushOrderHandler {
  static const int _orderLimit = 50;
  static const int _orderLogLimit = 100;
  static const int _updateChunkSize = 20;
  static const List<String> _syncableStatuses = ['settled', 'voided'];

  final SyncApiService _apiService;

  SyncPushOrderHandler(this._apiService);

  Future<SyncPushOrderSummary> pushOrders(
    MainDatabase db, {
    String? orderId,
    bool force = false,
  }) async {
    final orders = await (db.select(db.tableOrder)
          ..where((t) {
            final statusFilter = t.status.isIn(_syncableStatuses);
            if (orderId != null && orderId.isNotEmpty) {
              if (force) {
                return t.id.equals(orderId) & statusFilter;
              }
              return t.id.equals(orderId) &
                  (t.isSync.isNull() | t.isSync.equals(false)) &
                  (t.isInvalid.isNull() | t.isInvalid.equals(false)) &
                  statusFilter;
            }
            return (t.isSync.isNull() | t.isSync.equals(false)) &
                (t.isInvalid.isNull() | t.isInvalid.equals(false)) &
                statusFilter;
          })
          ..limit(_orderLimit))
        .get();

    final orderLogs = await (db.select(db.tableOrderLog)
          ..where((t) {
            final unsynced = t.isSync.equals(false);
            if (orderId != null && orderId.isNotEmpty) {
              return t.transactionId.equals(orderId) & unsynced;
            }
            return unsynced;
          })
          ..limit(_orderLogLimit))
        .get();

    if (orders.isEmpty && orderLogs.isEmpty) {
      return const SyncPushOrderSummary();
    }

    final orderIds = orders.map((o) => o.id).toList();

    // Load relations for candidate orders.
    final lines = orderIds.isEmpty
        ? const <OrderLines>[]
        : await (db.select(db.tableOrderLine)
              ..where(
                (t) =>
                    t.orderId.isIn(orderIds) &
                    t.cancelled.equals(false),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();

    final payments = orderIds.isEmpty
        ? const <OrderPayments>[]
        : await (db.select(db.tableOrderPayment)
              ..where((t) => t.orderId.isIn(orderIds))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();

    final modifiers = orderIds.isEmpty
        ? const <OrderLineModifiers>[]
        : await (db.select(db.tableOrderLineModifier)
              ..where((t) => t.orderId.isIn(orderIds))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();

    final commissions = orderIds.isEmpty
        ? const <CommissionToOrderLineRels>[]
        : await (db.select(db.tableCommissionToOrderLine)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final priceTiers = orderIds.isEmpty
        ? const <PriceTierOrderLines>[]
        : await (db.select(db.tablePriceTierOrderLine)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final promoOrders = orderIds.isEmpty
        ? const <PromoOrders>[]
        : await (db.select(db.tablePromoOrder)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final promoOrderLines = orderIds.isEmpty
        ? const <PromoOrderLines>[]
        : await (db.select(db.tablePromoOrderLine)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final coupons = orderIds.isEmpty
        ? const <CouponOrders>[]
        : await (db.select(db.tableCouponOrder)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final tableSessions = orderIds.isEmpty
        ? const <TableManagement>[]
        : await (db.select(db.tableTableManagement)
              ..where((t) => t.orderId.isIn(orderIds)))
            .get();

    final paymentMethods = payments.isEmpty
        ? const <PaymentMethods>[]
        : await db.select(db.tablePaymentMethod).get();
    final paymentMethodById = {
      for (final pm in paymentMethods) pm.paymentMethodId: pm,
    };

    final linesByOrder = <String, List<OrderLines>>{};
    for (final line in lines) {
      linesByOrder.putIfAbsent(line.orderId, () => []).add(line);
    }
    final paymentsByOrder = <String, List<OrderPayments>>{};
    for (final p in payments) {
      final oid = p.orderId;
      if (oid != null) {
        paymentsByOrder.putIfAbsent(oid, () => []).add(p);
      }
    }
    final modifiersByLine = <String, List<OrderLineModifiers>>{};
    for (final m in modifiers) {
      modifiersByLine.putIfAbsent(m.orderLineId, () => []).add(m);
    }
    final commissionsByLine = <String, List<CommissionToOrderLineRels>>{};
    for (final c in commissions) {
      commissionsByLine.putIfAbsent(c.orderLineId, () => []).add(c);
    }
    final priceTiersByOrder = <String, List<PriceTierOrderLines>>{};
    for (final pt in priceTiers) {
      priceTiersByOrder.putIfAbsent(pt.orderId, () => []).add(pt);
    }
    final promoOrdersByOrder = <String, List<PromoOrders>>{};
    for (final po in promoOrders) {
      promoOrdersByOrder.putIfAbsent(po.orderId, () => []).add(po);
    }
    final promoLinesByOrderAndPromo = <String, List<PromoOrderLines>>{};
    for (final pol in promoOrderLines) {
      final key = '${pol.orderId}::${pol.promoId}';
      promoLinesByOrderAndPromo.putIfAbsent(key, () => []).add(pol);
    }
    final couponByOrder = {for (final c in coupons) c.orderId: c};
    final sessionByOrder = <String, TableManagement>{};
    for (final s in tableSessions) {
      if (s.orderId != null) {
        sessionByOrder[s.orderId!] = s;
      }
    }

    // Validate orders (numeric comparison fixes legacy string comparison bug).
    final validOrders = <Orders>[];
    final invalidOrderIds = <String>[];

    for (final order in orders) {
      final orderLines = linesByOrder[order.id] ?? const <OrderLines>[];
      final orderPayments =
          paymentsByOrder[order.id] ?? const <OrderPayments>[];

      if (order.status == 'settled') {
        final totalPayment = orderPayments.fold<double>(
          0,
          (sum, p) => sum + (p.paymentAmount ?? 0),
        );
        final orderTotal = order.total ?? 0;
        final roundedPayment = double.parse(totalPayment.toStringAsFixed(2));
        final roundedTotal = double.parse(orderTotal.toStringAsFixed(2));
        if (orderLines.isNotEmpty && roundedPayment >= roundedTotal) {
          validOrders.add(order);
        } else {
          invalidOrderIds.add(order.id);
        }
      } else if (order.status == 'voided') {
        if (orderLines.isNotEmpty) {
          validOrders.add(order);
        } else {
          invalidOrderIds.add(order.id);
        }
      }
    }

    if (validOrders.isEmpty && orderLogs.isEmpty) {
      if (invalidOrderIds.isNotEmpty) {
        await _markInvalidOrders(db, invalidOrderIds);
      }
      return SyncPushOrderSummary(markedInvalidOrders: invalidOrderIds.length);
    }

    final orderPayloads = validOrders
        .map(
          (order) => _buildOrderPayload(
            order: order,
            lines: linesByOrder[order.id] ?? const [],
            payments: paymentsByOrder[order.id] ?? const [],
            paymentMethodById: paymentMethodById,
            modifiersByLine: modifiersByLine,
            commissionsByLine: commissionsByLine,
            priceTiers: priceTiersByOrder[order.id] ?? const [],
            promoOrders: promoOrdersByOrder[order.id] ?? const [],
            promoLinesByOrderAndPromo: promoLinesByOrderAndPromo,
            coupon: couponByOrder[order.id],
            session: sessionByOrder[order.id],
          ),
        )
        .toList();

    final orderLogPayloads = orderLogs.map(_buildOrderLogPayload).toList();

    final response = await _apiService.pushSyncData(
      SyncPushPayload(
        orders: orderPayloads,
        orderLogs: orderLogPayloads,
      ),
    );

    final now = DateTime.now();
    await db.transaction(() async {
      // 1. Mark synced orders returned by server.
      await _updateInChunks(response.orderIds, (chunk) async {
        await (db.update(db.tableOrder)..where((t) => t.id.isIn(chunk))).write(
          TableOrderCompanion(
            isSync: const Value(true),
            syncDate: Value(now),
            updatedAt: Value(now),
          ),
        );
      });

      // 2. Mark invalid orders.
      await _updateInChunks(invalidOrderIds, (chunk) async {
        await (db.update(db.tableOrder)..where((t) => t.id.isIn(chunk))).write(
          TableOrderCompanion(
            isInvalid: const Value(true),
            updatedAt: Value(now),
          ),
        );
      });

      // 3. Mark synced order logs returned by server.
      await _updateInChunks(response.orderLogIds, (chunk) async {
        await (db.update(db.tableOrderLog)..where((t) => t.id.isIn(chunk)))
            .write(
              TableOrderLogCompanion(
                isSync: const Value(true),
                updatedAt: Value(now),
              ),
            );
      });
    });

    return SyncPushOrderSummary(
      pushedOrders: response.orderIds.length,
      pushedOrderLogs: response.orderLogIds.length,
      markedInvalidOrders: invalidOrderIds.length,
    );
  }

  /// Validates synced orders on a specific closing date against the cloud
  /// server and resets `isSync = false` for any order missing on the server.
  Future<List<String>> validateSyncOrders(
    MainDatabase db,
    DateTime date,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final syncedOrders = await (db.select(db.tableOrder)
          ..where(
            (t) =>
                t.isSync.equals(true) &
                t.closingDate.isBiggerOrEqualValue(startOfDay) &
                t.closingDate.isSmallerThanValue(endOfDay),
          ))
        .get();

    if (syncedOrders.isEmpty) return const [];

    final payload = SyncValidateOrderPayload(
      orders: syncedOrders
          .map(
            (o) => SyncValidateOrderItem(
              id: o.id,
              status: o.status ?? '',
              cancelledBeforeClosed: o.status == 'cancelled' && !o.afterClose,
            ),
          )
          .toList(),
    );

    final response = await _apiService.validateSyncOrders(payload);
    final unexistIds = response.unexistOrderIds;

    if (unexistIds.isNotEmpty) {
      final now = DateTime.now();
      await db.transaction(() async {
        await _updateInChunks(unexistIds, (chunk) async {
          await (db.update(db.tableOrder)..where((t) => t.id.isIn(chunk)))
              .write(
                TableOrderCompanion(
                  isSync: const Value(false),
                  updatedAt: Value(now),
                ),
              );
        });
      });
    }

    return unexistIds;
  }

  Future<void> _markInvalidOrders(
    MainDatabase db,
    List<String> invalidOrderIds,
  ) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await _updateInChunks(invalidOrderIds, (chunk) async {
        await (db.update(db.tableOrder)..where((t) => t.id.isIn(chunk))).write(
          TableOrderCompanion(
            isInvalid: const Value(true),
            updatedAt: Value(now),
          ),
        );
      });
    });
  }

  Future<void> _updateInChunks(
    List<String> ids,
    Future<void> Function(List<String> chunk) updater,
  ) async {
    if (ids.isEmpty) return;
    for (var i = 0; i < ids.length; i += _updateChunkSize) {
      final end = (i + _updateChunkSize < ids.length)
          ? i + _updateChunkSize
          : ids.length;
      await updater(ids.sublist(i, end));
    }
  }

  Map<String, dynamic> _buildOrderPayload({
    required Orders order,
    required List<OrderLines> lines,
    required List<OrderPayments> payments,
    required Map<String, PaymentMethods> paymentMethodById,
    required Map<String, List<OrderLineModifiers>> modifiersByLine,
    required Map<String, List<CommissionToOrderLineRels>> commissionsByLine,
    required List<PriceTierOrderLines> priceTiers,
    required List<PromoOrders> promoOrders,
    required Map<String, List<PromoOrderLines>> promoLinesByOrderAndPromo,
    required CouponOrders? coupon,
    required TableManagement? session,
  }) {
    // Separate combo_set_item children from top-level lines.
    final comboChildrenByParent = <String, List<OrderLines>>{};
    final mainLines = <OrderLines>[];
    for (final line in lines) {
      if (line.lineType == 'combo_set_item' && line.comboSetId != null) {
        comboChildrenByParent
            .putIfAbsent(line.comboSetId!, () => [])
            .add(line);
      } else {
        mainLines.add(line);
      }
    }

    // Table session timestamps per legacy spec.
    String? tableStartDateTime;
    String? tableEndDateTime;
    String? tableOverDateTime;
    if (session != null) {
      if (session.startedAt != null) {
        tableStartDateTime = _formatEpochIso(session.startedAt!);
      }
      final hasOvertime =
          session.duration != null &&
          session.duration! > 0 &&
          session.endedAt != null &&
          session.warningAt != null &&
          session.endedAt! > session.warningAt!;
      if (hasOvertime) {
        tableEndDateTime = _formatEpochIso(session.warningAt!);
        tableOverDateTime = _formatEpochIso(session.endedAt!);
      } else if (session.endedAt != null) {
        tableEndDateTime = _formatEpochIso(session.endedAt!);
      }
    }

    // Map LinkOrder (404) -> TokoLuna (2), voided -> cancelled.
    final orderSource = order.type == 404 ? 2 : order.type;
    final mappedStatus = order.status == 'voided' ? 'cancelled' : order.status;

    return <String, dynamic>{
      'transactionId': order.id,
      'transactionNumber': order.orderNumber,
      'transactionDate': _formatDateIso(order.orderDateTime ?? order.orderDate),
      'receiptNumber': order.receiptNumber,
      'customerId': order.customerId,
      'customerName': order.customerName,
      'customerEmail': order.customerEmail,
      'customerPhone': order.customerPhone,
      'salesTypeId': order.salesTypeId,
      'tableId': order.tableId,
      'tableStartDateTime': tableStartDateTime,
      'tableEndDateTime': tableEndDateTime,
      'tableOverDateTime': tableOverDateTime,
      'numberOfPax': order.numberOfPax ?? 1,
      'taxInclusive': order.taxInclusive ?? false,
      'subtotal': order.subTotal ?? 0,
      'discountId': order.discountId,
      'discountPercent': order.discountPercent ?? 0,
      'discountAmount': order.discountAmount ?? 0,
      'discountLoyaltyId': order.discountLoyaltyId,
      'discountLoyaltyPercent': order.discountLoyaltyPercent ?? 0,
      'discountLoyaltyAmount': order.discountLoyaltyAmount ?? 0,
      'membershipProgramId': order.membershipProgramId,
      'membershipLevelId': order.membershipLevelId,
      'membershipDiscountId': order.membershipDiscountId,
      'membershipDiscountPercent': order.membershipDiscountPercent ?? 0,
      'membershipDiscountValue': order.membershipDiscountAmount ?? 0,
      'serviceCharged': order.serviceCharged ?? false,
      'serviceChargeRate': order.serviceChargeRate ?? 0,
      'serviceChargeAmount': order.serviceChargeAmount ?? 0,
      'serviceChargeTaxId': order.serviceChargeTaxId,
      'taxed': order.taxed ?? false,
      'taxAmount': order.taxAmount ?? 0,
      'adjustmentAmount': order.adjustmentAmount ?? 0,
      'tips': order.tips ?? 0,
      'total': order.total ?? 0,
      'note': null,
      'customerNote': null,
      'createdByUserId': order.createdByUserId,
      'createdDate': _formatDateIso(order.createdDateTime),
      'paidByUserId': order.paidByUserId,
      'paymentDate': _formatDateIso(order.paymentDateTime ?? order.paymentDate),
      'cancelledByUserId': order.cancelledByUserId,
      'cancellationDate': _formatDateIso(
        order.cancellationDateTime ?? order.cancellationDate,
      ),
      'cancellationReason': order.cancellationReason,
      'tenderAmount': order.tenderAmount ?? 0,
      'changeAmount': order.changeAmount ?? 0,
      'status': mappedStatus,
      'orderSource': orderSource,
      'orderService': order.service,
      'lines': mainLines.map((ol) {
        final lineType = (ol.promoDiscountAmount ?? 0) > 0
            ? 'promo_discount'
            : (ol.lineType == 'promo' ? 'promo' : 'item');

        final lineModifiers = (modifiersByLine[ol.id] ?? const [])
            .map(
              (m) => <String, dynamic>{
                'modifierItemId': m.modifierItemId,
                'modifierId': m.modifierId,
                'productId': m.modifierItemProductId,
                'productVariantId': m.modifierItemProductVariantId,
                'description': m.description ?? m.modifierItemName ?? '',
                'qty': m.qty ?? 0,
                'unitPrice': m.price ?? 0,
              },
            )
            .toList();

        // Exact backend key spelling: `commisions` (single 's').
        final lineCommissions = (commissionsByLine[ol.id] ?? const [])
            .map(
              (c) => <String, dynamic>{
                'id': c.employeeId,
                'name': c.employeeName ?? '',
              },
            )
            .toList();

        final comboChildren = comboChildrenByParent[ol.id] ?? const [];
        final comboBySlot = <String, List<OrderLines>>{};
        for (final child in comboChildren) {
          final slotId = child.comboSetMenuId ?? '';
          comboBySlot.putIfAbsent(slotId, () => []).add(child);
        }

        final comboSets = comboBySlot.entries
            .map(
              (entry) => <String, dynamic>{
                'productComboSetSlotId': entry.key,
                'slotName': '',
                'items': entry.value
                    .map(
                      (child) => <String, dynamic>{
                        'productComboSetSlotItemId': child.id,
                        'productId': child.productId,
                        'productVariantId': child.productVariantId,
                        'qty': child.qty ?? 1,
                        'extraCharge': child.extraCharge ?? 0,
                        'description': child.description ?? '',
                        'modifierItems':
                            (modifiersByLine[child.id] ?? const [])
                                .map(
                                  (m) => <String, dynamic>{
                                    'modifierItemId': m.modifierItemId,
                                    'modifierId': m.modifierId,
                                    'productId': m.modifierItemProductId,
                                    'productVariantId':
                                        m.modifierItemProductVariantId,
                                    'description':
                                        m.description ??
                                        m.modifierItemName ??
                                        '',
                                    'qty': m.qty ?? 0,
                                    'unitPrice': m.price ?? 0,
                                  },
                                )
                                .toList(),
                      },
                    )
                    .toList(),
              },
            )
            .toList();

        return <String, dynamic>{
          'productId': ol.productId,
          'productVariantId': ol.productVariantId,
          'description': ol.description ?? '',
          'qty': ol.qty ?? 0,
          'unitPrice': ol.unitPrice ?? 0,
          'discountId': ol.discountId,
          'discountPercent': ol.discountPercent ?? 0,
          'discountAmount': ol.discountAmount ?? 0,
          'uomId': null,
          'serviceCharged': ol.serviceCharged ?? false,
          'taxId': ol.taxId,
          'taxed': ol.taxed ?? false,
          'note': ol.notes,
          'lineType': lineType,
          'isPromoReward': ol.isPromoReward,
          'promoId': ol.promoId,
          'promoDiscountPercent': ol.promoDiscountPercent ?? 0,
          'promoDiscountAmount': ol.promoDiscountAmount ?? 0,
          'thirdPartySync': ol.thirdPartySync,
          'createUserId': ol.createdByUserId,
          'createDateUtc': _formatDateIso(ol.createdDateTime),
          'lastEditUserId': ol.lastUpdateByUserId,
          'lastEditDateUtc': _formatDateIso(ol.lastUpdateDateTime),
          'cancelledByUserId': ol.cancelledByUserId,
          'cancelledDateUtc': _formatDateIso(ol.cancellationDateTime),
          'modifierItems': lineModifiers,
          'commisions': lineCommissions,
          'tieredPriceId': ol.priceTierId,
          'comboSets': comboSets,
        };
      }).toList(),
      'orderPayments': payments.map((p) {
        final pm = p.paymentMethodId != null
            ? paymentMethodById[p.paymentMethodId!]
            : null;
        return <String, dynamic>{
          'partnerId': p.partnerId,
          'partnerTransactionId': p.partnerTransactionId,
          'partnerPaymentMethodId': p.partnerPaymentMethodId,
          'partnerPaymentMethodName': p.partnerPaymentMethodName,
          'paymentMethodId': p.paymentMethodId,
          'paymentAccountId': p.paymentAccountId ?? pm?.paymentAccountId,
          'isDefaultCash': pm?.isDefaultCash ?? false,
          'referenceNumber': p.referenceNumber,
          'cardNumber': p.cardNumber,
          'cardHolder': p.cardHolder,
          'payerBankInfo': '',
          'depositId': p.depositId,
          'amount': p.paymentAmount ?? 0,
        };
      }).toList(),
      'shiftSessionId': order.shiftSessionId,
      'promoOrder': promoOrders.map((po) {
        final pLines =
            promoLinesByOrderAndPromo['${po.orderId}::${po.promoId}'] ??
            const <PromoOrderLines>[];
        return <String, dynamic>{
          'promoId': po.promoId,
          'orderId': po.orderId,
          'promoName': po.promoName,
          'promoType': po.promoType,
          'totalPromoAmountLines': po.totalPromoAmountLines ?? 0,
          'createDateUtc': _formatDateIso(po.createDateUtc),
          'promoOrderLine': pLines
              .map(
                (pol) => <String, dynamic>{
                  'promoId': pol.promoId,
                  'orderId': pol.orderId,
                  'promoName': pol.promoName,
                  'termType': pol.termType ?? 0,
                  'rewardType': pol.rewardType ?? 0,
                  'discountMode': pol.discountMode,
                  'discountValue': pol.discountValue ?? 0,
                  'productIdReward': pol.productIdReward,
                  'productName': pol.productName,
                  'productVariantIdReward': pol.productVariantIdReward,
                  'description': pol.description,
                  'qty': pol.qty ?? 0,
                  'totalPromoAmount': pol.totalPromoAmount ?? 0,
                  'createDateUtc': _formatDateIso(pol.createDateUtc),
                },
              )
              .toList(),
        };
      }).toList(),
      'coupon': coupon == null ? <String, dynamic>{} : _buildCouponMap(coupon),
      'tieredPrices': priceTiers
          .map(
            (pt) => <String, dynamic>{
              'tierId': pt.priceTierId,
              'productId': pt.productId,
              'name': pt.priceTierName,
              'minimumQty': pt.minimumQty ?? 0,
              'price': pt.price ?? 0,
            },
          )
          .toList(),
    };
  }

  Map<String, dynamic> _buildCouponMap(CouponOrders coupon) {
    List<dynamic> productReward = const [];
    final rawProducts = coupon.products;
    if (rawProducts != null && rawProducts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProducts);
        if (decoded is List) {
          productReward = decoded;
        }
      } catch (_) {}
    }

    return <String, dynamic>{
      'id': coupon.id,
      'orderId': coupon.orderId,
      'couponId': coupon.couponId,
      'couponCode': coupon.couponCode,
      'couponName': coupon.couponName,
      'giftType': coupon.giftType,
      'discountType': coupon.discountType,
      'discountPercent': coupon.discountPercent ?? 0,
      'discountAmount': coupon.discountAmount ?? 0,
      'productReward': productReward,
    };
  }

  Map<String, dynamic> _buildOrderLogPayload(OrderLogs log) {
    return <String, dynamic>{
      'id': log.id,
      'transactionId': log.transactionId,
      'transactionNumber': log.transactionNumber,
      'transactionDate': _formatDateIso(log.transactionDate),
      'receiptNumber': log.receiptNumber,
      'customerId': log.customerId,
      'customerName': log.customerName,
      'salesTypeId': log.salesTypeId,
      'tableId': log.tableId,
      'numberOfPax': log.numberOfPax,
      'productId': log.productId,
      'productVariantId': log.productVariantId,
      'description': log.description,
      'qty': log.qty,
      'unitPrice': log.unitPrice,
      'totalLine': log.totalLine,
      'totalOrder': log.totalOrder,
      'createdByUserId': log.createdByUserId,
      'createdDate': _formatDateIso(log.createdDate),
      'cancelledByUserId': log.cancelledByUserId,
      'cancellationDate': _formatDateIso(log.cancellationDate),
      'cancellationReason': log.cancellationReason,
      'isSync': log.isSync,
      'createdAt': _formatDateIso(log.createdAt),
      'updatedAt': _formatDateIso(log.updatedAt),
    };
  }

  String? _formatDateIso(DateTime? dt) => dt?.toUtc().toIso8601String();

  String _formatEpochIso(int epoch) {
    final ms = epoch < 1000000000000 ? epoch * 1000 : epoch;
    return DateTime.fromMillisecondsSinceEpoch(
      ms,
      isUtc: true,
    ).toIso8601String();
  }
}
