import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flyash/app.dart';
import 'package:flyash/core/router/app_router.dart';
import 'package:flyash/core/utils/contact_launcher.dart';
import 'package:flyash/core/widgets/data_table_card.dart';
import 'package:flyash/features/sales/presentation/widgets/sale_list_items.dart';

import '../fake_api.dart';
import '../helpers.dart';

Map<String, Object?> saleJson(
  int id, {
  String type = 'instant',
  String status = 'delivered',
  String payment = 'partial',
  String customer = 'Rahim Biswas Traders',
  int customerId = 1,
  String date = '2026-11-08',
  String? delivery,
  String total = '38000.00',
  String due = '28000.00',
}) => {
  'id': id,
  'invoice_no': 'INV-${id.toString().padLeft(6, '0')}',
  'type': type,
  'status': status,
  'customer_id': customerId,
  'sale_date': date,
  'delivery_date': delivery,
  'delivered_date': status == 'delivered' ? date : null,
  'delivery_address': null,
  'subtotal': '37000.00',
  'transport_charge': '1500.00',
  'discount': '500.00',
  'total': total,
  'paid_amount': '10000.00',
  'due_amount': due,
  'payment_status': payment,
  'notes': null,
  'customer': {'id': customerId, 'name': customer, 'phone': '9830000000'},
};

final sales = [
  saleJson(104),
  saleJson(
    105,
    type: 'booking',
    status: 'booked',
    customer: 'Nazrul Islam',
    customerId: 45,
    delivery: '2026-11-15',
    total: '19500.00',
    due: '14500.00',
  ),
  saleJson(103, payment: 'paid', customer: 'Habib Enterprise', due: '0.00'),
  saleJson(102, status: 'cancelled', customer: 'Old Shop'),
];

/// Full sale for the detail page (07-API GET /sales/:id).
Map<String, Object?> detail104() => {
  ...saleJson(104),
  'notes': 'Deliver before noon',
  'customer': {
    'id': 1,
    'name': 'Rahim Biswas Traders',
    'phone': '9830000000',
    'address': 'Basirhat, North 24 Parganas',
  },
  'created_by': {'id': 1, 'name': 'Test Owner'},
  'items': [
    {
      'product_name': 'Fly Ash Brick 9×4×3',
      'quantity': '5000.00',
      'unit_price': '6.50',
      'line_total': '32500.00',
    },
    {
      'product_name': 'Hollow Block 16×8×8',
      'quantity': '100.00',
      'unit_price': '45.00',
      'line_total': '4500.00',
    },
  ],
  'payments': [
    {
      'id': 90,
      'amount': '10000.00',
      'payment_date': '2026-11-08',
      'method': 'upi',
      'note': 'Paid on spot',
      'created_by': {'id': 1, 'name': 'Test Owner'},
    },
  ],
};

/// Set once the fake server has deleted delivery 701 (a reload sees it gone).
bool delivery701Deleted = false;

/// A booking delivered in full by one delivery (701); without it, Booked.
Map<String, Object?> booking106({bool delivered = true}) => {
  ...saleJson(
    106,
    type: 'booking',
    status: delivered ? 'delivered' : 'booked',
    customer: 'Nazrul Islam',
    customerId: 45,
  ),
  'items': [
    {
      'id': 601,
      'product_name': 'Fly Ash Brick 9×4×3',
      'quantity': '1000.00',
      'delivered_quantity': delivered ? '1000.00' : '0.00',
      'unit_price': '6.00',
      'line_total': '6000.00',
    },
  ],
  'deliveries': [
    if (delivered)
      {
        'id': 701,
        'delivered_date': '2026-11-12',
        'amount': '6000.00',
        'items': [
          {'sale_item_id': 601, 'quantity': '1000.00', 'line_total': '6000.00'},
        ],
      },
  ],
  'payments': const [],
};

Reply page(List<Object?> items) => (
  200,
  envelope(200, 'ok', {
    'items': items,
    'page': 1,
    'limit': 20,
    'total': items.length,
    'last_page': 1,
  }),
  {},
);

