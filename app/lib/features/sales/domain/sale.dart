import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';
import '../../../core/utils/dates.dart';
import 'sale_summary.dart';

/// One line of a sale: a snapshot of the product at sale time.
@immutable
class SaleItem {
  const SaleItem({
    this.id = '',
    this.productId,
    required this.productName,
    required this.quantity,
    this.deliveredQuantity = '0',
    required this.unitPrice,
    required this.lineTotal,
  });

  final String id;
  final String? productId;
  final String productName;
  final String quantity;

  /// How much of [quantity] the deliveries carried so far.
  final String deliveredQuantity;
  final String unitPrice;
  final String lineTotal;

  /// Quantity still to deliver (never below zero).
  Decimal get remaining {
    final r =
        (Decimal.tryParse(quantity) ?? Decimal.zero) -
        (Decimal.tryParse(deliveredQuantity) ?? Decimal.zero);
    return r < Decimal.zero ? Decimal.zero : r;
  }

  factory SaleItem.fromJson(Json json) => SaleItem(
    id: idOrNull(json['id']) ?? '',
    productId: idOrNull(json['product_id']),
    productName: json['product_name'] as String? ?? '',
    quantity: '${json['quantity'] ?? '0'}',
    deliveredQuantity: '${json['delivered_quantity'] ?? '0'}',
    unitPrice: '${json['unit_price'] ?? '0'}',
    lineTotal: '${json['line_total'] ?? '0'}',
  );
}

/// Money received for a sale.
@immutable
class SalePayment {
  const SalePayment({
    required this.id,
    required this.amount,
    required this.paymentDate,
    required this.method,
    this.note,
    this.createdBy,
  });

  final String id;
  final String amount;
  final String paymentDate;

  /// cash | upi | bank | cheque | other
  final String method;
  final String? note;
  final String? createdBy;

  factory SalePayment.fromJson(Json json) => SalePayment(
    id: idOf(json['id']),
    amount: '${json['amount'] ?? '0'}',
    paymentDate: json['payment_date'] as String? ?? '',
    method: json['method'] as String? ?? 'cash',
    note: json['note'] as String?,
    createdBy: (json['created_by'] as Json?)?['name'] as String?,
  );
}

/// How much of one sale item a delivery carried.
@immutable
class SaleDeliveryItem {
  const SaleDeliveryItem({
    required this.saleItemId,
    required this.quantity,
    required this.lineTotal,
  });

  final String saleItemId;
  final String quantity;
  final String lineTotal;

  factory SaleDeliveryItem.fromJson(Json json) => SaleDeliveryItem(
    saleItemId: idOf(json['sale_item_id']),
    quantity: '${json['quantity'] ?? '0'}',
    lineTotal: '${json['line_total'] ?? '0'}',
  );
}

/// One (partial) delivery of a booking: a date, the quantities and a note.
@immutable
class SaleDelivery {
  const SaleDelivery({
    required this.id,
    required this.deliveredDate,
    required this.amount,
    this.note,
    this.createdBy,
    this.items = const [],
  });

  final String id;
  final String deliveredDate;

  /// This delivery's share of the sale total (with tax).
  final String amount;
  final String? note;
  final String? createdBy;
  final List<SaleDeliveryItem> items;

  factory SaleDelivery.fromJson(Json json) => SaleDelivery(
    id: idOf(json['id']),
    deliveredDate: json['delivered_date'] as String? ?? '',
    amount: '${json['amount'] ?? '0'}',
    note: json['note'] as String?,
    createdBy: (json['created_by'] as Json?)?['name'] as String?,
    items: [
      for (final i in (json['items'] as List<Object?>? ?? const []))
        SaleDeliveryItem.fromJson(i! as Json),
    ],
  );
}

/// A full sale (GET /sales/:id): the list fields plus customer address,
/// money breakdown, items and payments.
@immutable
class Sale {
  const Sale({
    required this.summary,
    this.deliveredDate,
    this.deliveryAddress,
    this.customerAddress,
    required this.subtotal,
    required this.transportCharge,
    required this.discount,
    this.taxPercent = '0',
    this.taxAmount = '0',
    this.notes,
    this.createdBy,
    this.items = const [],
    this.payments = const [],
    this.deliveries = const [],
  });

