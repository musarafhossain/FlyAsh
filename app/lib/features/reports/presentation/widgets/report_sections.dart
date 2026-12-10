import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/reports.dart';

/// The building blocks of the Reports dashboard (03-AppFlow §9). Every
/// section takes `null` data while loading and then draws the same boxes with
/// pulsing placeholders, so nothing moves when the numbers arrive.

Decimal _dec(String? s) => Decimal.tryParse(s ?? '0') ?? Decimal.zero;

double _num(String? s) => double.tryParse(s ?? '0') ?? 0;

/// Profit, loss or neither: the colours of a net figure.
enum NetTone { profit, loss, even }

NetTone netTone(String? net) {
  final d = _dec(net);
  if (d > Decimal.zero) return NetTone.profit;
  if (d < Decimal.zero) return NetTone.loss;
  return NetTone.even;
}

/// (fg, bg) of a net figure; break-even is neutral, not green.
(Color, Color) netToneColors(AppTokens t, NetTone tone) => switch (tone) {
  NetTone.profit => (t.success, t.successBg),
  NetTone.loss => (t.error, t.errorBg),
  NetTone.even => (t.textPrimary, t.surfaceVariant),
};

// ─── Net profit ───────────────────────────────────────────────────────────

/// The headline: net profit, large and coloured, with a Profit / Loss /
/// Break-even label (colour is never the only signal) and the formula.
class ReportNetCard extends StatelessWidget {
  const ReportNetCard({super.key, required this.net});

  /// null = loading.
  final String? net;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final loading = net == null;
    final tone = netTone(net);
    final (fg, bg) = loading
        ? (t.textPrimary, t.surfaceVariant)
        : netToneColors(t, tone);
    final (icon, word) = switch (tone) {
      NetTone.profit => (Icons.trending_up, l.profit),
      NetTone.loss => (Icons.trending_down, l.reportLoss),
      NetTone.even => (Icons.remove, l.reportBreakEven),
    };

    return Semantics(
      container: true,
      label: loading ? null : '${l.netProfit}: ${Fmt.money(net)}, $word',
      child: ExcludeSemantics(
        excluding: !loading,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.lgAll,
            side: BorderSide(color: fg.withValues(alpha: 0.2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Space.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label left, badge pinned to the right edge.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l.netProfit,
                        style: AppTypography.caption.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.s2),
                    Flexible(
                      child: _Badge(
                        icon: icon,
                        label: word,
                        fg: fg,
                        bg: t.surface,
                        loading: loading,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s1),
                if (loading)
                  SkeletonLine(style: AppTypography.display, width: 160)
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Fmt.money(net),
                      style: AppTypography.display.copyWith(
                        color: fg,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                const SizedBox(height: Space.s1),
                // Static text: shows while loading too.
                Text(
                  l.netProfitFormula,
                  style: AppTypography.caption.copyWith(color: t.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small pill: icon + word. Loading keeps the pill's size (the word is
/// drawn invisibly) with a pulsing fill.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.fg,
    required this.bg,
    required this.loading,
  });

  final IconData icon;
  final String label;
  final Color fg;
  final Color bg;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s2,
        vertical: Space.s1,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.fullAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: loading ? Colors.transparent : fg),
          const SizedBox(width: Space.s1),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                color: loading ? Colors.transparent : fg,
              ),
            ),
          ),
        ],
      ),
    );
    if (!loading) return pill;
    return Stack(
      children: [
        pill,
        const Positioned.fill(child: SkeletonBox(radius: 999)),
      ],
    );
  }
}

// ─── Comparison ───────────────────────────────────────────────────────────

/// Sales · Purchases · Expenses as horizontal bars on one shared scale (the
/// largest of the three is full width), each with its amount.
class ReportComparison extends StatelessWidget {
  const ReportComparison({super.key, required this.data});

