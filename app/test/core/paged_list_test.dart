import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flyash/core/network/api_response.dart';
import 'package:flyash/core/theme/app_colors.dart';
import 'package:flyash/core/theme/app_theme.dart';
import 'package:flyash/core/widgets/paged_list.dart';

/// A fake list API: [pages] holds each page's rows; [asked] records the
/// pages requested.
Future<Paginated<String>> Function(int) pagesOf(
  Map<int, List<String>> pages,
  List<int> asked,
) {
  final lastPage = pages.keys.reduce((a, b) => a > b ? a : b);
  final total = pages.values.fold<int>(0, (n, p) => n + p.length);
  return (page) async {
    asked.add(page);
    return Paginated(
      items: pages[page] ?? const [],
      page: page,
      limit: 20,
      total: total,
      lastPage: lastPage,
    );
  };
}

Widget host(Future<Paginated<String>> Function(int) fetch, {double h = 40}) =>
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.build(AccentColor.values.first, Brightness.light),
        home: Scaffold(
          body: PagedList<String>(
            fetch: fetch,
            itemId: (s) => s,
            empty: const Text('empty'),
            builder: (context, items) => Column(
              children: [
                for (final s in items) SizedBox(height: h, child: Text(s)),
              ],
            ),
          ),
        ),
      ),
    );

List<String> rows(int from, int to) => [for (var i = from; i <= to; i++) 'r$i'];

void main() {
  testWidgets('a big screen loads pages until it is full, without a scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final asked = <int>[];
    // 3 rows of 40 px per page: one page cannot fill 2400 px.
    await tester.pumpWidget(
      host(
        pagesOf({
          for (var p = 1; p <= 30; p++) p: rows(p * 3 - 2, p * 3),
        }, asked),
      ),
    );
    await tester.pumpAndSettle();

    expect(asked.length, greaterThan(1), reason: 'more pages loaded');
    expect(asked.length, lessThan(30), reason: 'stops once the screen is full');
    expect(asked, [for (var p = 1; p <= asked.length; p++) p]);
  });

  testWidgets('a short list stops when there are no more pages', (
    tester,
  ) async {
    final asked = <int>[];
    await tester.pumpWidget(
      host(pagesOf({1: rows(1, 2), 2: rows(3, 4)}, asked)),
    );
    await tester.pumpAndSettle();

    expect(asked, [1, 2]);
    expect(find.text('r4'), findsOneWidget);
  });

  testWidgets('a row a later page sends again shows once', (tester) async {
    final asked = <int>[];
    // A new record pushed r3 onto page 2 as well.
    await tester.pumpWidget(
      host(pagesOf({1: rows(1, 3), 2: rows(3, 5)}, asked)),
    );
    await tester.pumpAndSettle();

    expect(asked, [1, 2]);
    expect(find.text('r3'), findsOneWidget);
    expect(find.text('r5'), findsOneWidget);
  });
}
