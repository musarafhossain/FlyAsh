import 'package:flutter/foundation.dart';

import '../../../core/network/api_response.dart';
import '../../../core/utils/dates.dart';

/// Reports = the net profit report (03-AppFlow §9, changed on 2026-11-16:
/// the other five reports were removed from the app), plus the quantity
/// sold of each product in the same period (added 2026-11-29).

/// Period chips of the report.
enum ReportPeriod {
  today,
  last7Days,
  thisMonth,
  lastMonth,
  last3Months,
  thisYear,
  custom,
}

/// The range of a preset, from the factory's [today].
DateRange reportRange(ReportPeriod p, String today) => switch (p) {
  ReportPeriod.today => DateRange.preset(DatePreset.today, today),
  // Today and the 6 days before (a calendar week would be only "today" on
  // a Monday).
  ReportPeriod.last7Days => DateRange(from: Ymd.addDays(today, -6), to: today),
  ReportPeriod.thisMonth => DateRange.preset(DatePreset.thisMonth, today),
  ReportPeriod.lastMonth => DateRange.preset(DatePreset.lastMonth, today),
  // This month and the 2 before, whole months (so each month card is a
  // full month): on 16 Nov → 1 Sep – 16 Nov.
  ReportPeriod.last3Months => DateRange(
    from: Ymd.monthStart(Ymd.addMonths(Ymd.monthStart(today), -2)),
    to: today,
  ),
  ReportPeriod.thisYear => DateRange(
    from: '${today.substring(0, 4)}-01-01',
    to: today,
  ),
  ReportPeriod.custom => const DateRange(),
};

String _s(Object? v) => '${v ?? '0'}';

/// `GET /reports/net-profit`: sales (with tax) − purchases − expenses.
@immutable
class NetProfitReport {
  const NetProfitReport({
    required this.from,
    required this.to,
    required this.sales,
    required this.purchases,
    required this.expenses,
    required this.netProfit,
    required this.monthly,
  });

  final String from;
  final String to;

  /// Sales with tax (delivered in the period).
  final String sales;

  /// Raw material purchases (by purchase date in the period).
  final String purchases;
  final String expenses;
  final String netProfit;
  final List<MonthProfit> monthly;

  factory NetProfitReport.fromJson(Json j) => NetProfitReport(
    from: j['from'] as String? ?? '',
    to: j['to'] as String? ?? '',
    sales: _s(j['sales']),
    purchases: _s(j['purchases']),
    expenses: _s(j['expenses']),
    netProfit: _s(j['net_profit']),
    monthly: [
      for (final m in (j['monthly'] as List<Object?>? ?? const []))
        MonthProfit.fromJson(m! as Json),
    ],
  );
}

/// One month of [NetProfitReport.monthly].
@immutable
class MonthProfit {
  const MonthProfit({
    required this.month,
    required this.sales,
    required this.purchases,
    required this.expenses,
    required this.netProfit,
  });

  /// "2026-11".
  final String month;
  final String sales;
  final String purchases;
  final String expenses;
  final String netProfit;

  factory MonthProfit.fromJson(Json j) => MonthProfit(
    month: j['month'] as String? ?? '',
    sales: _s(j['sales']),
    purchases: _s(j['purchases']),
    expenses: _s(j['expenses']),
    netProfit: _s(j['net_profit']),
  );
}

/// `GET /reports/sales`: what was sold of each product in the period
/// (instant sales by their date, bookings by each delivery's date).
@immutable
class SalesReport {
  const SalesReport({
    required this.from,
    required this.to,
    required this.byProduct,
  });

  final String from;
  final String to;

  /// Highest amount first (as the server sends it).
  final List<ProductSales> byProduct;

  factory SalesReport.fromJson(Json j) => SalesReport(
    from: j['from'] as String? ?? '',
    to: j['to'] as String? ?? '',
    byProduct: [
      for (final p in (j['by_product'] as List? ?? const []))
        ProductSales.fromJson(p as Json),
    ],
  );
}

@immutable
class ProductSales {
  const ProductSales({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.amount,
  });

  final String productId;
  final String name;

  /// Decimal strings: "12400.00".
  final String quantity;
  final String amount;

  factory ProductSales.fromJson(Json j) => ProductSales(
    productId: '${j['product_id'] ?? ''}',
    name: j['product_name'] as String? ?? '',
    quantity: _s(j['quantity']),
    amount: _s(j['amount']),
  );
}

abstract interface class ReportsRepository {
  /// Throws a `Failure` on error.
  Future<NetProfitReport> netProfit(DateRange range);

  /// Quantity and amount sold of each product. Throws a `Failure` on error.
  Future<SalesReport> sales(DateRange range);
}