  /// null = loading.
  final NetProfitReport? data;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final d = data;
    final rows = [
      (l.salesWithTax, d?.sales, KpiTint.sky),
      (l.purchases, d?.purchases, KpiTint.rose),
      (l.reportExpenses, d?.expenses, KpiTint.amber),
    ];
    final max = rows.fold<double>(0, (m, r) {
      final v = _num(r.$2);
      return v > m ? v : m;
    });

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.reportComparison,
            style: AppTypography.title.copyWith(color: t.textPrimary),
          ),
          for (final (label, value, tint) in rows) ...[
            const SizedBox(height: Space.s3),
            _ComparisonBar(
              label: label,
              value: value,
              color: kpiTintColors(t, tint).$1,
              // Safe when everything is 0: no bar, no division by zero.
              fraction: value == null || max <= 0
                  ? 0
                  : (_num(value) / max).clamp(0.0, 1.0),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonBar extends StatelessWidget {
  const _ComparisonBar({
    required this.label,
    required this.value,
    required this.color,
    required this.fraction,
  });

  final String label;
  final String? value;
  final Color color;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final loading = value == null;
    return Semantics(
      container: true,
      label: loading ? null : '$label: ${Fmt.money(value)}',
      child: ExcludeSemantics(
        excluding: !loading,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: Space.s2),
                if (loading)
                  SkeletonLine(style: AppTypography.bodyStrong, width: 70)
                else
                  Text(
                    Fmt.money(value),
                    style: AppTypography.bodyStrong.copyWith(
                      color: t.textPrimary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.s1),
            ClipRRect(
              borderRadius: Radii.fullAll,
              child: Container(
                height: 10,
                color: t.surfaceVariant,
                alignment: Alignment.centerLeft,
                child: loading
                    ? const FractionallySizedBox(
                        widthFactor: 0.6,
                        heightFactor: 1,
                        child: SkeletonBox(height: 10, radius: 999),
                      )
                    : FractionallySizedBox(
                        widthFactor: fraction,
                        heightFactor: 1,
                        child: ColoredBox(color: color),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Product mix ──────────────────────────────────────────────────────────

/// Product shares by revenue or by quantity.
enum ProductMetric { revenue, quantity }

/// One slice of the donut: the top products, then "Others".
class _Slice {
  const _Slice(
    this.label,
    this.value,
    this.color, {
    this.ids = const <String>{},
    this.others = false,
  });
  final String label;
  final double value;
  final Color color;
  final Set<String> ids;
  final bool others;
}

/// How many products get their own slice; the rest are "Others".
const _topSlices = 5;

/// The donut and the product list. Shares are of the real totals: the
/// product lines' amounts (before discount, transport and tax) or their raw
/// quantities. Quantities are in each product's own unit, so in that mode no
/// total is shown and a note says the shares compare raw numbers only.
class ReportProductMix extends StatelessWidget {
  const ReportProductMix({
    super.key,
    required this.sales,
    required this.metric,
    required this.onMetric,
    required this.wide,
  });

  /// null = loading.
  final SalesReport? sales;
  final ProductMetric metric;
  final ValueChanged<ProductMetric> onMetric;

  /// Chart beside the list (≥ 1024) instead of above it.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final rows = sales?.byProduct;
    final loading = rows == null;

    double valueOf(ProductSales p) =>
        metric == ProductMetric.revenue ? _num(p.amount) : _num(p.quantity);

    final palette = [
      t.primary,
      kpiTintColors(t, KpiTint.sky).$1,
      kpiTintColors(t, KpiTint.green).$1,
      kpiTintColors(t, KpiTint.amber).$1,
      kpiTintColors(t, KpiTint.rose).$1,
    ];
    final othersColor = t.textTertiary;

    // Largest first; only positive values make a slice.
    final ranked = [...?rows?.where((p) => valueOf(p) > 0)]
      ..sort((a, b) => valueOf(b).compareTo(valueOf(a)));
    final total = ranked.fold<double>(0, (s, p) => s + valueOf(p));
    final slices = <_Slice>[
      for (final (i, p) in ranked.take(_topSlices).indexed)
        _Slice(p.name, valueOf(p), palette[i], ids: {p.productId}),
      if (ranked.length > _topSlices)
        _Slice(
          l.reportOthers,
          ranked.skip(_topSlices).fold(0, (s, p) => s + valueOf(p)),
          othersColor,
          ids: {for (final p in ranked.skip(_topSlices)) p.productId},
          others: true,
        ),
    ];
    Color colorOf(ProductSales p) => slices
        .firstWhere(
          (s) => s.ids.contains(p.productId),
          orElse: () => _Slice('', 0, othersColor),
        )
        .color;
    double fractionOf(double v) => total <= 0 || v <= 0 ? 0 : v / total;
    // One decimal, like "47.8%"; a sliver is "<0.1%", never "0.0%".
    String pctOf(double v) {
      final pct = fractionOf(v) * 100;
      if (pct <= 0) return '0%';
      return pct < 0.1 ? '<0.1%' : '${pct.toStringAsFixed(1)}%';
    }

    final title = Row(
      children: [
        Expanded(
          child: Text(
            l.productPerformance,
            style: AppTypography.title.copyWith(color: t.textPrimary),
          ),
        ),
        Icon(Icons.pie_chart_outline_rounded, size: 20, color: t.textTertiary),
      ],
    );

    final tabs = SegmentedTabs<ProductMetric>(
      key: const Key('productMetric'),
      segments: {
        ProductMetric.revenue: l.revenue,
        ProductMetric.quantity: l.quantity,
      },
      selected: metric,
      onChanged: onMetric,
    );

    const donutSize = 128.0;
    final donut = SizedBox(
      key: const Key('productDonut'),
      width: donutSize,
      height: donutSize,
      child: loading
          ? const SkeletonBox(
              width: donutSize,
              height: donutSize,
              radius: donutSize / 2,
            )
          : Semantics(
              label: [
                for (final s in slices) '${s.label} ${pctOf(s.value)}',
              ].join(', '),
              child: ExcludeSemantics(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 44,
                        startDegreeOffset: -90,
                        pieTouchData: PieTouchData(enabled: false),
                        sections: [
                          for (final s in slices)
                            PieChartSectionData(
                              value: s.value,
                              color: s.color,
                              radius: 16,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 76,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Revenue adds up; mixed-unit quantities don't.
                          if (metric == ProductMetric.revenue)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                Fmt.moneyCompact(total.toStringAsFixed(2)),
                                key: const Key('productTotal'),
                                style: AppTypography.bodyStrong.copyWith(
                                  color: t.textPrimary,
                                  fontFeatures: AppTypography.tabular,
                                ),
                              ),
                            ),
                          Text(
                            metric == ProductMetric.revenue
                                ? l.productSales
                                : l.quantity,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: t.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );

    // Beside the donut: one line per slice, the share on the right.
    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s1),
              child: SkeletonLine(style: AppTypography.body, width: 120),
            )
        else
          for (final s in slices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s1),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: s.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: Space.s2),
                  Expanded(
                    child: Text(
                      s.others
                          ? '${l.reportOthers} · ${Fmt.count('${s.ids.length}')}'
                          : s.label,
                      key: s.others ? const Key('othersLegend') : null,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        color: t.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s2),
                  Text(
                    pctOf(s.value),
                    style: AppTypography.bodyStrong.copyWith(
                      color: t.textPrimary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );

    // Nothing to divide: no donut, the list says so.
    final summary = !loading && total <= 0
        ? (rows.isEmpty
              ? null
              : ReportEmpty(
                  icon: Icons.pie_chart_outline,
                  text: l.noReportData,
                ))
        : LayoutBuilder(
            // Too narrow for the legend beside the donut: stack them.
            builder: (context, c) => c.maxWidth < 300
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: donut),
                      const SizedBox(height: Space.s3),
                      legend,
                    ],
                  )
                : Row(
                    children: [
                      donut,
                      const SizedBox(width: Space.s4),
                      Expanded(child: legend),
                    ],
                  ),
          );

    final note = metric == ProductMetric.quantity
        ? Padding(
            padding: const EdgeInsets.only(top: Space.s3),
            child: Text(
              l.mixedUnitsNote,
              key: const Key('mixedUnitsNote'),
              style: AppTypography.caption.copyWith(color: t.textTertiary),
            ),
          )
        : null;

    final list = loading
        ? const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_ProductBlock(row: null), _ProductBlock(row: null)],
          )
        : rows.isEmpty
        ? ReportEmpty(icon: Icons.inventory_2_outlined, text: l.noReportData)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in rows)
                _ProductBlock(
                  row: p,
                  color: colorOf(p),
                  share: metric == ProductMetric.revenue
                      ? l.productRevenueShare(pctOf(valueOf(p)))
                      : l.productQuantityShare(pctOf(valueOf(p))),
                  fraction: fractionOf(valueOf(p)),
                ),
            ],
          );

    final overview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [?summary, ?note],
    );

    return AppCard(
      key: const Key('productSales'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const SizedBox(height: Space.s3),
          tabs,
          const SizedBox(height: Space.s4),
          if (wide && summary != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 340, child: overview),
                const SizedBox(width: Space.s5),
                Expanded(child: list),
              ],
            )
          else ...[
            if (summary != null || note != null) ...[
              overview,
              const SizedBox(height: Space.s3),
              Divider(height: 1, color: t.border),
              const SizedBox(height: Space.s1),
            ],
            list,
          ],
        ],
      ),
    );
  }
}

