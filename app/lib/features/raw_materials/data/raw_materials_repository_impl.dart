import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../domain/raw_material.dart';

class RawMaterialsRepositoryImpl implements RawMaterialsRepository {
  RawMaterialsRepositoryImpl(this._api);

  final ApiClient _api;

  static RawMaterial _rawMaterial(Object? d) => RawMaterial.fromJson(d as Json);

  @override
  Future<Paginated<RawMaterial>> list({
    int page = 1,
    String? search,
    bool? active,
  }) => _api.getPage(
    '/raw-materials',
    page: page,
    query: {'search': search?.trim(), 'active': active},
    item: RawMaterial.fromJson,
  );

  @override
  Future<RawMaterial> get(String id) async =>
      (await _api.get('/raw-materials/$id', parse: _rawMaterial)).data;

  @override
  Future<RawMaterial> create(RawMaterialInput input) async => (await _api.post(
    '/raw-materials',
    body: input.toJson(),
    parse: _rawMaterial,
  )).data;

  @override
  Future<RawMaterial> update(String id, RawMaterialInput input) async =>
      (await _api.put(
        '/raw-materials/$id',
        body: input.toJson(),
        parse: _rawMaterial,
      )).data;

  @override
  Future<(RawMaterial, String)> setActive(String id, bool active) async {
    final res = await _api.patch(
      '/raw-materials/$id/status',
      body: {'is_active': active},
      parse: _rawMaterial,
    );
    return (res.data, res.message);
  }

  @override
  Future<String> delete(String id) async =>
      (await _api.delete('/raw-materials/$id', parse: (d) => d)).message;
}

final rawMaterialsRepositoryProvider = Provider<RawMaterialsRepository>(
  (ref) => RawMaterialsRepositoryImpl(ref.watch(apiClientProvider)),
);
