import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/data_changed.dart';
import '../../../../core/network/session.dart';
import '../../../../core/router/app_bar_actions.dart';
import '../../../../core/router/app_shell.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_menu.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/page_layout.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/reports_repository_impl.dart';
import '../../domain/reports.dart';
import '../report_export.dart';
import '../report_views.dart';
import '../widgets/report_sections.dart';
import '../widgets/report_view.dart';

/// Which monthly figure the trend chart shows.
enum TrendSeries { net, sales, purchases, expenses }

/// Reports = a business dashboard (03-AppFlow §9, 04-UI-UX §5.9):
/// period (sheet on a phone, chips on a wider screen) + Export →
/// net profit (Profit / Loss / Break-even) + Sales · Purchases · Expenses →
/// sales vs costs bars → product mix donut (revenue / quantity) → monthly
/// trend chart → month by month (cards on a phone, a table on a desktop).
///
/// Changing the period keeps the old numbers on screen, dimmed and marked
/// "Updating…", until the new ones arrive; Export waits for them. The first
/// load shows the same sections with placeholders, so nothing jumps.
class NetProfitPage extends ConsumerStatefulWidget {
  const NetProfitPage({super.key});

  @override
  ConsumerState<NetProfitPage> createState() => _NetProfitPageState();
}

class _NetProfitPageState extends ConsumerState<NetProfitPage> {
  ReportPeriod _period = ReportPeriod.thisMonth;
  DateRange _custom = const DateRange();

  ProductMetric _metric = ProductMetric.revenue;
  TrendSeries _trend = TrendSeries.net;

  NetProfitReport? _data;
  SalesReport? _sales;
  Object? _error;
  bool _loading = true;
  bool _exporting = false;

  /// Ignores answers to an older request.
  int _request = 0;

  String get _today => ref.read(businessDateProvider);

