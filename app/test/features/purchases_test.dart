import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flyash/app.dart';
import 'package:flyash/core/router/app_router.dart';
import 'package:flyash/core/widgets/cards.dart';
import 'package:flyash/core/widgets/data_table_card.dart';

import '../fake_api.dart';
import '../helpers.dart';

Map<String, Object?> body(RequestOptions o) =>
    (o.data is String ? jsonDecode(o.data as String) : o.data)
        as Map<String, Object?>;

String money(Decimal d) => d.toStringAsFixed(2);

/// In-memory suppliers, raw materials and purchases (10-Purchases-Plan §5).
class FakePurchases {
  final requests = <RequestOptions>[];
  int _next = 500;

  final suppliers = <Map<String, Object?>>[
    {
      'id': 201,
      'name': 'Gupta Traders',
      'phone': '9800000001',
      'address': 'Asansol',
      'notes': null,
      'is_active': true,
      'total_purchases': '30000.00',
      'total_paid': '20000.00',
      'total_due': '10000.00',
      'purchases_count': 2,
    },
    {
      'id': 202,
      'name': 'Bose Cement',
      'phone': '9800000002',
      'address': null,
      'notes': null,
      'is_active': true,
      'total_purchases': '5000.00',
      'total_paid': '0.00',
      'total_due': '5000.00',
      'purchases_count': 1,
    },
  ];

  final materials = <Map<String, Object?>>[
    {
      'id': 301,
      'name': 'Fly Ash',
      'default_price': '1200.00',
      'is_active': true,
    },
    {'id': 302, 'name': 'Cement', 'default_price': '400.00', 'is_active': true},
  ];

  late final purchases = <Map<String, Object?>>[
    _p(101, 'PUR-000101', 201, '2026-11-08', '18000.00', '18000.00'),
    _p(102, 'PUR-000102', 201, '2026-11-05', '12000.00', '2000.00'),
    _p(103, 'PUR-000103', 202, '2026-11-02', '5000.00', '0.00'),
  ];

  Map<String, Object?> _supplierRef(int id) {
    final s = suppliers.firstWhere((s) => s['id'] == id);
    return {
      'id': s['id'],
      'name': s['name'],
      'phone': s['phone'],
      'address': s['address'],
    };
  }

  Map<String, Object?> _p(
    int id,
    String no,
    int supplierId,
    String date,
    String total,
    String paid, {
    List<Map<String, Object?>>? items,
  }) {
    final t = Decimal.parse(total);
    final p = Decimal.parse(paid);
    final payments = <Map<String, Object?>>[
      if (p > Decimal.zero)
        {
          'id': id * 10,
          'amount': paid,
          'payment_date': date,
          'method': 'cash',
          'note': null,
          'created_by': {'name': 'Test Owner'},
        },
    ];
    return _build(id, no, supplierId, date, t, payments, items: items);
  }

  Map<String, Object?> _build(
    int id,
    String no,
    int supplierId,
    String date,
    Decimal total,
    List<Map<String, Object?>> payments, {
    List<Map<String, Object?>>? items,
  }) {
    final paid = payments.fold(
      Decimal.zero,
      (s, x) => s + Decimal.parse('${x['amount']}'),
    );
    final due = total - paid;
    return {
      'id': id,
      'purchase_no': no,
      'purchase_date': date,
      'supplier_id': supplierId,
      'supplier': _supplierRef(supplierId),
      'subtotal': money(total),
      'transport_charge': '0.00',
      'discount': '0.00',
      'tax_percent': null,
      'tax_amount': '0.00',
      'total': money(total),
      'paid_amount': money(paid),
      'due_amount': money(due),
      'payment_status': due <= Decimal.zero
          ? 'paid'
          : (paid > Decimal.zero ? 'partial' : 'due'),
      'notes': null,
      'created_by': {'name': 'Test Owner'},
      'items':
          items ??
          [
            {
              'id': id * 100,
              'raw_material_id': 301,
              'raw_material_name': 'Fly Ash',
              'quantity': '1.00',
              'unit_price': money(total),
              'line_total': money(total),
            },
          ],
      'payments': payments,
    };
  }

