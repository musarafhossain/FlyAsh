import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';
import '../../../core/utils/dates.dart';
import '../../sales/domain/sale.dart' show PaymentInput;

export '../../sales/domain/sale.dart' show PaymentInput;

/// A purchase as a list row (07-API §17).
@immutable
class PurchaseSummary {
  const PurchaseSummary({
    required this.id,
    required this.purchaseNo,
    required this.purchaseDate,
    required this.total,
    required this.paidAmount,
    required this.dueAmount,
    required this.paymentStatus,
    this.supplierId,
    this.supplierName,
    this.supplierPhone,
  });

  final String id;

  /// e.g. "PUR-000001"
  final String purchaseNo;
  final String purchaseDate;
  final String total;
  final String paidAmount;
  final String dueAmount;

  /// paid | partial | due
  final String paymentStatus;
  final String? supplierId;
  final String? supplierName;
  final String? supplierPhone;

  bool get hasDue =>
      (Decimal.tryParse(dueAmount) ?? Decimal.zero) > Decimal.zero;

  factory PurchaseSummary.fromJson(Json json) {
    final supplier = json['supplier'] as Json?;
    return PurchaseSummary(
      id: idOf(json['id']),
      purchaseNo: json['purchase_no'] as String? ?? '',
      purchaseDate: json['purchase_date'] as String? ?? '',
      total: '${json['total'] ?? '0'}',
      paidAmount: '${json['paid_amount'] ?? '0'}',
      dueAmount: '${json['due_amount'] ?? '0'}',
      paymentStatus: json['payment_status'] as String? ?? 'due',
      supplierId: idOrNull(json['supplier_id']) ?? idOrNull(supplier?['id']),
      supplierName: supplier?['name'] as String?,
      supplierPhone: supplier?['phone'] as String?,
    );
  }
}

