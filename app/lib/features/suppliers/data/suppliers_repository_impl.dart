import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../../purchases/domain/purchase.dart';
import '../domain/supplier.dart';

class SuppliersRepositoryImpl implements SuppliersRepository {
  SuppliersRepositoryImpl(this._api);

  final ApiClient _api;

  static Supplier _supplier(Object? d) => Supplier.fromJson(d as Json);

  @override
  Future<Paginated<Supplier>> list({
    int page = 1,
    String? search,
    bool? hasDue,
    bool? active,
  }) => _api.getPage(
    '/suppliers',
    page: page,
    query: {'search': search?.trim(), 'has_due': hasDue, 'active': active},
    item: Supplier.fromJson,
  );

  @override
  Future<Supplier> get(String id) async =>
      (await _api.get('/suppliers/$id', parse: _supplier)).data;

  @override
  Future<Supplier> create(SupplierInput input) async {
    final res = await _api.post(
      '/suppliers',
      body: input.toJson(),
      parse: _supplier,
    );
    return res.data;
  }

  @override
  Future<Supplier> update(String id, SupplierInput input) async {
    final res = await _api.put(
      '/suppliers/$id',
      body: input.toJson(),
      parse: _supplier,
    );
    return res.data;
  }

  @override
  Future<(Supplier, String)> setActive(String id, bool active) async {
    final res = await _api.patch(
      '/suppliers/$id/status',
      body: {'is_active': active},
      parse: _supplier,
    );
    return (res.data, res.message);
  }

  @override
  Future<String> delete(String id) async =>
      (await _api.delete('/suppliers/$id', parse: (d) => d)).message;

  @override
  Future<Paginated<PurchaseSummary>> purchases(String id, {int page = 1}) =>
      _api.getPage(
        '/suppliers/$id/purchases',
        page: page,
        item: PurchaseSummary.fromJson,
      );
}

final suppliersRepositoryProvider = Provider<SuppliersRepository>(
  (ref) => SuppliersRepositoryImpl(ref.watch(apiClientProvider)),
);