  final SaleSummary summary;
  final String? deliveredDate;
  final String? deliveryAddress;
  final String? customerAddress;
  final String subtotal;
  final String transportCharge;
  final String discount;

  /// Tax as a percent of (subtotal + transport − discount), e.g. "5.00".
  final String taxPercent;
  final String taxAmount;
  final String? notes;
  final String? createdBy;
  final List<SaleItem> items;
  final List<SalePayment> payments;

  /// Deliveries of a booking, newest first.
  final List<SaleDelivery> deliveries;

  String get id => summary.id;

  /// True for "0.00" (to hide empty lines such as no transport charge).
  static bool isZeroAmount(String v) =>
      (Decimal.tryParse(v) ?? Decimal.zero) == Decimal.zero;

  factory Sale.fromJson(Json json) => Sale(
    summary: SaleSummary.fromJson(json),
    deliveredDate: json['delivered_date'] as String?,
    deliveryAddress: json['delivery_address'] as String?,
    customerAddress: (json['customer'] as Json?)?['address'] as String?,
    subtotal: '${json['subtotal'] ?? '0'}',
    transportCharge: '${json['transport_charge'] ?? '0'}',
    discount: '${json['discount'] ?? '0'}',
    taxPercent: '${json['tax_percent'] ?? '0'}',
    taxAmount: '${json['tax_amount'] ?? '0'}',
    notes: json['notes'] as String?,
    createdBy: (json['created_by'] as Json?)?['name'] as String?,
    items: [
      for (final i in (json['items'] as List<Object?>? ?? const []))
        SaleItem.fromJson(i! as Json),
    ],
    payments: [
      for (final p in (json['payments'] as List<Object?>? ?? const []))
        SalePayment.fromJson(p! as Json),
    ],
    deliveries: [
      for (final d in (json['deliveries'] as List<Object?>? ?? const []))
        SaleDelivery.fromJson(d! as Json),
    ],
  );
}

/// Sales list filters (07-API GET /sales).
@immutable
class SaleFilter {
  const SaleFilter({
    this.search,
    this.type,
    this.status,
    this.range = const DateRange(),
    this.preset,
  });

  final String? search;

  /// instant | booking (null = all)
  final String? type;

  /// paid | partial | due | booked | delivered | cancelled (null = all)
  final String? status;
  final DateRange range;

  /// Which quick choice made [range] (null = any date).
  final DatePreset? preset;

  /// Filters chosen in the filter sheet (not search or the type tabs).
  int get activeCount => (status != null ? 1 : 0) + (range.isEmpty ? 0 : 1);

  SaleFilter copyWith({
    String? search,
    String? Function()? type,
    String? Function()? status,
    DateRange? range,
    DatePreset? Function()? preset,
  }) => SaleFilter(
    search: search ?? this.search,
    type: type != null ? type() : this.type,
    status: status != null ? status() : this.status,
    range: range ?? this.range,
    preset: preset != null ? preset() : this.preset,
  );
}