/// One product: name and amount, how much was sold and its share, then a
/// bar in the product's colour as long as that share. [row] null = loading.
class _ProductBlock extends StatelessWidget {
  const _ProductBlock({
    required this.row,
    this.color,
    this.share,
    this.fraction = 0,
  });

  final ProductSales? row;
  final Color? color;
  final String? share;

  /// 0..1 of the total, the bar's length.
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final p = row;
    final strong = AppTypography.bodyStrong.copyWith(
      color: t.textPrimary,
      fontFeatures: AppTypography.tabular,
    );
    final small = AppTypography.caption.copyWith(
      color: t.textSecondary,
      fontFeatures: AppTypography.tabular,
    );
    return Padding(
      key: p == null ? null : Key('productSales-${p.productId}'),
      padding: const EdgeInsets.symmetric(vertical: Space.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: p == null
                    ? SkeletonLine(style: AppTypography.bodyStrong, width: 120)
                    : Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: strong,
                      ),
              ),
              const SizedBox(width: Space.s3),
              p == null
                  ? SkeletonLine(
                      style: AppTypography.bodyStrong,
                      width: 72,
                      sample: '₹0',
                    )
                  : Text(Fmt.money(p.amount), style: strong),
            ],
          ),
          const SizedBox(height: Space.s1),
          Row(
            children: [
              Expanded(
                child: p == null
                    ? SkeletonLine(style: AppTypography.caption, width: 90)
                    : Text(
                        l.productUnitsSold(Fmt.count(p.quantity)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: small,
                      ),
              ),
              const SizedBox(width: Space.s3),
              Flexible(
                child: p == null
                    ? SkeletonLine(style: AppTypography.caption, width: 110)
                    : Text(
                        share ?? '',
                        key: Key('productShare-${p.productId}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: small,
                      ),
              ),
            ],
          ),
          const SizedBox(height: Space.s2),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: t.surfaceVariant),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: ColoredBox(color: color ?? t.surfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Monthly breakdown ────────────────────────────────────────────────────

/// One month as a card (phones and tablets): name and net profit, then
/// Sales · Purchases · Expenses. [month] null = loading.
class ReportMonthCard extends StatelessWidget {
  const ReportMonthCard({super.key, required this.month});

  final MonthProfit? month;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final m = month;

    Widget figure(String label, String? value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: 2),
          _Amount(value: value, style: AppTypography.bodyStrong),
        ],
      ),
    );

    return AppCard(
      key: m == null ? null : Key('month-${m.month}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Month left, net profit pinned to the right edge.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: m == null
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonLine(
                          style: AppTypography.title,
                          width: 90,
                        ),
                      )
                    : Text(
                        Fmt.month(m.month),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: t.textPrimary,
                        ),
                      ),
              ),
              const SizedBox(width: Space.s3),
              if (m == null)
                SkeletonLine(style: AppTypography.title, width: 80)
              else
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      Fmt.money(m.netProfit),
                      style: AppTypography.title.copyWith(
                        color: netToneColors(t, netTone(m.netProfit)).$1,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s3),
          Row(
            children: [
              figure(l.salesWithTax, m?.sales),
              const SizedBox(width: Space.s3),
              figure(l.purchases, m?.purchases),
              const SizedBox(width: Space.s3),
              figure(l.reportExpenses, m?.expenses),
            ],
          ),
        ],
      ),
    );
  }
}