  Map<String, Object?> byId(int id) =>
      purchases.firstWhere((p) => p['id'] == id);

  Map<String, Object?> _rebuild(
    Map<String, Object?> p,
    List<Map<String, Object?>> payments,
  ) => _build(
    p['id']! as int,
    p['purchase_no']! as String,
    p['supplier_id']! as int,
    p['purchase_date']! as String,
    Decimal.parse('${p['total']}'),
    payments,
    items: (p['items']! as List).cast<Map<String, Object?>>(),
  );

  Reply _ok(Object? d, [String m = 'ok', int c = 200]) =>
      (c, envelope(c, m, d), {});

  Reply _page(List<Object?> items, [Map<String, Object?> extra = const {}]) =>
      _ok({
        'items': items,
        'page': 1,
        'limit': 20,
        'total': items.length,
        'last_page': 1,
        ...extra,
      });

  Map<String, Object?> _summary(Map<String, Object?> p) => {
    for (final k in [
      'id',
      'purchase_no',
      'purchase_date',
      'supplier_id',
      'supplier',
      'total',
      'paid_amount',
      'due_amount',
      'payment_status',
    ])
      k: p[k],
  };

  FakeRoutes get routes => {
    'GET /purchases': (o) {
      final q = o.queryParameters;
      final search = (q['search'] as String? ?? '').toLowerCase();
      final status = q['payment_status'] as String?;
      bool statusOk(String s) =>
          status == null || (status == 'unpaid' ? s != 'paid' : s == status);
      final items = [
        for (final p in purchases)
          if (statusOk(p['payment_status']! as String) &&
              (search.isEmpty ||
                  '${p['purchase_no']} ${(p['supplier']! as Map)['name']}'
                      .toLowerCase()
                      .contains(search)))
            p,
      ];
      Decimal sum(String k) =>
          items.fold(Decimal.zero, (s, p) => s + Decimal.parse('${p[k]}'));
      return _page(
        [for (final p in items) _summary(p)],
        {
          'summary': {
            'total': money(sum('total')),
            'paid': money(sum('paid_amount')),
            'due': money(sum('due_amount')),
          },
        },
      );
    },
    'POST /purchases': (o) {
      final b = body(o);
      var supplierId = int.tryParse('${b['supplier_id'] ?? ''}');
      if (supplierId == null) {
        final n = b['new_supplier']! as Map;
        supplierId = _next++;
        suppliers.add({
          'id': supplierId,
          'name': n['name'],
          'phone': n['phone'],
          'address': null,
          'notes': null,
          'is_active': true,
          'total_purchases': '0.00',
          'total_paid': '0.00',
          'total_due': '0.00',
          'purchases_count': 0,
        });
      }
      final rawItems = (b['items']! as List).cast<Map<String, Object?>>();
      var total = Decimal.zero;
      final items = <Map<String, Object?>>[];
      for (final i in rawItems) {
        final line =
            Decimal.parse('${i['quantity']}') *
            Decimal.parse('${i['unit_price']}');
        total += line;
        items.add({
          'id': _next++,
          'raw_material_id': int.parse('${i['raw_material_id']}'),
          'raw_material_name': materials.firstWhere(
            (m) => '${m['id']}' == '${i['raw_material_id']}',
          )['name'],
          'quantity': i['quantity'],
          'unit_price': i['unit_price'],
          'line_total': money(line),
        });
      }
      final id = _next++;
      final pay = b['payment'] as Map?;
      final p = _build(
        id,
        'PUR-000$id',
        supplierId,
        b['purchase_date']! as String,
        total,
        [
          if (pay != null)
            {
              'id': _next++,
              'amount': pay['amount'],
              'payment_date': b['purchase_date'],
              'method': pay['method'],
              'note': pay['note'],
              'created_by': {'name': 'Test Owner'},
            },
        ],
        items: items,
      );
      purchases.insert(0, p);
      return _ok(p, 'Purchase saved', 201);
    },
    for (final id in [101, 102, 103]) ...{
      'GET /purchases/$id': (_) => _ok(byId(id)),
      'PUT /purchases/$id': (_) => _ok(byId(id), 'Purchase updated'),
      'DELETE /purchases/$id': (_) {
        purchases.removeWhere((p) => p['id'] == id);
        return _ok(null, 'Purchase deleted');
      },
      'POST /purchases/$id/payments': (o) {
        final b = body(o);
        final p = byId(id);
        final payments = [
          ...(p['payments']! as List).cast<Map<String, Object?>>(),
          {
            'id': _next++,
            'amount': b['amount'],
            'payment_date': b['payment_date'] ?? '2026-11-09',
            'method': b['method'] ?? 'cash',
            'note': b['note'],
            'created_by': {'name': 'Test Owner'},
          },
        ];
        final next = _rebuild(p, payments);
        purchases[purchases.indexOf(p)] = next;
        return _ok(next, 'Payment added', 201);
      },
      'DELETE /purchases/$id/payments/${id * 10}': (_) {
        final p = byId(id);
        final payments = [
          for (final x in (p['payments']! as List).cast<Map<String, Object?>>())
            if (x['id'] != id * 10) x,
        ];
        final next = _rebuild(p, payments);
        purchases[purchases.indexOf(p)] = next;
        return _ok(next, 'Payment deleted');
      },
    },
    'GET /suppliers': (o) {
      final search = (o.queryParameters['search'] as String? ?? '')
          .toLowerCase();
      return _page([
        for (final s in suppliers)
          if (search.isEmpty ||
              '${s['name']} ${s['phone']}'.toLowerCase().contains(search))
            s,
      ]);
    },
    for (final id in [201, 202]) ...{
      'GET /suppliers/$id': (_) =>
          _ok(suppliers.firstWhere((s) => s['id'] == id)),
      'GET /suppliers/$id/purchases': (_) => _page([
        for (final p in purchases)
          if (p['supplier_id'] == id) _summary(p),
      ]),
    },
    'GET /raw-materials': (o) {
      final search = (o.queryParameters['search'] as String? ?? '')
          .toLowerCase();
      return _page([
        for (final m in materials)
          if (search.isEmpty || '${m['name']}'.toLowerCase().contains(search))
            m,
      ]);
    },
    for (final id in [301, 302])
      'GET /raw-materials/$id': (_) =>
          _ok(materials.firstWhere((m) => m['id'] == id)),
  };
}