/// One line the sale form sends. Money and quantity are decimal strings.
@immutable
class SaleItemInput {
  const SaleItemInput({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final String quantity;
  final String unitPrice;

  Json toJson() => {
    'product_id': productId,
    'quantity': quantity,
    'unit_price': unitPrice,
  };
}

/// A new customer created together with the sale.
@immutable
class NewCustomerInput {
  const NewCustomerInput({
    required this.name,
    required this.phone,
    this.address,
  });

  final String name;

  /// Empty = no phone (optional; sent as null).
  final String phone;
  final String? address;

  Json toJson() => {
    'name': name.trim(),
    'phone': phone.trim().isEmpty ? null : phone.trim(),
    'address': address,
  };
}

/// Money received (with a new sale, or later on the sale detail page).
@immutable
class PaymentInput {
  const PaymentInput({
    required this.amount,
    this.method = 'cash',
    this.note,
    this.paymentDate,
  });

  final String amount;

  /// cash | upi | bank | other
  final String method;
  final String? note;

  /// Null = today (only for payments added later).
  final String? paymentDate;

  Json toJson() => {
    'amount': amount,
    'method': method,
    'note': note,
    'payment_date': ?paymentDate,
  };
}

/// One (partial) delivery of a booking (POST /sales/:id/deliveries).
@immutable
class DeliveryInput {
  const DeliveryInput({this.deliveredDate, this.note, required this.items});

  /// Null = today.
  final String? deliveredDate;
  final String? note;

  /// (sale item id, quantity) pairs; zero quantities are left out.
  final List<(String, String)> items;

  Json toJson() => {
    'delivered_date': ?deliveredDate,
    'note': note,
    'items': [
      for (final (id, qty) in items) {'sale_item_id': id, 'quantity': qty},
    ],
  };
}

/// What the sale form sends (POST /sales; PUT without type and payment).
@immutable
class SaleInput {
  const SaleInput({
    required this.type,
    this.customerId,
    this.newCustomer,
    required this.saleDate,
    this.deliveryDate,
    this.deliveryAddress,
    required this.items,
    this.transportCharge = '0',
    this.discount = '0',
    this.taxPercent = '0',
    this.payment,
    this.notes,
  });

  /// instant | booking
  final String type;
  final String? customerId;
  final NewCustomerInput? newCustomer;
  final String saleDate;
  final String? deliveryDate;
  final String? deliveryAddress;
  final List<SaleItemInput> items;
  final String transportCharge;
  final String discount;

  /// Percent, e.g. "5" or "0".
  final String taxPercent;
  final PaymentInput? payment;
  final String? notes;

  Json toJson({bool forEdit = false}) => {
    if (!forEdit) 'type': type,
    'customer_id': ?customerId,
    if (newCustomer != null) 'new_customer': newCustomer!.toJson(),
    'sale_date': saleDate,
    if (type == 'booking') 'delivery_date': deliveryDate,
    'delivery_address': type == 'booking' ? deliveryAddress : null,
    'items': [for (final i in items) i.toJson()],
    'transport_charge': transportCharge,
    'discount': discount,
    'tax_percent': taxPercent,
    if (!forEdit && payment != null) 'payment': payment!.toJson(),
    'notes': notes,
  };
}

/// Sales API (07-API §9). Methods throw a `Failure` on error; actions return
/// the updated sale and the server message.
abstract interface class SalesRepository {
  /// GET /sales?page&search&type&status&from&to (newest sale date first)
  Future<Paginated<SaleSummary>> list({int page = 1, SaleFilter filter});

  /// GET /sales/:id
  Future<Sale> get(String id);

  /// GET /sales/upcoming-deliveries (booked, by delivery date, overdue first)
  Future<Paginated<SaleSummary>> upcoming({int page = 1});

  /// POST /sales
  Future<(Sale, String)> create(SaleInput input);

  /// PUT /sales/:id (items replaced, totals recalculated)
  Future<(Sale, String)> update(String id, SaleInput input);

  /// DELETE /sales/:id (soft delete) → message
  Future<String> delete(String id);

  /// POST /sales/:id/deliver
  Future<(Sale, String)> deliver(String id, {String? deliveredDate});

  /// POST /sales/:id/deliveries (one partial delivery of a booking)
  Future<(Sale, String)> addDelivery(String id, DeliveryInput input);

  /// DELETE /sales/:id/deliveries/:deliveryId
  Future<(Sale, String)> deleteDelivery(String id, String deliveryId);

  /// POST /sales/:id/close (ends a booking at what was delivered)
  Future<(Sale, String)> close(String id);

  /// POST /sales/:id/cancel (booked, without payments)
  Future<(Sale, String)> cancel(String id);

  /// POST /sales/:id/payments
  Future<(Sale, String)> addPayment(String id, PaymentInput payment);

  /// DELETE /sales/:id/payments/:paymentId
  Future<(Sale, String)> deletePayment(String id, String paymentId);
}
