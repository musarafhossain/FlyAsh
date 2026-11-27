import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';
import '../../sales/domain/sale_summary.dart';

/// Every home-screen number from one call (GET /dashboard).
@immutable
class DashboardData {
  const DashboardData({
    required this.date,
    required this.todaySalesAmount,
    required this.todaySalesCount,
    required this.totalDue,
    required this.deliveriesToday,
    required this.presentToday,
    required this.laboursTotal,
    required this.monthExpenses,
    this.monthPurchases = '0.00',
    this.supplierDue = '0.00',
    this.recentSales = const [],
  });

  /// The factory's today.
  final String date;
  final String todaySalesAmount;
  final int todaySalesCount;
  final String totalDue;
  final int deliveriesToday;
  final int presentToday;
  final int laboursTotal;
  final String monthExpenses;

  /// Raw material bought this month (purchase totals, by purchase date).
  final String monthPurchases;

  /// What the factory still owes its suppliers (all purchases).
  final String supplierDue;

  /// The last 5 sales.
  final List<SaleSummary> recentSales;

  factory DashboardData.fromJson(Json json) {
    final today = json['today_sales'] as Json? ?? const {};
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    String m(Object? v) => '${v ?? '0.00'}';
    return DashboardData(
      date: json['date'] as String? ?? '',
      todaySalesAmount: m(today['amount']),
      todaySalesCount: n(today['count']),
      totalDue: m(json['total_due']),
      deliveriesToday: n(json['deliveries_today']),
      presentToday: n(json['present_today']),
      laboursTotal: n(json['labours_total']),
      monthExpenses: m(json['month_expenses']),
      monthPurchases: m(json['month_purchases']),
      supplierDue: m(json['supplier_due']),
      recentSales: [
        for (final s in (json['recent_sales'] as List<Object?>? ?? const []))
          SaleSummary.fromJson(s! as Json),
      ],
    );
  }
}

/// Dashboard API. Throws a `Failure` on error.
abstract interface class DashboardRepository {
  Future<DashboardData> get();
}