FakeRoutes salesRoutes() => {
  'GET /sales': (RequestOptions o) {
    final q = o.queryParameters;
    final search = (q['search'] as String? ?? '').toLowerCase();
    return page([
      for (final s in sales)
        if ((q['type'] == null || s['type'] == q['type']) &&
            (q['status'] == null ||
                s['status'] == q['status'] ||
                (s['status'] == 'delivered' &&
                    s['payment_status'] == q['status'])) &&
            (search.isEmpty ||
                '${s['invoice_no']}'.toLowerCase().contains(search) ||
                '${(s['customer']! as Map)['name']}'.toLowerCase().contains(
                  search,
                )))
          s,
    ]);
  },
  'GET /sales/104': (_) => (200, envelope(200, 'ok', detail104()), {}),
  'GET /sales/105': (_) => (
    200,
    envelope(200, 'ok', {
      ...saleJson(
        105,
        type: 'booking',
        status: 'booked',
        customer: 'Nazrul Islam',
        customerId: 45,
        delivery: '2026-11-15',
      ),
      'delivery_address': 'Bongaon station road',
      'items': const [
        {
          'id': 501,
          'product_name': 'Fly Ash Brick 9×4×3',
          'quantity': '5000.00',
          'delivered_quantity': '1250.00',
          'unit_price': '3.90',
          'line_total': '19500.00',
        },
      ],
      'payments': const [],
    }),
    {},
  ),
  'GET /sales/107': (_) => (
    200,
    envelope(200, 'ok', {
      ...detail104(),
      'id': 107,
      'payments': [
        for (var i = 1; i <= 7; i++)
          {
            'id': 900 + i,
            'amount': '1000.00',
            'payment_date': '2026-11-0$i',
            'method': 'cash',
            'note': 'Part $i',
            'created_by': {'id': 1, 'name': 'Test Owner'},
          },
      ],
    }),
    {},
  ),
  'GET /sales/106': (_) => (
    200,
    envelope(200, 'ok', booking106(delivered: !delivery701Deleted)),
    {},
  ),
  'DELETE /sales/106/deliveries/701': (_) {
    delivery701Deleted = true;
    return (
      200,
      envelope(200, 'Delivery deleted', booking106(delivered: false)),
      {},
    );
  },
  'GET /customers/1': (_) => (
    200,
    envelope(200, 'ok', {
      'id': 1,
      'name': 'Rahim Biswas Traders',
      'phone': '9830000000',
      'total_sales': '0.00',
      'total_paid': '0.00',
      'total_due': '0.00',
    }),
    {},
  ),
  'GET /customers/1/sales': (_) => page([saleJson(104)]),
};

Future<List<RequestOptions>> openSales(
  WidgetTester tester, {
  Size size = const Size(360, 800),
  String location = '/sales',
}) async {
  final requests = <RequestOptions>[];
  setScreenSize(tester, size);
  await tester.pumpWidget(
    await testApp(
      const FlyAshApp(),
      prefs: {'business.date': '2026-11-09'},
      token: 'oat_saved',
      api: signedInRoutes(salesRoutes()),
      requests: requests,
    ),
  );
  await tester.pumpAndSettle();
  testContainer.read(routerProvider).go(location);
  await tester.pumpAndSettle();
  return requests;
}

String currentPath() =>
    testContainer.read(routerProvider).routeInformationProvider.value.uri.path;

/// The page's own vertical list (not the section pager around it).
final pageScroll = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .last;

RequestOptions lastList(List<RequestOptions> r) =>
    r.lastWhere((o) => o.path == '/sales');

/// Labels in the open row menu (long press), top to bottom.
List<String> rowMenu(WidgetTester tester) => [
  for (final e
      in find
          .descendant(
            of: find.byWidgetPredicate((w) => w is PopupMenuItem),
            matching: find.byType(Text),
          )
          .evaluate())
    (e.widget as Text).data ?? '',
];

