import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flyash/core/theme/app_colors.dart';
import 'package:flyash/core/theme/app_theme.dart';
import 'package:flyash/core/widgets/list_items.dart';

void main() {
  const long =
      'Pallet 12 · truck WB 23 A 4567 · driver Rahim · left the yard at 6 am, '
      'unloaded at the site gate after the security check and a long wait';

  Future<void> pump(WidgetTester tester, String subtitle) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(AccentColor.values.first, Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: DetailRow(
                leading: const SizedBox(width: 44, height: 44),
                title: '500 bricks',
                subtitle: subtitle,
                amount: '2,500',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(); // the measured overflow lands after the first frame
  }

  int? lines(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).maxLines;

  testWidgets('a cut-off subtitle opens on a tap and closes on the next', (
    tester,
  ) async {
    await pump(tester, long);
    expect(lines(tester, long), 2);
    final closed = tester.getSize(find.byType(DetailRow)).height;

    await tester.tap(find.byType(DetailRow));
    await tester.pump();
    expect(lines(tester, long), isNull);
    await tester.pump(const Duration(milliseconds: 100));
    final mid = tester.getSize(find.byType(DetailRow)).height;
    await tester.pumpAndSettle();
    final open = tester.getSize(find.byType(DetailRow)).height;
    expect(open, greaterThan(closed));
    expect(mid, inExclusiveRange(closed, open)); // grows, not a jump

    await tester.tap(find.byType(DetailRow));
    await tester.pumpAndSettle();
    expect(lines(tester, long), 2);
    expect(tester.getSize(find.byType(DetailRow)).height, closed);
  });

  testWidgets('a short subtitle is not tappable', (tester) async {
    await pump(tester, 'Cash · 30 Nov');
    final inkWell = tester.widget<InkWell>(find.byType(InkWell));
    expect(inkWell.onTap, isNull);
  });
}