/// An amount that shrinks to fit but keeps its full line height (so a
/// placeholder of the same style is the same height).
class _Amount extends StatelessWidget {
  const _Amount({
    required this.value,
    required this.style,
    this.color,
    this.end = false,
  });

  final String? value;
  final TextStyle style;
  final Color? color;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final align = end ? Alignment.centerRight : Alignment.centerLeft;
    if (value == null) {
      return Align(
        alignment: align,
        child: SkeletonLine(style: style, width: 72),
      );
    }
    return Stack(
      alignment: align,
      children: [
        Text('0', style: style.copyWith(color: Colors.transparent)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align,
          child: Text(
            Fmt.money(value),
            style: style.copyWith(
              color: color ?? context.tokens.textPrimary,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ),
      ],
    );
  }
}

/// All months as one table (desktop, ≥ 1024): Month · Sales · Purchases ·
/// Expenses · Net profit. [months] null = loading (two placeholder rows).
class ReportMonthTable extends StatelessWidget {
  const ReportMonthTable({super.key, required this.months});

  /// Newest first.
  final List<MonthProfit>? months;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final head = AppTypography.label.copyWith(color: t.textTertiary);

    Widget cells(List<Widget> c) => Row(
      children: [
        Expanded(flex: 3, child: c[0]),
        for (final w in c.skip(1)) ...[
          const SizedBox(width: Space.s3),
          Expanded(flex: 3, child: w),
        ],
      ],
    );