late FakePurchases api;

Future<void> openAt(
  WidgetTester tester,
  String location, {
  Size size = const Size(400, 900),
}) async {
  api = FakePurchases();
  setScreenSize(tester, size);
  await tester.pumpWidget(
    await testApp(
      const FlyAshApp(),
      prefs: {'business.date': '2026-11-09'},
      token: 'oat_saved',
      api: signedInRoutes(api.routes),
      requests: api.requests,
    ),
  );
  await tester.pumpAndSettle();
  testContainer.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

String currentPath() =>
    testContainer.read(routerProvider).routeInformationProvider.value.uri.path;

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

RequestOptions last(String method, String path) =>
    api.requests.lastWhere((r) => r.method == method && r.path.endsWith(path));

List<String> rowMenu(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(
      of: find.byWidgetPredicate((w) => w is PopupMenuItem),
      matching: find.byType(Text),
    ),
  ))
    t.data ?? '',
];

Future<void> tapMenu(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('Purchases list', () {
    testWidgets('shows totals and one row per purchase', (tester) async {
      await openAt(tester, '/purchases');
      expect(find.text('Purchases'), findsWidgets);
      expect(find.text('₹35,000'), findsOneWidget); // total
      expect(find.text('₹20,000'), findsOneWidget); // paid
      expect(find.text('₹15,000'), findsOneWidget); // due
      expect(find.text('PUR-000101 · 08 Nov 2026'), findsOneWidget);
      expect(find.text('Bose Cement'), findsOneWidget);
      expect(find.byType(KpiChip), findsNWidgets(3));
    });

    testWidgets('search sends the text and filters', (tester) async {
      await openAt(tester, '/purchases');
      await tester.enterText(find.byType(TextField).first, 'bose');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(last('GET', '/purchases').queryParameters['search'], 'bose');
      expect(find.text('Bose Cement'), findsOneWidget);
      expect(find.textContaining('PUR-000101'), findsNothing);
    });

    testWidgets('?status=unpaid shows a chip that can be removed', (
      tester,
    ) async {
      await openAt(tester, '/purchases?status=unpaid');
      expect(
        last('GET', '/purchases').queryParameters['payment_status'],
        'unpaid',
      );
      expect(find.widgetWithText(InputChip, 'Not fully paid'), findsOneWidget);
      expect(find.textContaining('PUR-000101'), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(InputChip),
          matching: find.byIcon(Icons.clear),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(InputChip), findsNothing);
      expect(find.textContaining('PUR-000101'), findsOneWidget);
    });

    testWidgets('desktop shows a table', (tester) async {
      await openAt(tester, '/purchases', size: const Size(1440, 900));
      expect(find.byType(DataTableCard), findsOneWidget);
      expect(find.text('PUR-000102'), findsOneWidget);
      await tester.tap(find.text('PUR-000102'));
      await tester.pumpAndSettle();
      expect(currentPath(), '/purchases/102');
    });

    testWidgets('long press opens the row menu; delete confirms', (
      tester,
    ) async {
      await openAt(tester, '/purchases');
      await tester.longPress(find.text('Bose Cement').first);
      await tester.pumpAndSettle();
      expect(rowMenu(tester), ['View', 'Edit', 'Add payment', 'Delete']);
      await tapMenu(tester, 'Delete');
      expect(find.text('Delete PUR-000103?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Yes, delete'));
      await tester.pumpAndSettle();
      expect(last('DELETE', '/purchases/103').method, 'DELETE');
      expect(find.text('Bose Cement'), findsNothing);
    });

    testWidgets('a paid purchase has no Add payment', (tester) async {
      await openAt(tester, '/purchases');
      await tester.longPress(find.text('PUR-000101 · 08 Nov 2026'));
      await tester.pumpAndSettle();
      expect(rowMenu(tester), ['View', 'Edit', 'Delete']);
    });
  });

  group('Purchase form', () {
    testWidgets('validates supplier and raw material', (tester) async {
      await openAt(tester, '/purchases/new');
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Save purchase'),
      );
      expect(find.text('Select a supplier or add a new one'), findsOneWidget);
      expect(find.text('Select a raw material'), findsWidgets);
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('picks supplier and material, saves with a payment', (
      tester,
    ) async {
      await openAt(tester, '/purchases/new');
      await tapVisible(tester, find.text('Select supplier').first);
      expect(find.text('Gupta Traders'), findsOneWidget);
      await tester.tap(find.text('Gupta Traders'));
      await tester.pumpAndSettle();

      await tapVisible(tester, find.text('Select raw material').first);
      await tester.tap(find.text('Fly Ash').last);
      await tester.pumpAndSettle();
      final price = tester.widget<TextFormField>(field('Price'));
      expect(price.controller!.text, '1200');

      await tester.enterText(field('Quantity'), '3');
      await tester.ensureVisible(field('Amount (optional)'));
      await tester.enterText(field('Amount (optional)'), '1000');
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Save purchase'),
      );

      final b = body(last('POST', '/purchases'));
      expect(b['supplier_id'], '201');
      expect(b['purchase_date'], '2026-11-09');
      final items = (b['items']! as List).cast<Map<String, Object?>>();
      expect(items.single['raw_material_id'], '301');
      expect(items.single['quantity'], '3');
      expect(items.single['unit_price'], '1200');
      expect((b['payment']! as Map)['amount'], '1000');
      expect(currentPath(), '/purchases');
    });

    testWidgets('can add a new supplier inline', (tester) async {
      await openAt(tester, '/purchases/new');
      await tapVisible(tester, find.text('Select supplier').first);
      await tester.tap(find.text('New supplier').last);
      await tester.pumpAndSettle();
      await tester.enterText(field('Name'), 'Roy Stone');
      await tester.enterText(field('Phone (optional)'), '9800000009');
      await tapVisible(tester, find.text('Select raw material').first);
      await tester.tap(find.text('Cement').last);
      await tester.pumpAndSettle();
      await tester.enterText(field('Quantity'), '2');
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Save purchase'),
      );

      final b = body(last('POST', '/purchases'));
      expect(b.containsKey('supplier_id'), isFalse);
      expect(b['new_supplier'], {'name': 'Roy Stone', 'phone': '9800000009'});
      expect(b.containsKey('payment'), isFalse);
    });
  });

  group('Purchase detail', () {
    testWidgets('adds and deletes a payment', (tester) async {
      await openAt(tester, '/purchases/102');
      expect(find.text('PUR-000102'), findsWidgets);
      expect(find.text('Payments (1)'), findsOneWidget);

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tapMenu(tester, 'Add payment');
      await tester.enterText(field('Amount'), '500');
      await tester.tap(find.widgetWithText(FilledButton, 'Add payment').last);
      await tester.pumpAndSettle();
      expect(body(last('POST', '/purchases/102/payments'))['amount'], '500');
      expect(find.text('Payments (2)'), findsOneWidget);

      final row = find.text('₹2,000').last;
      await tester.ensureVisible(row);
      await tester.longPress(row);
      await tester.pumpAndSettle();
      await tapMenu(tester, 'Delete payment');
      expect(find.text('Delete payment of ₹2,000?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Yes, delete'));
      await tester.pumpAndSettle();
      expect(last('DELETE', '/purchases/102/payments/1020').method, 'DELETE');
      expect(find.text('Payments (1)'), findsOneWidget);
    });

    testWidgets('a purchase with no payment shows the empty text', (
      tester,
    ) async {
      await openAt(tester, '/purchases/103');
      expect(find.text('Payments (0)'), findsOneWidget);
      expect(find.text('No payment made yet'), findsOneWidget);
    });
  });

  group('Suppliers and raw materials', () {
    testWidgets('suppliers list and detail', (tester) async {
      await openAt(tester, '/suppliers');
      expect(find.text('Gupta Traders'), findsWidgets);
      expect(find.text('Bose Cement'), findsWidgets);
      await tester.tap(find.text('Gupta Traders').first);
      await tester.pumpAndSettle();
      expect(currentPath(), '/suppliers/201');
      expect(find.textContaining('PUR-000101'), findsWidgets);
    });

    testWidgets('raw materials list', (tester) async {
      await openAt(tester, '/raw-materials');
      expect(find.text('Fly Ash'), findsWidgets);
      expect(find.text('Cement'), findsWidgets);
    });
  });

  testWidgets('no overflow at phone, tablet and desktop, light and dark', (
    tester,
  ) async {
    for (final size in const [
      Size(360, 800),
      Size(800, 1000),
      Size(1440, 900),
    ]) {
      for (final dark in [false, true]) {
        api = FakePurchases();
        setScreenSize(tester, size);
        await tester.pumpWidget(
          await testApp(
            const FlyAshApp(),
            prefs: {
              'app.locale': 'bn',
              'theme.mode': dark ? 'dark' : 'light',
              'business.date': '2026-11-09',
            },
            token: 'oat_saved',
            api: signedInRoutes(api.routes),
            requests: api.requests,
          ),
        );
        await tester.pumpAndSettle();
        for (final location in [
          '/purchases',
          '/purchases/new',
          '/purchases/102',
          '/purchases/103',
          '/suppliers',
          '/suppliers/201',
          '/raw-materials',
        ]) {
          testContainer.read(routerProvider).go(location);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$location $size');
        }
        testContainer.read(routerProvider).go('/purchases');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.tune));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'filter $size');
      }
    }
  });
}