/// One line of a purchase: a snapshot of the raw material at purchase time.
/// The quantity is a plain number (no unit).
@immutable
class PurchaseItem {
  const PurchaseItem({
    this.id = '',
    this.rawMaterialId,
    required this.rawMaterialName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String id;
  final String? rawMaterialId;
  final String rawMaterialName;
  final String quantity;
  final String unitPrice;
  final String lineTotal;

  factory PurchaseItem.fromJson(Json json) => PurchaseItem(
    id: idOrNull(json['id']) ?? '',
    rawMaterialId: idOrNull(json['raw_material_id']),
    rawMaterialName: json['raw_material_name'] as String? ?? '',
    quantity: '${json['quantity'] ?? '0'}',
    unitPrice: '${json['unit_price'] ?? '0'}',
    lineTotal: '${json['line_total'] ?? '0'}',
  );
}

/// Money paid to the supplier for a purchase.
@immutable
class PurchasePayment {
  const PurchasePayment({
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

  factory PurchasePayment.fromJson(Json json) => PurchasePayment(
    id: idOf(json['id']),
    amount: '${json['amount'] ?? '0'}',
    paymentDate: json['payment_date'] as String? ?? '',
    method: json['method'] as String? ?? 'cash',
    note: json['note'] as String?,
    createdBy: (json['created_by'] as Json?)?['name'] as String?,
  );
}

/// The full purchase (GET /purchases/:id).
@immutable
class Purchase {
  const Purchase({
    required this.summary,
    this.supplierAddress,
    required this.subtotal,
    required this.transportCharge,
    required this.discount,
    this.taxPercent = '0',
    this.taxAmount = '0',
    this.notes,
    this.createdBy,
    this.items = const [],
    this.payments = const [],
  });

  final PurchaseSummary summary;
  final String? supplierAddress;
  final String subtotal;
  final String transportCharge;
  final String discount;

  /// Tax as a percent of (subtotal + transport − discount), e.g. "5.00".
  final String taxPercent;
  final String taxAmount;
  final String? notes;
  final String? createdBy;
  final List<PurchaseItem> items;

  /// Newest first.
  final List<PurchasePayment> payments;

  String get id => summary.id;

  /// True for "0.00" (to hide empty lines such as no transport charge).
  static bool isZeroAmount(String v) =>
      (Decimal.tryParse(v) ?? Decimal.zero) == Decimal.zero;

  factory Purchase.fromJson(Json json) => Purchase(
    summary: PurchaseSummary.fromJson(json),
    supplierAddress: (json['supplier'] as Json?)?['address'] as String?,
    subtotal: '${json['subtotal'] ?? '0'}',
    transportCharge: '${json['transport_charge'] ?? '0'}',
    discount: '${json['discount'] ?? '0'}',
    taxPercent: '${json['tax_percent'] ?? '0'}',
    taxAmount: '${json['tax_amount'] ?? '0'}',
    notes: json['notes'] as String?,
    createdBy: (json['created_by'] as Json?)?['name'] as String?,
    items: [
      for (final i in (json['items'] as List<Object?>? ?? const []))
        PurchaseItem.fromJson(i! as Json),
    ],
    payments: [
      for (final p in (json['payments'] as List<Object?>? ?? const []))
        PurchasePayment.fromJson(p! as Json),
    ],
  );
}

/// Total, paid and due over every purchase matching the list filters.
@immutable
class PurchaseTotals {
  const PurchaseTotals({
    this.total = '0.00',
    this.paid = '0.00',
    this.due = '0.00',
  });

  final String total;
  final String paid;
  final String due;

  factory PurchaseTotals.fromJson(Json? json) => PurchaseTotals(
    total: '${json?['total'] ?? '0.00'}',
    paid: '${json?['paid'] ?? '0.00'}',
    due: '${json?['due'] ?? '0.00'}',
  );
}

/// One page of purchases plus the totals of all matching purchases.
@immutable
class PurchasePage {
  const PurchasePage(this.page, this.totals);

  final Paginated<PurchaseSummary> page;
  final PurchaseTotals totals;
}

/// Purchases list filters (07-API GET /purchases).
@immutable
class PurchaseFilter {
  const PurchaseFilter({
    this.search,
    this.supplierId,
    this.paymentStatus,
    this.range = const DateRange(),
    this.preset,
  });

  final String? search;
  final String? supplierId;

  /// paid | partial | due (null = all)
  final String? paymentStatus;
  final DateRange range;

  /// Which quick choice made [range] (null = any date).
  final DatePreset? preset;

  /// Filters chosen in the filter sheet (not search).
  int get activeCount =>
      (paymentStatus != null ? 1 : 0) + (range.isEmpty ? 0 : 1);

  PurchaseFilter copyWith({
    String? search,
    String? Function()? supplierId,
    String? Function()? paymentStatus,
    DateRange? range,
    DatePreset? Function()? preset,
  }) => PurchaseFilter(
    search: search ?? this.search,
    supplierId: supplierId != null ? supplierId() : this.supplierId,
    paymentStatus: paymentStatus != null ? paymentStatus() : this.paymentStatus,
    range: range ?? this.range,
    preset: preset != null ? preset() : this.preset,
  );
}

/// One line the purchase form sends. Money and quantity are decimal strings.
@immutable
class PurchaseItemInput {
  const PurchaseItemInput({
    required this.rawMaterialId,
    required this.quantity,
    required this.unitPrice,
  });

  final String rawMaterialId;
  final String quantity;
  final String unitPrice;

  Json toJson() => {
    'raw_material_id': rawMaterialId,
    'quantity': quantity,
    'unit_price': unitPrice,
  };
}

/// A new supplier created together with the purchase.
@immutable
class NewSupplierInput {
  const NewSupplierInput({required this.name, required this.phone});

  final String name;

  /// Empty = no phone (optional; sent as null).
  final String phone;

  Json toJson() => {
    'name': name.trim(),
    'phone': phone.trim().isEmpty ? null : phone.trim(),
  };
}

/// What the purchase form sends (POST /purchases; PUT without payment).
@immutable
class PurchaseInput {
  const PurchaseInput({
    this.supplierId,
    this.newSupplier,
    required this.purchaseDate,
    required this.items,
    this.transportCharge = '0',
    this.discount = '0',
    this.taxPercent = '0',
    this.payment,
    this.notes,
  });

  final String? supplierId;
  final NewSupplierInput? newSupplier;
  final String purchaseDate;
  final List<PurchaseItemInput> items;
  final String transportCharge;
  final String discount;

  /// Percent, e.g. "5" or "0".
  final String taxPercent;
  final PaymentInput? payment;
  final String? notes;

  Json toJson({bool forEdit = false}) => {
    'supplier_id': ?supplierId,
    if (newSupplier != null) 'new_supplier': newSupplier!.toJson(),
    'purchase_date': purchaseDate,
    'items': [for (final i in items) i.toJson()],
    'transport_charge': transportCharge,
    'discount': discount,
    'tax_percent': taxPercent,
    if (!forEdit && payment != null) 'payment': payment!.toJson(),
    'notes': notes,
  };
}

/// Purchases API (07-API §17). Methods throw a `Failure` on error; actions
/// return the updated purchase and the server message.
abstract interface class PurchasesRepository {
  /// GET /purchases?page&search&supplier_id&payment_status&from&to
  /// (newest purchase date first) with the totals of all matching purchases.
  Future<PurchasePage> list({int page = 1, PurchaseFilter filter});

  /// GET /purchases/:id
  Future<Purchase> get(String id);

  /// POST /purchases
  Future<(Purchase, String)> create(PurchaseInput input);

  /// PUT /purchases/:id (items replaced, totals recalculated)
  Future<(Purchase, String)> update(String id, PurchaseInput input);

  /// DELETE /purchases/:id (soft delete) → message
  Future<String> delete(String id);

  /// POST /purchases/:id/payments
  Future<(Purchase, String)> addPayment(String id, PaymentInput payment);

  /// DELETE /purchases/:id/payments/:paymentId
  Future<(Purchase, String)> deletePayment(String id, String paymentId);
}
