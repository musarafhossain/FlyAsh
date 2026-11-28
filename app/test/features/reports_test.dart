import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flyash/app.dart';
import 'package:flyash/core/l10n/locale_controller.dart';
import 'package:flyash/core/router/app_router.dart';
import 'package:flyash/core/widgets/cards.dart';
import 'package:flyash/core/widgets/state_views.dart';
import 'package:flyash/core/l10n/l10n.dart';
import 'package:flyash/features/reports/domain/reports.dart';
import 'package:flyash/features/reports/presentation/report_export.dart';
import 'package:flyash/features/reports/presentation/report_views.dart';
import 'package:flyash/features/reports/presentation/widgets/report_view.dart';

import '../fake_api.dart';
import '../helpers.dart';

Reply _ok(Object? data) => (200, envelope(200, 'ok', data), {});

/// `GET /reports/net-profit` (07-API §14): sales with tax − purchases −
/// expenses, with a row per month; `GET /reports/sales`: what was sold of
/// each product.
class FakeReports {
  final requests = <RequestOptions>[];

  FakeRoutes get routes => {
    'GET /reports/net-profit': (o) => _ok({
      'from': o.queryParameters['from'],
      'to': o.queryParameters['to'],
      'sales': '19500.00',
      'purchases': '5000.00',
      'expenses': '1350.00',
      'net_profit': '13150.00',
      'monthly': [
        {
          'month': '2026-10',
          'sales': '9000.00',
          'purchases': '2000.00',
          'expenses': '350.00',
          'net_profit': '6650.00',
        },
        {
          'month': '2026-11',
          'sales': '10500.00',
          'purchases': '3000.00',
          'expenses': '1000.00',
          'net_profit': '6500.00',
        },
      ],
    }),
    'GET /reports/sales': (o) => _ok({
      'from': o.queryParameters['from'],
      'to': o.queryParameters['to'],
      'count': 9,
      'amount': '19500.00',
      'by_product': [
        {
          'product_id': 1,
          'product_name': 'Fly ash bricks',
          'quantity': '12400.00',
          'amount': '12000.00',
        },
        {
          'product_id': 2,
          'product_name': 'Sand',
          'quantity': '2.50',
          'amount': '7500.00',
        },
      ],
      'daily': [],
    }),
  };
}

late FakeReports api;

Future<void> openAt(
  WidgetTester tester,
  String location, {
  Size size = const Size(400, 900),
  bool dark = false,
  bool bengali = false,
  bool settle = true,
}) async {
  api = FakeReports();
  setScreenSize(tester, size);
  await tester.pumpWidget(
    await testApp(
      const FlyAshApp(),
      prefs: {
        'business.date': '2026-11-16',
        if (dark) 'theme.mode': 'dark',
        if (bengali) 'app.locale': 'bn',
      },
      token: 'oat_saved',
      api: signedInRoutes(api.routes),
      requests: api.requests,
    ),
  );
  await tester.pumpAndSettle();
  testContainer.read(routerProvider).go(location);
  if (settle) await tester.pumpAndSettle();
}

String path() =>
    testContainer.read(routerProvider).routeInformationProvider.value.uri.path;

RequestOptions last(String p) => api.requests.lastWhere((r) => r.path == p);

