import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/cards.dart';
import '../domain/reports.dart';
import 'widgets/report_view.dart';

/// "01 Nov 2026 – 16 Nov 2026" (one date when from = to).
String periodText(String from, String to) =>
    from == to ? Fmt.date(from) : '${Fmt.date(from)} – ${Fmt.date(to)}';

/// "Nov" for a month "2026-11".
String monthShort(String ym) => Fmt.month(ym).split(' ').first;

/// The net profit report as a [ReportView], for the PDF / Excel export;
/// [sales] adds the product sales table.
ReportView netProfitView(
  AppLocalizations l,
  NetProfitReport r, {
  SalesReport? sales,
}) => ReportView(
  title: l.reportNetProfit,
  period: periodText(r.from, r.to),
  summary: [
    ReportFigure(
      l.salesWithTax,
      Fmt.money(r.sales),
      Icons.trending_up,
      KpiTint.sky,
    ),
    ReportFigure(
      l.purchases,
      Fmt.money(r.purchases),
      Icons.shopping_cart_outlined,
      KpiTint.rose,
    ),
    ReportFigure(
      l.reportExpenses,
      Fmt.money(r.expenses),
      Icons.receipt_long_outlined,
      KpiTint.amber,
    ),
    ReportFigure(
      l.netProfit,
      Fmt.money(r.netProfit),
      Icons.savings_outlined,
      KpiTint.green,
    ),
  ],
  tables: [
    ReportTable(
      title: l.byMonth,
      columns: [
        ReportColumn(l.monthColumn, flex: 3),
        ReportColumn(l.salesWithTax, numeric: true, flex: 3),
        ReportColumn(l.purchases, numeric: true, flex: 3),
        ReportColumn(l.reportExpenses, numeric: true, flex: 3),
        ReportColumn(l.netProfit, numeric: true, flex: 3),
      ],
      rows: [
        for (final m in r.monthly)
          [
            Fmt.month(m.month),
            Fmt.money(m.sales),
            Fmt.money(m.purchases),
            Fmt.money(m.expenses),
            Fmt.money(m.netProfit),
          ],
      ],
    ),
    if (sales != null)
      ReportTable(
        title: l.productSales,
        columns: [
          ReportColumn(l.productColumn, flex: 3),
          ReportColumn(l.quantityColumn, numeric: true, flex: 2),
          ReportColumn(l.amountColumn, numeric: true, flex: 3),
        ],
        rows: [
          for (final p in sales.byProduct)
            [p.name, Fmt.count(p.quantity), Fmt.money(p.amount)],
        ],
      ),
  ],
);