  DateRange get _range =>
      _period == ReportPeriod.custom ? _custom : reportRange(_period, _today);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final request = ++_request;
    // The old numbers stay (dimmed) until the new ones arrive.
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final repo = ref.read(reportsRepositoryProvider);
      final range = _range;
      // Both at once; the first failure shows (Future.wait rethrows it).
      final results = await Future.wait<Object>([
        repo.netProfit(range),
        repo.sales(range),
      ]);
      if (mounted && request == _request) {
        setState(() {
          _data = results[0] as NetProfitReport;
          _sales = results[1] as SalesReport;
          _loading = false;
        });
      }
    } on Failure catch (e) {
      if (mounted && request == _request) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  List<(ReportPeriod, String)> _presets(AppLocalizations l) => [
    (ReportPeriod.today, l.presetToday),
    (ReportPeriod.last7Days, l.presetLast7Days),
    (ReportPeriod.thisMonth, l.presetThisMonth),
    (ReportPeriod.lastMonth, l.presetLastMonth),
    (ReportPeriod.last3Months, l.presetLast3Months),
    (ReportPeriod.thisYear, l.presetThisYear),
    (ReportPeriod.custom, l.presetCustom),
  ];

  Future<void> _choose(ReportPeriod p) async {
    // The same preset again: nothing to fetch.
    if (p == _period && p != ReportPeriod.custom) return;
    var custom = _custom;
    if (p == ReportPeriod.custom) {
      final today = Ymd.parse(_today);
      final last = DateTime(today.year, today.month, today.day);
      final current = _period == ReportPeriod.custom ? _custom : _range;
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: last,
        initialDateRange: _pickerRange(current, last),
      );
      if (picked == null || !mounted) return;
      if (picked.start.isAfter(picked.end) || picked.end.isAfter(last)) {
        showMessage(context, context.l10n.invalidDateRange);
        return;
      }
      String ymd(DateTime d) =>
          Ymd.format(DateTime.utc(d.year, d.month, d.day));
      custom = DateRange(from: ymd(picked.start), to: ymd(picked.end));
      // The same custom range again: nothing to fetch.
      if (_period == ReportPeriod.custom &&
          custom.from == _custom.from &&
          custom.to == _custom.to) {
        return;
      }
    }
    setState(() {
      _period = p;
      _custom = custom;
    });
    unawaited(_load());
  }

  /// The picker opens on the range on screen, if it fits the picker's
  /// limits.
  DateTimeRange? _pickerRange(DateRange r, DateTime last) {
    if (r.from == null || r.to == null) return null;
    final a = Ymd.parse(r.from!);
    final b = Ymd.parse(r.to!);
    final start = DateTime(a.year, a.month, a.day);
    final end = DateTime(b.year, b.month, b.day);
    if (start.isBefore(DateTime(2020)) || end.isAfter(last)) return null;
    if (start.isAfter(end)) return null;
    return DateTimeRange(start: start, end: end);
  }

  Future<void> _openPeriodSheet() async {
    final l = context.l10n;
    final picked = await showModalBottomSheet<ReportPeriod>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (p, label) in _presets(l))
                ListTile(
                  key: Key('period-${p.name}'),
                  title: Text(label),
                  trailing: _period == p
                      ? Icon(Icons.check, color: sheet.tokens.primary)
                      : null,
                  selected: _period == p,
                  onTap: () => Navigator.of(sheet).pop(p),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) await _choose(picked);
  }

  Future<void> _export({required bool pdf}) async {
    final data = _data;
    if (data == null) return;
    final l = context.l10n;
    // Exactly what is on screen: the loaded report and its own dates.
    final view = netProfitView(l, data, sales: _sales);
    setState(() => _exporting = true);
    try {
      final name = reportFileName('net-profit', '${data.from}_${data.to}');
      final generated = l.generatedOn(
        Fmt.dateTime(DateTime.now().toUtc().toIso8601String()),
      );
      if (pdf) {
        await sharePdf(
          await buildReportPdf(
            view,
            generatedOn: generated,
            accent: AppColors.accent(
              ref.read(themeControllerProvider).accent,
              Brightness.light,
            ).primary.toARGB32(),
          ),
          name,
        );
      } else {
        await shareExcel(buildReportExcel(view, generatedOn: generated), name);
      }
    } catch (_) {
      if (mounted) showMessage(context, l.exportFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A new sale, purchase or expense anywhere reloads the report.
    ref.onDataChanged({DataTag.reports}, () => unawaited(_load()));
    final l = context.l10n;
    final t = context.tokens;
    final reduced = Motion.reduced(context);
    // Placeholders only before the first answer; later loads keep the old
    // numbers on screen.
    final data = _data;
    final sales = _sales;
    final stale = _loading && data != null;
    final canExport =
        !_loading && !_exporting && _error == null && data != null;
    final range = _range;
    final dates = range.from == null
        ? ''
        : periodText(range.from!, range.to ?? range.from!);
    final presets = _presets(l);
    final periodLabel = presets.firstWhere((e) => e.$1 == _period).$2;

    final export = Builder(
      builder: (anchor) => TextButton.icon(
        key: const Key('reportExport'),
        onPressed: canExport
            ? () => showActionMenu(
                anchor,
                groups: [
                  [
                    ActionMenuItem(
                      icon: Icons.picture_as_pdf_outlined,
                      label: l.exportPdf,
                      onSelected: () => _export(pdf: true),
                    ),
                    ActionMenuItem(
                      icon: Icons.table_view_outlined,
                      label: l.exportExcel,
                      onSelected: () => _export(pdf: false),
                    ),
                  ],
                ],
              )
            : null,
        icon: const Icon(Icons.ios_share, size: 18),
        label: Text(l.export),
      ),
    );

    final datesLine = Row(
      key: const Key('reportDates'),
      children: [
        Flexible(
          child: Text(
            dates,
            style: AppTypography.caption.copyWith(color: t.textSecondary),
          ),
        ),
        if (stale) ...[
          const SizedBox(width: Space.s2),
          Text(
            l.reportUpdating,
            key: const Key('reportUpdating'),
            style: AppTypography.caption.copyWith(color: t.primary),
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: ShellMenuButton.maybe(context),
        // The section's name (the sidebar says Reports too).
        title: Text(l.navReports),
        actions: const [AppBarActions()],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < Breakpoints.medium;
          final wide = box.maxWidth >= Breakpoints.expanded;

          final toolbar = compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: OutlinedButton.icon(
                              key: const Key('reportPeriods'),
                              onPressed: _openPeriodSheet,
                              icon: const Icon(Icons.date_range, size: 18),
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      periodLabel,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.arrow_drop_down, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                        export,
                      ],
                    ),
                    const SizedBox(height: Space.s1),
                    datesLine,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      key: const Key('reportPeriods'),
                      spacing: Space.s2,
                      runSpacing: Space.s1,
                      children: [
                        for (final (p, label) in presets)
                          CompactChoiceChip(
                            key: Key('period-${p.name}'),
                            label: label,
                            selected: _period == p,
                            onSelected: (_) => _choose(p),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(child: datesLine),
                        export,
                      ],
                    ),
                  ],
                );

          final net = ReportNetCard(
            key: const Key('netProfitCard'),
            net: data?.netProfit,
          );
          final kpis = KpiRow(
            children: [
              KpiChip(
                icon: Icons.trending_up,
                label: l.salesWithTax,
                value: Fmt.money(data?.sales),
                tint: KpiTint.sky,
                loading: data == null,
              ),
              KpiChip(
                icon: Icons.shopping_cart_outlined,
                label: l.purchases,
                value: Fmt.money(data?.purchases),
                tint: KpiTint.rose,
                loading: data == null,
              ),
              KpiChip(
                icon: Icons.receipt_long_outlined,
                label: l.reportExpenses,
                value: Fmt.money(data?.expenses),
                tint: KpiTint.amber,
                loading: data == null,
              ),
            ],
          );
          final comparison = ReportComparison(
            key: const Key('reportComparison'),
            data: data,
          );

          final content = <Widget>[
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        net,
                        const SizedBox(height: Space.s3),
                        kpis,
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s4),
                  Expanded(child: comparison),
                ],
              )
            else ...[
              net,
              const SizedBox(height: Space.s3),
              kpis,
              const SizedBox(height: Space.s3),
              comparison,
            ],
            SectionHeader(l.productSales),
            ReportProductMix(
              sales: sales,
              metric: _metric,
              onMetric: (m) => setState(() => _metric = m),
              wide: wide,
            ),
            SectionHeader(l.monthlyTrend),
            Wrap(
              key: const Key('chartSeries'),
              spacing: Space.s2,
              runSpacing: Space.s1,
              children: [
                for (final (s, label) in [
                  (TrendSeries.net, l.netProfit),
                  (TrendSeries.sales, l.salesWithTax),
                  (TrendSeries.purchases, l.purchases),
                  (TrendSeries.expenses, l.reportExpenses),
                ])
                  CompactChoiceChip(
                    key: Key('chartSeries-${s.name}'),
                    label: label,
                    selected: _trend == s,
                    onSelected: (_) => setState(() => _trend = s),
                  ),
              ],
            ),
            const SizedBox(height: Space.s2),
            AppCard(
              key: const Key('reportChart'),
              child: data == null
                  ? const _ChartPlaceholder()
                  : data.monthly.isEmpty
                  ? _Empty(l.noReportData)
                  : ReportBarChart(
                      chart: ReportChart(
                        title: _trendLabel(l),
                        kind: ReportChartKind.bars,
                        points: [
                          for (final m in data.monthly)
                            (
                              Fmt.month(m.month),
                              double.tryParse(_trendValue(m)) ?? 0,
                            ),
                        ],
                        valueText: (v) => Fmt.money(v.toStringAsFixed(2)),
                        shortLabel: (label) => label.split(' ').first,
                      ),
                    ),
            ),
            SectionHeader(l.byMonth),
            if (data != null && data.monthly.isEmpty)
              AppCard(child: _Empty(l.noReportData))
            else if (wide)
              ReportMonthTable(months: data?.monthly.reversed.toList())
            else if (data == null)
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(height: Space.s2),
                const ReportMonthCard(month: null),
              ]
            else
              // Newest month first.
              for (final (i, m) in data.monthly.reversed.indexed) ...[
                if (i > 0) const SizedBox(height: Space.s2),
                ReportMonthCard(month: m),
              ],
          ];

          return PageBody(
            maxWidth: 1200,
            onRefresh: _load,
            children: [
              toolbar,
              // A thin bar while a new period loads; the slot is always
              // there so nothing shifts.
              SizedBox(
                height: 4,
                child: stale && !reduced
                    ? const LinearProgressIndicator(
                        key: Key('reportProgress'),
                        minHeight: 2,
                      )
                    : null,
              ),
              const SizedBox(height: Space.s2),
              if (_error != null)
                ErrorState(
                  message: failureText(context, _error!),
                  onRetry: _load,
                )
              else
                Semantics(
                  // Screen readers hear that the numbers are being updated.
                  liveRegion: stale,
                  child: AnimatedOpacity(
                    key: const Key('reportContent'),
                    opacity: stale ? 0.55 : 1,
                    duration: reduced ? Duration.zero : Motion.base,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: content,
                    ),
                  ),
                ),
              const SizedBox(height: Space.s6),
            ],
          );
        },
      ),
    );
  }

  String _trendLabel(AppLocalizations l) => switch (_trend) {
    TrendSeries.net => l.netProfit,
    TrendSeries.sales => l.salesWithTax,
    TrendSeries.purchases => l.purchases,
    TrendSeries.expenses => l.reportExpenses,
  };

  String _trendValue(MonthProfit m) => switch (_trend) {
    TrendSeries.net => m.netProfit,
    TrendSeries.sales => m.sales,
    TrendSeries.purchases => m.purchases,
    TrendSeries.expenses => m.expenses,
  };
}

/// The chart card while loading: a few pulsing bars of the chart's height.
class _ChartPlaceholder extends StatelessWidget {
  const _ChartPlaceholder();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (final h in const [90.0, 140.0, 110.0, 160.0, 70.0])
          SkeletonBox(width: 18, height: h, radius: 4),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.s6),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTypography.body.copyWith(color: context.tokens.textTertiary),
    ),
  );
}