    Widget headCell(String s, {bool end = true}) => Text(
      s,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: end ? TextAlign.end : TextAlign.start,
      style: head,
    );

    Widget row(MonthProfit? m) => Padding(
      key: m == null ? null : Key('month-${m.month}'),
      padding: const EdgeInsets.symmetric(vertical: Space.s3),
      child: cells([
        if (m == null)
          SkeletonLine(style: AppTypography.bodyStrong, width: 90)
        else
          Text(
            Fmt.month(m.month),
            style: AppTypography.bodyStrong.copyWith(color: t.textPrimary),
          ),
        _Amount(value: m?.sales, style: AppTypography.body, end: true),
        _Amount(value: m?.purchases, style: AppTypography.body, end: true),
        _Amount(value: m?.expenses, style: AppTypography.body, end: true),
        _Amount(
          value: m?.netProfit,
          style: AppTypography.bodyStrong,
          end: true,
          color: m == null ? null : netToneColors(t, netTone(m.netProfit)).$1,
        ),
      ]),
    );

    final rows = months;
    return AppCard(
      key: const Key('monthTable'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s2),
            child: cells([
              headCell(l.reportMonth, end: false),
              headCell(l.salesWithTax),
              headCell(l.purchases),
              headCell(l.reportExpenses),
              headCell(l.netProfit),
            ]),
          ),
          Divider(height: 1, color: t.border),
          if (rows == null)
            for (var i = 0; i < 2; i++) ...[
              if (i > 0) Divider(height: 1, color: t.border),
              row(null),
            ]
          else
            for (final (i, m) in rows.indexed) ...[
              if (i > 0) Divider(height: 1, color: t.border),
              row(m),
            ],
        ],
      ),
    );
  }
}

/// "Nothing in this period" placeholder with a relatable icon on top.
class ReportEmpty extends StatelessWidget {
  const ReportEmpty({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: t.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: t.textTertiary),
          ),
          const SizedBox(height: Space.s3),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: t.textTertiary),
          ),
        ],
      ),
    );
  }
}
