import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';

/// A raw material the factory buys (fly ash, cement, sand…), with a default
/// price. Money stays a string ("4.50") as sent by the API.
@immutable
class RawMaterial {
  const RawMaterial({
    required this.id,
    required this.name,
    required this.defaultPrice,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String defaultPrice;
  final bool isActive;

  /// A copy with another active state (for optimistic updates).
  RawMaterial withActive(bool active) => RawMaterial(
    id: id,
    name: name,
    defaultPrice: defaultPrice,
    isActive: active,
  );

  factory RawMaterial.fromJson(Json json) => RawMaterial(
    id: idOf(json['id']),
    name: json['name'] as String? ?? '',
    defaultPrice: '${json['default_price'] ?? '0'}',
    isActive: json['is_active'] as bool? ?? true,
  );
}

/// What the form sends for a new or edited raw material.
@immutable
class RawMaterialInput {
  const RawMaterialInput({required this.name, required this.defaultPrice});

  final String name;

  /// Decimal string, e.g. "6.50" (never a double).
  final String defaultPrice;

  Json toJson() => {'name': name.trim(), 'default_price': defaultPrice};
}

/// Raw materials API (07-API §16). Methods throw a `Failure` on error.
abstract interface class RawMaterialsRepository {
  /// GET /raw-materials?page&limit&search&active (active first, then by name)
  Future<Paginated<RawMaterial>> list({
    int page = 1,
    String? search,
    bool? active,
  });

  Future<RawMaterial> get(String id);

  Future<RawMaterial> create(RawMaterialInput input);

  Future<RawMaterial> update(String id, RawMaterialInput input);

  /// PATCH /raw-materials/:id/status → (raw material, message)
  Future<(RawMaterial, String)> setActive(String id, bool active);

  /// DELETE /raw-materials/:id → message. 409 when used in purchases.
  Future<String> delete(String id);
}
