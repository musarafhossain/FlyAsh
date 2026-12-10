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
  FakeReports({this.totals, this.monthly, this.products, this.fail = false});

  final requests = <RequestOptions>[];

  /// Overrides for the edge cases (loss, break-even, empty, many products).
  final Map<String, String>? totals;
  final List<Object>? monthly;
  final List<Object>? products;
  final bool fail;

  FakeRoutes get routes => {
    'GET /reports/net-profit': (o) => fail
        ? (500, envelope(500, 'Something went wrong', null), {})
        : _ok({
            'from': o.queryParameters['from'],
            'to': o.queryParameters['to'],
            'sales': '19500.00',
            'purchases': '5000.00',
            'expenses': '1350.00',
            'net_profit': '13150.00',
            ...?totals,
            'monthly':
                monthly ??
                [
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
    'GET /reports/sales': (o) => fail
        ? (500, envelope(500, 'Something went wrong', null), {})
        : _ok({
            'from': o.queryParameters['from'],
            'to': o.queryParameters['to'],
            'count': 9,
            'amount': '19500.00',
            'by_product':
                products ??
                [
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
  FakeReports? fake,
}) async {
  api = fake ?? FakeReports();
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

int count(String p) => api.requests.where((r) => r.path == p).length;

/// Picks a period chip (every width shows them all).
Future<void> pickPeriod(WidgetTester tester, String name) async {
  final chip = find.byKey(Key('period-$name'));
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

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
        of: find.byKey(const Key('netProfitCard')),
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

  testWidgets(
    'net profit card + 4 cards (2x2 on phones): Sales, Purchases, Expenses, Profit margin',
    (tester) async {
      await openAt(tester, '/reports');
      expect(last('/reports/net-profit').queryParameters, {
        'from': '2026-11-01',
        'to': '2026-11-16',
      });
      expect(find.byType(KpiChip), findsNWidgets(4));
      expect(
        find.descendant(
          of: find.byKey(const Key('netProfitCard')),
          matching: find.text('₹13,150'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('netProfitCard')),
          matching: find.text('Profit'),
        ),
        findsOneWidget,
      );
      // 13,150 net on 19,500 sales.
      expect(
        find.descendant(
          of: find.byKey(const Key('profitMarginKpi')),
          matching: find.text('67%'),
        ),
        findsOneWidget,
      );
      for (final label in [
        'Sales (with tax)',
        'Purchases',
        'Expenses',
        'Profit margin',
      ]) {
        expect(
          find.descendant(of: find.byType(KpiChip), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      for (final v in ['₹19,500', '₹5,000', '₹1,350']) {
        expect(
          find.descendant(of: find.byType(KpiChip), matching: find.text(v)),
          findsOneWidget,
          reason: v,
        );
      }
      expect(find.text('Sales (without tax)'), findsNothing);
    },
  );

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
    await tapVisible(tester, find.byKey(const Key('chartSeries-purchases')));
    expect(chart().title, 'Purchases');
    expect(chart().points.map((p) => p.$2), [2000, 3000]);
    await tapVisible(tester, find.byKey(const Key('chartSeries-sales')));
    expect(chart().points.map((p) => p.$2), [9000, 10500]);
    await tapVisible(tester, find.byKey(const Key('chartSeries-expenses')));
    expect(chart().points.map((p) => p.$2), [350, 1000]);
    await tapVisible(tester, find.byKey(const Key('chartSeries-net')));
    expect(chart().title, 'Net profit');
  });

  testWidgets('"Last 7 days" asks for today and the 6 days before', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    await pickPeriod(tester, 'last7Days');
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-11-10',
      'to': '2026-11-16',
    });
    expect(find.text('10 Nov 2026 – 16 Nov 2026'), findsOneWidget);
    await pickPeriod(tester, 'today');
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-11-16',
      'to': '2026-11-16',
    });
    await pickPeriod(tester, 'lastMonth');
    expect(last('/reports/net-profit').queryParameters, {
      'from': '2026-10-01',
      'to': '2026-10-31',
    });
  });

  testWidgets('"Last 3 months" = this month and the 2 before, whole months', (
    tester,
  ) async {
    await openAt(tester, '/reports');
    await pickPeriod(tester, 'last3Months');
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
    expect(find.text('Product performance'), findsOneWidget);
    expect(find.text('Product sales'), findsOneWidget, reason: 'donut centre');
    final bricks = find.byKey(const Key('productSales-1'));
    final sand = find.byKey(const Key('productSales-2'));
    expect(
      find.descendant(of: bricks, matching: find.text('Fly ash bricks')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bricks, matching: find.text('12,400 sold')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bricks, matching: find.text('₹12,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sand, matching: find.text('2.5 sold')),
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
    expect(find.byKey(const Key('netProfitCard')), findsOneWidget);
    expect(find.byKey(const Key('reportComparison')), findsOneWidget);
    expect(find.byKey(const Key('productSales')), findsOneWidget);
    expect(find.text('Net profit'), findsWidgets);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byKey(const Key('reportChart')), findsOneWidget);
    Rect rect(String k) => tester.getRect(find.byKey(Key(k)));
    const fixed = ['reportPeriods', 'netProfitCard', 'reportComparison'];
    final before = {for (final k in fixed) k: rect(k)};
    final mixBefore = rect('productSales');
    final chartBefore = rect('reportChart');
    await tester.pumpAndSettle();
    for (final k in fixed) {
      expect(rect(k), before[k], reason: '$k stays in place');
    }
    // The product list may only grow by its own content (a long name that
    // wraps to two lines); the chart below moves by exactly that much.
    final mixAfter = rect('productSales');
    final chartAfter = rect('reportChart');
    expect(mixAfter.top, mixBefore.top);
    expect(
      chartAfter.top - chartBefore.top,
      mixAfter.height - mixBefore.height,
      reason: 'chart stays in place apart from wrapped product names',
    );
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

  for (final w in const <double>[
    320,
    360,
    390,
    600,
    768,
    1024,
    1280,
    1440,
    1920,
  ]) {
    for (final dark in [false, true]) {
      testWidgets('no overflow at ${w.toInt()} px '
          '(${dark ? 'dark' : 'light'}, Bengali)', (tester) async {
        await openAt(
          tester,
          '/reports',
          size: Size(w, 900),
          dark: dark,
          bengali: true,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('large text (2x) at 360 px: no overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openAt(tester, '/reports', size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    await openAt(tester, '/reports', size: const Size(1280, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone and desktop: all periods are chips, no sheet', (
    tester,
  ) async {
    await openAt(tester, '/reports', size: const Size(390, 900));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const Key('period-today')), findsOneWidget);
    expect(find.byKey(const Key('period-lastMonth')), findsOneWidget);
    expect(find.byKey(const Key('period-custom')), findsOneWidget);
    await tester.tap(find.byKey(const Key('period-thisYear')));
    await tester.pumpAndSettle();
    expect(last('/reports/net-profit').queryParameters['from'], '2026-01-01');

    await openAt(tester, '/reports', size: const Size(1280, 900));
    expect(find.byKey(const Key('period-today')), findsOneWidget);
    expect(find.byKey(const Key('period-custom')), findsOneWidget);
  });

  testWidgets('picking the period already shown does not reload', (
    tester,
  ) async {
    await openAt(tester, '/reports', size: const Size(1280, 900));
    final before = count('/reports/net-profit');
    await pickPeriod(tester, 'thisMonth');
    expect(count('/reports/net-profit'), before);
    await pickPeriod(tester, 'today');
    expect(count('/reports/net-profit'), before + 1);
  });

  testWidgets('while a new period loads: old numbers stay, Export is off', (
    tester,
  ) async {
    await openAt(tester, '/reports', size: const Size(1280, 900));
    await tester.tap(find.byKey(const Key('period-today')));
    await tester.pump();
    expect(find.byKey(const Key('reportUpdating')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('netProfitCard')),
        matching: find.text('₹13,150'),
      ),
      findsOneWidget,
      reason: 'stale data stays visible',
    );
    expect(
      tester
          .widget<ButtonStyleButton>(find.byKey(const Key('reportExport')))
          .onPressed,
      isNull,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reportUpdating')), findsNothing);
    expect(
      tester
          .widget<ButtonStyleButton>(find.byKey(const Key('reportExport')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('loss and break-even are labelled', (tester) async {
    await openAt(
      tester,
      '/reports',
      fake: FakeReports(totals: {'net_profit': '-2500.00'}),
    );
    final card = find.byKey(const Key('netProfitCard'));
    expect(find.descendant(of: card, matching: find.text('Loss')), findsOne);
    await openAt(
      tester,
      '/reports',
      fake: FakeReports(totals: {'net_profit': '0.00'}),
    );
    expect(
      find.descendant(of: card, matching: find.text('Break-even')),
      findsOne,
    );
  });

  testWidgets('no data: empty messages, no crash', (tester) async {
    await openAt(
      tester,
      '/reports',
      fake: FakeReports(
        totals: {
          'sales': '0.00',
          'purchases': '0.00',
          'expenses': '0.00',
          'net_profit': '0.00',
        },
        monthly: [],
        products: [],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(ReportBarChart), findsNothing);
    expect(find.text('Nothing in this period'), findsWidgets);
    expect(find.byKey(const Key('productDonut')), findsNothing);
  });

  testWidgets('API failure shows the error with Retry; Export is off', (
    tester,
  ) async {
    await openAt(tester, '/reports', fake: FakeReports(fail: true));
    expect(find.byType(ErrorState), findsOneWidget);
    expect(
      tester
          .widget<ButtonStyleButton>(find.byKey(const Key('reportExport')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('many products with long names: top slices + Others', (
    tester,
  ) async {
    await openAt(
      tester,
      '/reports',
      size: const Size(320, 800),
      fake: FakeReports(
        products: [
          for (var i = 1; i <= 12; i++)
            {
              'product_id': i,
              'product_name':
                  'Product number $i with a very long descriptive name',
              'quantity': '${i * 10}.00',
              'amount': '${i * 1000}.00',
            },
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('productDonut')), findsOneWidget);
    expect(find.byKey(const Key('othersLegend')), findsOneWidget);
    expect(find.textContaining('Others'), findsOneWidget);
    for (var i = 1; i <= 12; i++) {
      expect(find.byKey(Key('productSales-$i')), findsOneWidget, reason: '$i');
    }
  });

  testWidgets('product mix: Quantity mode notes mixed units', (tester) async {
    await openAt(tester, '/reports');
    expect(find.byKey(const Key('mixedUnitsNote')), findsNothing);
    await tapVisible(tester, find.text('Quantity').first);
    expect(find.byKey(const Key('mixedUnitsNote')), findsOneWidget);
  });

  testWidgets('desktop: month table and side-by-side summary', (tester) async {
    await openAt(tester, '/reports', size: const Size(1440, 900));
    expect(find.byKey(const Key('monthTable')), findsOneWidget);
    expect(find.byKey(const Key('month-2026-11')), findsOneWidget);
    final net = tester.getRect(find.byKey(const Key('netProfitCard')));
    final cmp = tester.getRect(find.byKey(const Key('reportComparison')));
    expect(cmp.left, greaterThan(net.right), reason: 'side by side');
    expect(cmp.top, net.top);
  });

  testWidgets('loading skeleton keeps the desktop layout', (tester) async {
    await openAt(
      tester,
      '/reports',
      size: const Size(1440, 900),
      settle: false,
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('monthTable')), findsOneWidget);
    final before = tester.getRect(find.byKey(const Key('reportComparison')));
    await tester.pumpAndSettle();
    final after = tester.getRect(find.byKey(const Key('reportComparison')));
    expect(after.top, before.top);
    expect(after.left, before.left);
  });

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
