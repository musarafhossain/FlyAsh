import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../domain/purchase.dart';

class PurchasesRepositoryImpl implements PurchasesRepository {
  PurchasesRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<PurchasePage> list({
    int page = 1,
    PurchaseFilter filter = const PurchaseFilter(),
  }) async {
    final result = await _api.getPage(
      '/purchases',
      page: page,
      query: {
        'search': filter.search?.trim(),
        'supplier_id': filter.supplierId,
        'payment_status': filter.paymentStatus,
        'from': filter.range.from,
        'to': filter.range.to,
      },
      item: PurchaseSummary.fromJson,
    );
    return PurchasePage(
      result,
      PurchaseTotals.fromJson(result.extra['summary'] as Json?),
    );
  }

  @override
  Future<Purchase> get(String id) async => (await _api.get(
    '/purchases/$id',
    parse: (d) => Purchase.fromJson(d as Json),
  )).data;

  static Purchase _purchase(Object? d) => Purchase.fromJson(d as Json);

  (Purchase, String) _pair(ApiResponse<Purchase> r) => (r.data, r.message);

  @override
  Future<(Purchase, String)> create(PurchaseInput input) async => _pair(
    await _api.post('/purchases', body: input.toJson(), parse: _purchase),
  );

  @override
  Future<(Purchase, String)> update(String id, PurchaseInput input) async =>
      _pair(
        await _api.put(
          '/purchases/$id',
          body: input.toJson(forEdit: true),
          parse: _purchase,
        ),
      );

  @override
  Future<String> delete(String id) async =>
      (await _api.delete('/purchases/$id', parse: (d) => d)).message;

  @override
  Future<(Purchase, String)> addPayment(
    String id,
    PaymentInput payment,
  ) async => _pair(
    await _api.post(
      '/purchases/$id/payments',
      body: payment.toJson(),
      parse: _purchase,
    ),
  );

  @override
  Future<(Purchase, String)> deletePayment(String id, String paymentId) async =>
      _pair(
        await _api.delete(
          '/purchases/$id/payments/$paymentId',
          parse: _purchase,
        ),
      );
}

final purchasesRepositoryProvider = Provider<PurchasesRepository>(
  (ref) => PurchasesRepositoryImpl(ref.watch(apiClientProvider)),
);
