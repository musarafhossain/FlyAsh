import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';
import '../../purchases/domain/purchase.dart';

/// A raw material supplier with their purchase totals (07-API §15).
@immutable
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    this.address,
    this.notes,
    this.isActive = true,
    this.totalPurchases = '0.00',
    this.totalPaid = '0.00',
    this.totalDue = '0.00',
    this.purchasesCount = 0,
  });

  final String id;
  final String name;

  /// "" when the supplier has no phone (it is optional).
  final String phone;
  final String? address;
  final String? notes;
  final bool isActive;
  final String totalPurchases;
  final String totalPaid;

  /// What the factory still owes this supplier.
  final String totalDue;
  final int purchasesCount;

  bool get hasPhone => phone.isNotEmpty;

  bool get hasDue =>
      (Decimal.tryParse(totalDue) ?? Decimal.zero) > Decimal.zero;

  /// A copy with another active state (for optimistic updates).
  Supplier withActive(bool active) => Supplier(
    id: id,
    name: name,
    phone: phone,
    address: address,
    notes: notes,
    isActive: active,
    totalPurchases: totalPurchases,
    totalPaid: totalPaid,
    totalDue: totalDue,
    purchasesCount: purchasesCount,
  );

  factory Supplier.fromJson(Json json) => Supplier(
    id: idOf(json['id']),
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    address: json['address'] as String?,
    notes: json['notes'] as String?,
    isActive: json['is_active'] as bool? ?? true,
    totalPurchases: '${json['total_purchases'] ?? '0.00'}',
    totalPaid: '${json['total_paid'] ?? '0.00'}',
    totalDue: '${json['total_due'] ?? '0.00'}',
    purchasesCount: (json['purchases_count'] as num?)?.toInt() ?? 0,
  );
}

/// What the form sends for a new or edited supplier.
@immutable
class SupplierInput {
  const SupplierInput({
    required this.name,
    required this.phone,
    this.address,
    this.notes,
  });

  final String name;

  /// Empty = no phone (sent as null).
  final String phone;
  final String? address;
  final String? notes;

  Json toJson() => {
    'name': name.trim(),
    'phone': phone.trim().isEmpty ? null : phone.trim(),
    'address': address,
    'notes': notes,
  };
}

/// Suppliers API (07-API §15). Methods throw a `Failure` on error.
/// A duplicate phone is a `ValidationFailure` whose `data` has
/// `existing_supplier_id` (the app offers to open that supplier).
abstract interface class SuppliersRepository {
  /// GET /suppliers?page&search&has_due&active (newest first; with
  /// has_due=true sorted by highest due)
  Future<Paginated<Supplier>> list({
    int page = 1,
    String? search,
    bool? hasDue,
    bool? active,
  });

  Future<Supplier> get(String id);

  Future<Supplier> create(SupplierInput input);

  Future<Supplier> update(String id, SupplierInput input);

  /// PATCH /suppliers/:id/status → (supplier, message)
  Future<(Supplier, String)> setActive(String id, bool active);

  /// DELETE /suppliers/:id → message. 409 when they have purchases.
  Future<String> delete(String id);

  /// GET /suppliers/:id/purchases?page
  Future<Paginated<PurchaseSummary>> purchases(String id, {int page = 1});
}