Future<void> tapMenu(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byWidgetPredicate((w) => w is PopupMenuItem),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> longPress(WidgetTester tester, String text) async {
  await tester.longPress(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('long press shows only what the sale allows', (tester) async {
    await openSales(tester);
    expect(find.textContaining('Showing'), findsNothing);
    await tester.longPress(find.textContaining('INV-000104'));
    await tester.pumpAndSettle();
    expect(rowMenu(tester), ['View', 'Edit', 'Add payment', 'Delete']);
    await tapMenu(tester, 'Edit');
    expect(currentPath(), '/sales/104/edit');

    testContainer.read(routerProvider).go('/sales');
    await tester.pumpAndSettle();
    await tester.longPress(find.textContaining('INV-000105'));
    await tester.pumpAndSettle();
    expect(
      rowMenu(tester),
      containsAllInOrder(['Mark delivered', 'Cancel booking', 'Delete']),
    );
  });

  late List<Uri> launched;
  setUp(() {
    launched = [];
    ContactLauncher.launch = (uri) async {
      launched.add(uri);
      return true;
    };
  });

  testWidgets('phone: rows with customer, invoice · date, total and pill', (
    tester,
  ) async {
    await openSales(tester);
    expect(find.byType(SaleTile), findsNWidgets(4));
    expect(find.text('Rahim Biswas Traders'), findsOneWidget);
    expect(find.text('INV-000104 · 08 Nov 2026'), findsOneWidget);
    expect(find.text('₹38,000'), findsWidgets);
    expect(find.text('Partial'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.byType(DataTableCard), findsNothing);
  });

  testWidgets('desktop: a table with the customer column', (tester) async {
    await openSales(tester, size: const Size(1440, 900));
    expect(find.byType(DataTableCard), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget); // column header
    expect(find.text('₹28,000'), findsWidgets); // due column
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabs All / Instant / Booking send ?type', (tester) async {
    final requests = await openSales(tester);
    final allTiles = tester.widgetList(find.byType(SaleTile)).length;
    await tester.tap(find.text('Booking').first);
    await tester.pumpAndSettle();
    expect(lastList(requests).queryParameters['type'], 'booking');
    expect(find.byType(SaleTile), findsOneWidget);

    await tester.tap(find.text('Instant').first);
    await tester.pumpAndSettle();
    expect(lastList(requests).queryParameters['type'], 'instant');

    // "All" was loaded first, so it comes from the cache (no request).
    final sent = requests.length;
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    expect(requests.length, sent, reason: 'served from the cache');
    expect(find.byType(SaleTile), findsNWidgets(allTiles));
  });

  testWidgets('search waits 400 ms, then asks the server', (tester) async {
    final requests = await openSales(tester);
    final before = requests.where((r) => r.path == '/sales').length;
    await tester.enterText(find.byType(TextField).first, 'nazrul');
    await tester.pump(const Duration(milliseconds: 200));
    expect(requests.where((r) => r.path == '/sales').length, before);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(lastList(requests).queryParameters['search'], 'nazrul');
    expect(find.byType(SaleTile), findsOneWidget);
  });

  testWidgets('filter sheet: This month + Partial → from/to/status; chips '
      'show and clear them', (tester) async {
    final requests = await openSales(tester);
    await tester.tap(find.byTooltip('Filter sales'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'This month'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Partial'));
    await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
    await tester.pumpAndSettle();

    final q = lastList(requests).queryParameters;
    expect(q['from'], '2026-11-01'); // factory today = 2026-11-09
    expect(q['to'], '2026-11-09');
    expect(q['status'], 'partial');
    expect(find.widgetWithText(InputChip, 'This month'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Partial'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // badge on the filter button

    // ✕ on the date chip removes only the date
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, 'This month'),
        matching: find.byIcon(Icons.clear),
      ),
    );
    await tester.pumpAndSettle();
    final q2 = lastList(requests).queryParameters;
    expect(q2.containsKey('from'), isFalse);
    expect(q2['status'], 'partial');

    // Reset clears everything
    final sent = requests.length;
    await tester.tap(find.byTooltip('Filter sales'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Reset'));
    await tester.pumpAndSettle();
    // No filters = the first list, still fresh in the cache.
    expect(requests.length, sent, reason: 'served from the cache');
    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets('detail: pills, customer, items, money summary, payments', (
    tester,
  ) async {
    await openSales(tester);
    await tester.tap(find.text('Rahim Biswas Traders'));
    await tester.pumpAndSettle();
    expect(currentPath(), '/sales/104');

    expect(find.text('INV-000104'), findsWidgets);
    expect(find.text('Instant'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('Partial'), findsOneWidget);
    expect(find.text('Sale date: 08 Nov 2026'), findsOneWidget);
    expect(find.text('Deliver before noon'), findsOneWidget);
    expect(find.text('Entered by Test Owner'), findsNothing);
    expect(find.text('Basirhat, North 24 Parganas'), findsOneWidget);

    expect(find.text('Items (2)'), findsOneWidget);
    expect(find.text('5,000 × ₹6.50'), findsOneWidget);
    expect(find.text('₹32,500'), findsOneWidget);
    // Both items sit in one card, split by a divider.
    final itemsCard = find.byKey(const ValueKey('saleItemsCard'));
    expect(itemsCard, findsOneWidget);
    expect(
      find.descendant(of: itemsCard, matching: find.text('5,000 × ₹6.50')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: itemsCard, matching: find.byType(Divider)),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Due'),
      200,
      scrollable: pageScroll,
    );
    expect(find.text('+ ₹1,500'), findsOneWidget); // transport
    expect(find.text('− ₹500'), findsOneWidget); // discount
    expect(find.text('₹38,000'), findsOneWidget); // total
    expect(find.text('Profit'), findsNothing);
    expect(find.text('Production cost'), findsNothing);
    expect(find.text('₹28,000'), findsOneWidget); // due

    await tester.scrollUntilVisible(
      find.text('Payments (1)'),
      200,
      scrollable: pageScroll,
    );
    expect(find.text('08 Nov 2026 · UPI'), findsOneWidget);
    expect(find.text('Paid on spot'), findsOneWidget);
  });

  testWidgets('detail: Call / WhatsApp and the customer card opens them', (
    tester,
  ) async {
    await openSales(tester, location: '/sales/104');
    await tester.tap(find.byTooltip('Call'));
    await tester.tap(find.byTooltip('WhatsApp'));
    await tester.pumpAndSettle();
    expect(launched, [
      Uri.parse('tel:+919830000000'),
      Uri.parse('https://wa.me/919830000000'),
    ]);

    await tester.tap(find.text('Rahim Biswas Traders').first);
    await tester.pumpAndSettle();
    expect(currentPath(), '/customers/1');
  });

  testWidgets('booking detail shows delivery progress, not date or address', (
    tester,
  ) async {
    await openSales(tester, location: '/sales/105');
    expect(find.text('Booking'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Delivery date: 15 Nov 2026'), findsNothing);
    expect(find.text('Bongaon station road'), findsNothing);
    expect(find.text('Delivery progress'), findsWidgets);
    expect(find.text('25% delivered'), findsWidgets);
    final bars = tester.widgetList<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bars, isNotEmpty);
    for (final bar in bars) {
      expect(bar.value, 0.25);
    }
    await tester.scrollUntilVisible(
      find.text('No payment received yet'),
      200,
      scrollable: pageScroll,
    );
  });

  testWidgets('booking detail menu has no Mark delivered', (tester) async {
    await openSales(tester, location: '/sales/105');
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    final menu = rowMenu(tester);
    expect(menu, contains('Add delivery'));
    expect(menu, isNot(contains('Mark delivered')));
  });

  testWidgets('booking detail: + on the Payments and Deliveries headers opens '
      'their sheets, empty states have icons, no bottom Add delivery', (
    tester,
  ) async {
    await openSales(tester, location: '/sales/105');
    final noPay = find.text('No payment received yet');
    await tester.scrollUntilVisible(noPay, 200, scrollable: pageScroll);
    expect(find.byIcon(Icons.payments_outlined), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Add delivery'), findsNothing);

    final addPay = find.byTooltip('Add payment');
    await tester.ensureVisible(addPay);
    await tester.pumpAndSettle();
    await tester.tap(addPay);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();

    final addDel = find.byTooltip('Add delivery');
    await tester.scrollUntilVisible(addDel, 200, scrollable: pageScroll);
    await tester.pumpAndSettle();
    await tester.tap(addDel);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('booking summary: paid minus delivered is the advance left', (
    tester,
  ) async {
    delivery701Deleted = false;
    await openSales(tester, location: '/sales/106');
    final line = find.text('Advance left (not delivered yet)');
    await tester.scrollUntilVisible(line, 200, scrollable: pageScroll);
    // Paid ₹10,000, delivered ₹6,000 → ₹4,000 of goods still owed.
    expect(
      find.descendant(
        of: find.ancestor(of: line, matching: find.byType(Row)).first,
        matching: find.text('₹4,000'),
      ),
      findsOneWidget,
    );
    expect(find.text('Due for delivered goods'), findsNothing);
  });

  testWidgets('a delivered booking: long press on a delivery deletes it and '
      'the booking is Booked again', (tester) async {
    delivery701Deleted = false;
    final requests = await openSales(tester, location: '/sales/106');
    expect(find.text('Delivered'), findsWidgets);
    final row = find.text('12 Nov 2026');
    await tester.scrollUntilVisible(row, 200, scrollable: pageScroll);
    await tester.longPress(row);
    await tester.pumpAndSettle();
    expect(rowMenu(tester), ['Delete']);
    await tapMenu(tester, 'Delete');
    await tester.tap(find.widgetWithText(FilledButton, 'Yes, delete'));
    await tester.pumpAndSettle();
    expect(
      requests.where(
        (r) => r.method == 'DELETE' && r.path == '/sales/106/deliveries/701',
      ),
      hasLength(1),
    );
    expect(find.text('Delivery deleted'), findsOneWidget);
    expect(find.text('12 Nov 2026'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Booked'),
      -200,
      scrollable: pageScroll,
    );
    expect(find.text('Booked'), findsOneWidget);
  });

  testWidgets('delivery history has no filter chips', (tester) async {
    delivery701Deleted = false;
    await openSales(tester, location: '/sales/106');
    final row = find.text('12 Nov 2026');
    await tester.scrollUntilVisible(row, 200, scrollable: pageScroll);
    expect(find.text('Deliveries (1)'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
    // Timeline card: month on top, then a line per product, qty right.
    expect(find.text('NOV 2026'), findsOneWidget);
    final entry = find.byKey(const ValueKey('701'));
    expect(
      find.descendant(of: entry, matching: find.text('Fly Ash Brick 9×4×3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.text('1,000 pcs')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.text('₹6,000')),
      findsOneWidget,
    );
  });

  testWidgets('payments show 5 per page with Previous / Next', (tester) async {
    await openSales(tester, location: '/sales/107');
    final pager = find.text('1–5 of 7');
    await tester.scrollUntilVisible(pager, 200, scrollable: pageScroll);
    expect(find.text('Payments (7)'), findsOneWidget);
    expect(find.text('Part 1'), findsOneWidget);
    expect(find.text('Part 5'), findsOneWidget);
    expect(find.text('Part 6'), findsNothing);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_left),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text('6–7 of 7'), findsOneWidget);
    expect(find.text('Part 1'), findsNothing);
    expect(find.text('Part 6'), findsOneWidget);
    expect(find.text('Part 7'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Part 1'), findsOneWidget);
  });

  testWidgets('a few payments show no pager', (tester) async {
    await openSales(tester, location: '/sales/104');
    await tester.scrollUntilVisible(
      find.text('Payments (1)'),
      200,
      scrollable: pageScroll,
    );
    expect(find.byTooltip('Next'), findsNothing);
  });

  testWidgets('a sale on the customer page opens the sale', (tester) async {
    await openSales(tester, location: '/customers/1');
    await tester.ensureVisible(find.text('INV-000104'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INV-000104'));
    await tester.pumpAndSettle();
    expect(currentPath(), '/sales/104');
  });

  testWidgets('an unknown sale shows an error with Retry', (tester) async {
    await openSales(tester, location: '/sales/999');
    expect(find.text('Route not found'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  for (final size in const [
    Size(320, 700),
    Size(360, 800),
    Size(800, 1000),
    Size(1024, 800),
    Size(1440, 900),
    Size(1920, 1080),
  ]) {
    for (final dark in [false, true]) {
      testWidgets('no overflow at ${size.width.toInt()} px '
          '(${dark ? 'dark' : 'light'}, Bengali)', (tester) async {
        setScreenSize(tester, size);
        await tester.pumpWidget(
          await testApp(
            const FlyAshApp(),
            prefs: {'app.locale': 'bn', 'theme.mode': dark ? 'dark' : 'light'},
            token: 'oat_saved',
            api: signedInRoutes(salesRoutes()),
          ),
        );
        await tester.pumpAndSettle();
        for (final path in [
          '/sales',
          '/sales/104',
          '/sales/105',
          '/sales/106',
        ]) {
          testContainer.read(routerProvider).go(path);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: path);
        }
        testContainer.read(routerProvider).go('/sales');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.tune));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'filter sheet');
      });
    }
  }
}