void main() {
  testWidgets('Reports opens net profit directly (no list of reports)', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    expect(path(), '/reports');
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Reports')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(KpiChip),
        matching: find.text('Net profit'),
      ),
      findsOneWidget,
    ); // the card
    expect(find.byKey(const Key('reportTile-sales')), findsNothing);
    expect(
      api.requests
          .where((r) => r.path.startsWith('/reports'))
          .map((r) => r.path)
          .toSet(),
      {'/reports/net-profit', '/reports/sales'},
    );
  });

  testWidgets('4 cards: Sales (with tax), Purchases, Expenses, Net profit', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-11-01',
      'to': '2026-11-16',
    });
    expect(find.byType(KpiChip), findsNWidgets(4));
    for (final label in [
      'Sales (with tax)',
      'Purchases',
      'Expenses',
      'Net profit',
    ]) {
      expect(
        find.descendant(of: find.byType(KpiChip), matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('₹19,500'), findsOneWidget);
    expect(find.text('₹5,000'), findsOneWidget);
    expect(find.text('₹1,350'), findsOneWidget);
    expect(find.text('₹13,150'), findsOneWidget);
    expect(find.text('Sales (without tax)'), findsNothing);
  });

  testWidgets('by month: chart + a card per month, newest first', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    expect(find.byType(ReportBarChart), findsOneWidget);
    final nov = find.byKey(const Key('month-2026-11'));
    final oct = find.byKey(const Key('month-2026-10'));
    expect(nov, findsOneWidget);
    expect(oct, findsOneWidget);
    expect(
      tester.getTopLeft(nov).dy,
      lessThan(tester.getTopLeft(oct).dy),
      reason: 'newest first',
    );
    expect(
      find.descendant(of: nov, matching: find.text('₹6,500')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nov, matching: find.text('₹3,000')),
      findsOneWidget,
      reason: 'purchases of the month',
    );
    expect(
      find.descendant(of: nov, matching: find.text('₹1,000')),
      findsOneWidget,
    );
  });

  testWidgets('chart switches between net profit and purchases', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    ReportChart chart() =>
        tester.widget<ReportBarChart>(find.byType(ReportBarChart)).chart;
    expect(chart().title, 'Net profit');
    expect(chart().points.map((p) => p.$2), [6650, 6500]);
    await tester.tap(find.byKey(const Key('chartSeries-purchases')));
    await tester.pumpAndSettle();
    expect(chart().title, 'Purchases');
    expect(chart().points.map((p) => p.$2), [2000, 3000]);
    await tester.tap(find.byKey(const Key('chartSeries-net')));
    await tester.pumpAndSettle();
    expect(chart().title, 'Net profit');
  });

  testWidgets('"Last 7 days" asks for today and the 6 days before', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    await tester.tap(find.byKey(const Key('period-last7Days')));
    await tester.pumpAndSettle();
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-11-10',
      'to': '2026-11-16',
    });
    expect(find.text('10 Nov 2026 – 16 Nov 2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('period-today')));
    await tester.pumpAndSettle();
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-11-16',
      'to': '2026-11-16',
    });
    await tester.tap(find.byKey(const Key('period-lastMonth')));
    await tester.pumpAndSettle();
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-10-01',
      'to': '2026-10-31',
    });
  });

  testWidgets('"Last 3 months" = this month and the 2 before, whole months', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    await tester.tap(find.byKey(const Key('period-last3Months')));
    await tester.pumpAndSettle();
    for (final p in ['/reports/net-profit', '/reports/sales']) {
      expect(last(p).queryParameters, {
        'from': '2026-09-01',
        'to': '2026-11-16',
      }, reason: p);
    }
    expect(find.text('01 Sep 2026 – 16 Nov 2026'), findsOneWidget);
    expect(find.text('Last 3 months'), findsOneWidget);
  });

  testWidgets('product sales: quantity and amount of each product', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    expect(last('/reports/sales').queryParameters, {
      'from': '2026-11-01',
      'to': '2026-11-16',
    });
    expect(find.text('Product sales'), findsOneWidget);
    final bricks = find.byKey(const Key('productSales-1'));
    final sand = find.byKey(const Key('productSales-2'));
    expect(
      find.descendant(of: bricks, matching: find.text('Fly ash bricks')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bricks, matching: find.text('12,400')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bricks, matching: find.text('₹12,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sand, matching: find.text('2.5')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(bricks).dy,
      lessThan(tester.getTopLeft(sand).dy),
      reason: 'highest amount first',
    );
  });

  testWidgets('loading: the same cards with placeholders (no layout jump)', (
    tester,
  ) async {
    await openAt(tester, '/reports', settle: false);
    await tester.pump();
    await tester.pump();
    // Real cards and labels, values pulsing.
    expect(find.byType(KpiChip), findsNWidgets(4));
    expect(find.text('Net profit'), findsWidgets);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byKey(const Key('reportChart')), findsOneWidget);
    final chartBefore = tester.getRect(find.byKey(const Key('reportChart')));
    await tester.pumpAndSettle();
    final chartAfter = tester.getRect(find.byKey(const Key('reportChart')));
    expect(chartAfter.top, chartBefore.top, reason: 'chart stays in place');
    expect(chartAfter.height, chartBefore.height);
  });

  testWidgets('language change shows at once', (tester) async {
    await openAt(tester, '/reports');
    await testContainer.read(localeProvider.notifier).setLocale('bn');
    await tester.pumpAndSettle();
    expect(find.text('নিট লাভ'), findsWidgets);
    expect(find.text('বিক্রি (ট্যাক্স সহ)'), findsWidgets);
  });

  testWidgets('Export (next to the dates) offers PDF and Excel', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    await tester.tap(find.byKey(const Key('reportExport')));
    await tester.pumpAndSettle();
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Export Excel'), findsOneWidget);
  });

  testWidgets('old report links open /reports', (tester) async {
    await openAt(tester, '/reports/sales');
    expect(path(), '/reports');
  });

  for (final size in const [Size(320, 700), Size(360, 800), Size(1440, 900)]) {
    for (final dark in [false, true]) {
      testWidgets('no overflow at ${size.width.toInt()} px '
          '(${dark ? 'dark' : 'light'}, Bengali)', (tester) async {
        await openAt(tester, '/reports', size: size, dark: dark, bengali: true);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('export files', () {
    const view = ReportView(
      title: 'Net profit',
      period: '01 Nov 2026 – 16 Nov 2026',
      summary: [
        ReportFigure(
          'Sales (with tax)',
          '₹19,500',
          Icons.trending_up,
          KpiTint.sky,
        ),
      ],
      tables: [
        ReportTable(
          title: 'By month',
          columns: [
            ReportColumn('Month'),
            ReportColumn('Net profit', numeric: true),
          ],
          rows: [
            ['নভেম্বর', '₹-2,500'],
          ],
        ),
      ],
    );

    testWidgets('PDF (with Bengali) is a real PDF file', (tester) async {
      final bytes = await tester.runAsync(
        () => buildReportPdf(view, generatedOn: 'Generated on 16 Nov 2026'),
      );
      expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    });

    test('Excel is a real .xlsx (zip) file', () {
      final bytes = buildReportExcel(
        view,
        generatedOn: 'Generated on 16 Nov 2026',
      );
      expect(String.fromCharCodes(bytes.take(2)), 'PK');
    });

    testWidgets('net profit export carries purchases (figure + column)', (
      tester,
    ) async {
      await openAt(tester, '/reports');
      final l = AppLocalizations.of(
        tester.element(find.byType(ReportBarChart)),
      );
      final v = netProfitView(
        l,
        NetProfitReport.fromJson({
          'from': '2026-11-01',
          'to': '2026-11-16',
          'sales': '19500.00',
          'purchases': '5000.00',
          'expenses': '1350.00',
          'net_profit': '13150.00',
          'monthly': [
            {
              'month': '2026-11',
              'sales': '19500.00',
              'purchases': '5000.00',
              'expenses': '1350.00',
              'net_profit': '13150.00',
            },
          ],
        }),
      );
      expect(v.summary.map((f) => f.label), contains('Purchases'));
      expect(
        v.summary.firstWhere((f) => f.label == 'Purchases').value,
        '₹5,000',
      );
      final table = v.tables.single;
      final col = table.columns.indexWhere((c) => c.label == 'Purchases');
      expect(col, greaterThan(0));
      expect(table.rows.single[col], '₹5,000');
      expect(v.tables, hasLength(1), reason: 'no sales → no product table');

      final withSales = netProfitView(
        l,
        NetProfitReport.fromJson({
          'from': '2026-11-01',
          'to': '2026-11-16',
          'monthly': <Object>[],
        }),
        sales: SalesReport.fromJson({
          'by_product': [
            {
              'product_id': 1,
              'product_name': 'Fly ash bricks',
              'quantity': '12400.00',
              'amount': '12000.00',
            },
          ],
        }),
      );
      final products = withSales.tables.last;
      expect(products.title, 'Product sales');
      expect(products.columns.map((c) => c.label), [
        'Product',
        'Quantity',
        'Amount',
      ]);
      expect(products.rows.single, ['Fly ash bricks', '12,400', '₹12,000']);
    });

    test('file names carry the report and the period', () {
      expect(
        reportFileName('net-profit', '2026-11-01_2026-11-16'),
        'flyash-net-profit-2026-11-01_2026-11-16',
      );
    });
  });
}
