import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/data_changed.dart';
import '../../../../core/network/optimistic.dart';
import '../../../../core/network/query_cache.dart';
import '../../../../core/network/session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/contact_launcher.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_menu.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/data_table_card.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/page_layout.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../products/presentation/pages/products_list_page.dart';
import '../../data/sales_repository_impl.dart';
import '../../domain/sale.dart';
import '../../../settings/data/settings_repository_impl.dart';
import '../receipt_pdf.dart';
import '../sale_labels.dart';
import '../widgets/sale_action_sheets.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';

/// Sale detail (04-UI-UX "Sale detail"). The invoice no. is the app bar
/// title only. Phone (< 600): overview pills → customer card (Call /
/// WhatsApp icons, opens the customer) → overall delivery progress (booking)
/// → item cards → money summary → payments (5 per page) → delivery history
/// (newest first, month groups) + Add delivery. Tablet (600–1023): overview | customer, item
/// grid. Desktop (≥ 1024): KPI row; items / payments / deliveries tables
/// left; customer, money summary and action buttons right. Actions
/// (03-AppFlow §5.2): Edit and ⋮ (app bar) with Add payment / Add delivery /
/// Close booking, receipts (F17, receipt_pdf.dart), Cancel booking, Delete;
/// long press deletes a payment or delivery.
class SaleDetailPage extends ConsumerStatefulWidget {
  const SaleDetailPage({super.key, required this.saleId});

  final String saleId;

  @override
  ConsumerState<SaleDetailPage> createState() => _SaleDetailPageState();
}

class _SaleDetailPageState extends ConsumerState<SaleDetailPage> {
  Sale? _sale;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _busy = false;

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final sale = await ref.read(salesRepositoryProvider).get(widget.saleId);
      if (mounted) setState(() => _sale = sale);
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Runs an action that returns the updated sale; shows its message.
  Future<void> _run(Future<(Sale, String)> Function() action) async {
    setState(() => _busy = true);
    try {
      final (sale, message) = await action();
      if (!mounted) return;
      setState(() => _sale = sale);
      showMessage(context, message);
    } on Failure catch (f) {
      if (mounted) showMessage(context, failureText(context, f));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _today => ref.read(businessDateProvider);

  Future<void> _addPayment() async {
    final input = await showAddPaymentSheet(
      context,
      sale: _sale!,
      today: _today,
    );
    if (input == null || !mounted) return;
    await _run(
      () => ref.read(salesRepositoryProvider).addPayment(widget.saleId, input),
    );
  }

  Future<void> _deletePayment(SalePayment p) async {
    final l = context.l10n;
    Sale? updated;
    await confirmDelete(
      context,
      title: l.deletePaymentTitle(Fmt.money(p.amount)),
      message: l.deletePaymentMessage,
      delete: () async {
        final (sale, message) = await ref
            .read(salesRepositoryProvider)
            .deletePayment(widget.saleId, p.id);
        updated = sale;
        return message;
      },
    );
    if (updated != null && mounted) setState(() => _sale = updated);
  }

  Future<void> _addDelivery() async {
    final input = await showAddDeliverySheet(
      context,
      sale: _sale!,
      today: _today,
    );
    if (input == null || !mounted) return;
    await _run(
      () => ref.read(salesRepositoryProvider).addDelivery(widget.saleId, input),
    );
  }

  Future<void> _deleteDelivery(SaleDelivery d) async {
    final l = context.l10n;
    Sale? updated;
    await confirmDelete(
      context,
      title: l.deleteDeliveryTitle,
      message: l.deleteDeliveryMessage(Fmt.date(d.deliveredDate)),
      delete: () async {
        final (sale, message) = await ref
            .read(salesRepositoryProvider)
            .deleteDelivery(widget.saleId, d.id);
        updated = sale;
        return message;
      },
    );
    if (updated != null && mounted) setState(() => _sale = updated);
  }

  Future<void> _close() async {
    final l = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l.closeBookingTitle,
      message: l.closeBookingMessage,
      confirmLabel: l.closeBooking,
      cancelLabel: l.keepBooking,
    );
    if (!ok || !mounted) return;
    await _run(() => ref.read(salesRepositoryProvider).close(widget.saleId));
  }

  Future<void> _cancel() async {
    final l = context.l10n;
    final sale = _sale!;
    final blocker = sale.deliveries.isNotEmpty
        ? l.removeDeliveriesFirst
        : sale.payments.isNotEmpty
        ? l.removePaymentsFirst
        : null;
    if (blocker != null) {
      // The server refuses too; explain instead of asking.
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.cancelBooking, style: dialogTitleStyle(context)),
          content: Text(blocker),
          actions: [
            FilledButton(
              style: dialogButtonStyle(context),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.ok),
            ),
          ],
        ),
      );
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: l.cancelBookingTitle(sale.summary.invoiceNo),
      message: l.cancelBookingMessage,
      confirmLabel: l.cancelBooking,
      cancelLabel: l.keepBooking,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run(() => ref.read(salesRepositoryProvider).cancel(widget.saleId));
  }

  Future<void> _edit() async {
    final updated = await context.push<Sale>('/sales/${widget.saleId}/edit');
    if (updated != null && mounted) setState(() => _sale = updated);
  }

  /// Builds the receipt PDF on the device, then shares it, prints it or
  /// sends it to the customer's WhatsApp.
  Future<void> _receipt(_ReceiptTo to) async {
    final l = context.l10n;
    final sale = _sale!;
    final accent = AppColors.accent(
      ref.read(themeControllerProvider).accent,
      Brightness.light,
    ).primary.toARGB32();
    setState(() => _busy = true);
    try {
      final factory = await ref.read(factorySettingsProvider.future);
      final bytes = await buildReceiptPdf(
        sale: sale,
        factory: factory,
        l: l,
        accent: accent,
        generatedOn: l.generatedOn(
          Fmt.dateTime(DateTime.now().toUtc().toIso8601String()),
        ),
      );
      final s = sale.summary;
      final name = receiptFileName(s.invoiceNo);
      switch (to) {
        case _ReceiptTo.share:
          await ReceiptOutput.share(bytes, name);
        case _ReceiptTo.print:
          await ReceiptOutput.print(bytes, name);
        case _ReceiptTo.whatsApp:
          final text = l.receiptWhatsAppText(
            factory.factoryName.isEmpty ? 'FlyAsh' : factory.factoryName,
            s.invoiceNo,
            Fmt.money(s.total),
            Fmt.money(s.dueAmount),
          );
          final sent = await ReceiptOutput.whatsApp(
            bytes,
            name,
            s.customerPhone!,
            text,
          );
          if (sent == WhatsAppSend.notInstalled && mounted) {
            showMessage(context, l.whatsAppNotInstalled);
          }
      }
    } catch (_) {
      if (mounted) showMessage(context, l.receiptFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final deleted = await confirmDelete(
      context,
      title: l.deleteSaleTitle(_sale!.summary.invoiceNo),
      message: l.deleteSaleMessage,
      delete: () => ref.read(salesRepositoryProvider).delete(widget.saleId),
    );
    if (deleted && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Reload in the background when this data changes anywhere.
    ref.onDataChanged({DataTag.sales}, () => unawaited(_load()));
    final l = context.l10n;
    final sale = _sale;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        title: Text(sale?.summary.invoiceNo ?? l.saleDetails),
        actions: [
          if (sale != null && !sale.summary.isCancelled)
            IconButton(
              tooltip: l.edit,
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (sale != null)
            ActionMenuButton(
              tooltip: l.moreActions,
              enabled: !_busy,
              groups: [
                [
                  if (!sale.summary.isCancelled &&
                      !Sale.isZeroAmount(sale.summary.dueAmount))
                    ActionMenuItem(
                      icon: Icons.add_card,
                      label: l.addPayment,
                      onSelected: _addPayment,
                    ),
                  if (sale.summary.status == 'booked')
                    ActionMenuItem(
                      icon: Icons.inventory_2_outlined,
                      label: l.addDelivery,
                      onSelected: _addDelivery,
                    ),
                  if (sale.summary.status == 'booked' &&
                      sale.deliveries.isNotEmpty)
                    ActionMenuItem(
                      icon: Icons.task_alt,
                      label: l.closeBooking,
                      onSelected: _close,
                    ),
                ],
                [
                  ActionMenuItem(
                    icon: Icons.chat_outlined,
                    label: l.sendReceiptWhatsApp,
                    // Needs the customer's number.
                    enabled: sale.summary.customerPhone?.isNotEmpty ?? false,
                    hint: (sale.summary.customerPhone?.isNotEmpty ?? false)
                        ? null
                        : l.noCustomerPhone,
                    onSelected: () => _receipt(_ReceiptTo.whatsApp),
                  ),
                  ActionMenuItem(
                    icon: Icons.share_outlined,
                    label: l.shareReceipt,
                    onSelected: () => _receipt(_ReceiptTo.share),
                  ),
                  ActionMenuItem(
                    icon: Icons.print_outlined,
                    label: l.printReceipt,
                    onSelected: () => _receipt(_ReceiptTo.print),
                  ),
                ],
                [
                  if (sale.summary.status == 'booked')
                    ActionMenuItem(
                      icon: Icons.cancel_outlined,
                      label: l.cancelBooking,
                      onSelected: _cancel,
                    ),
                ],
                [
                  ActionMenuItem(
                    icon: Icons.delete_outline,
                    label: l.deleteSale,
                    destructive: true,
                    onSelected: _delete,
                  ),
                ],
              ],
            ),
        ],
      ),
      body: sale == null
          ? (_error != null
                ? ErrorState(
                    message: failureText(context, _error!),
                    onRetry: _load,
                  )
                : const SaleDetailSkeleton())
          : AppRefreshIndicator(
              onRefresh: () => QueryCache.fresh(_load),
              child: width < Breakpoints.medium
                  ? _mobile(sale)
                  : width < Breakpoints.expanded
                  ? _tablet(sale)
                  : _desktop(sale),
            ),
    );
  }

  List<Widget> _actionButtons(Sale sale) {
    final l = context.l10n;
    final s = sale.summary;
    final busy = _busy;
    return [
      if (_canAddPayment(sale))
        FilledButton.icon(
          onPressed: busy ? null : _addPayment,
          icon: const Icon(Icons.add_card),
          label: Text(l.addPayment),
        ),
      if (s.status == 'booked')
        OutlinedButton.icon(
          onPressed: busy ? null : _addDelivery,
          icon: const Icon(Icons.inventory_2_outlined),
          label: Text(l.addDelivery),
        ),
      if (s.status == 'booked' && sale.deliveries.isNotEmpty)
        OutlinedButton.icon(
          onPressed: busy ? null : _close,
          icon: const Icon(Icons.task_alt),
          label: Text(l.closeBooking),
        ),
    ];
  }

  bool _isBooking(Sale sale) => sale.summary.type == 'booking';

  bool _showProgress(Sale sale) =>
      _isBooking(sale) && !sale.summary.isCancelled;

  Widget _deliveries(Sale sale, {bool table = false}) => _Deliveries(
    sale: sale,
    table: table,
    onDelete: _busy ? null : _deleteDelivery,
    onAdd: _busy ? null : _addDelivery,
    showAdd: sale.summary.status == 'booked',
  );

  bool _canAddPayment(Sale sale) =>
      !sale.summary.isCancelled && !Sale.isZeroAmount(sale.summary.dueAmount);

  Widget _payments(Sale sale) => _Payments(
    sale: sale,
    onDelete: _busy ? null : _deletePayment,
    onAdd: _busy ? null : _addPayment,
    showAdd: _canAddPayment(sale),
  );

  /// Phone (< 600): overview → customer → overall progress → items →
  /// payment info → deliveries (plus buttons on the Payments and Deliveries
  /// headers).
  Widget _mobile(Sale sale) => PageBody(
    maxWidth: 720,
    children: [
      _Overview(sale: sale),
      const SizedBox(height: Space.s3),
      _CustomerCard(sale: sale),
      if (_showProgress(sale)) ...[
        const SizedBox(height: Space.s3),
        _OverallProgress(sale: sale),
      ],
      const SizedBox(height: Space.s4),
      _Items(sale: sale),
      const SizedBox(height: Space.s4),
      _Summary(sale: sale),
      const SizedBox(height: Space.s4),
      _payments(sale),
      if (_isBooking(sale)) ...[
        const SizedBox(height: Space.s4),
        _deliveries(sale),
      ],
    ],
  );

  /// Tablet (600–1023): overview | customer side by side, items in a grid.
  Widget _tablet(Sale sale) => PageBody(
    maxWidth: 1000,
    children: [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Overview(sale: sale)),
            const SizedBox(width: Space.s3),
            Expanded(child: _CustomerCard(sale: sale)),
          ],
        ),
      ),
      if (_showProgress(sale)) ...[
        const SizedBox(height: Space.s3),
        _OverallProgress(sale: sale),
      ],
      const SizedBox(height: Space.s4),
      _Items(sale: sale),
      const SizedBox(height: Space.s4),
      _Summary(sale: sale),
      const SizedBox(height: Space.s4),
      _payments(sale),
      if (_isBooking(sale)) ...[
        const SizedBox(height: Space.s4),
        _deliveries(sale),
      ],
    ],
  );

  /// Desktop (≥ 1024): KPI row, then items / payments / deliveries tables on
  /// the left and customer, money summary and actions on the right.
  Widget _desktop(Sale sale) {
    final l = context.l10n;
    final s = sale.summary;
    final actions = _actionButtons(sale);
    final metrics = _SaleMetrics(sale);
    return PageBody(
      maxWidth: 1280,
      children: [
        _Overview(sale: sale),
        const SizedBox(height: Space.s3),
        KpiRow(
          children: [
            KpiChip(
              icon: Icons.receipt_long_outlined,
              label: l.total,
              value: Fmt.money(s.total),
            ),
            KpiChip(
              icon: Icons.payments_outlined,
              label: l.paid,
              value: Fmt.money(s.paidAmount),
              tint: KpiTint.green,
            ),
            KpiChip(
              icon: Icons.account_balance_wallet_outlined,
              label: l.due,
              value: Fmt.money(s.dueAmount),
              tint: KpiTint.rose,
            ),
            if (_showProgress(sale))
              KpiChip(
                icon: Icons.local_shipping_outlined,
                label: l.toDeliverValue,
                value: Fmt.money(metrics.pending.toString()),
                tint: KpiTint.amber,
              ),
          ],
        ),
        const SizedBox(height: Space.s4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showProgress(sale)) ...[
                    _OverallProgress(sale: sale),
                    const SizedBox(height: Space.s4),
                  ],
                  _Items(sale: sale, table: true),
                  const SizedBox(height: Space.s4),
                  _payments(sale),
                  if (_isBooking(sale)) ...[
                    const SizedBox(height: Space.s4),
                    _deliveries(sale, table: true),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.s4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CustomerCard(sale: sale),
                  const SizedBox(height: Space.s3),
                  _Summary(sale: sale),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: Space.s3),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l.actions,
                            style: AppTypography.title.copyWith(
                              color: context.tokens.textPrimary,
                            ),
                          ),
                          for (final a in actions) ...[
                            const SizedBox(height: Space.s2),
                            a,
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Item-value figures for a booking's delivery progress. Value-based (qty ×
/// unit price) so a cheap item does not weigh as much as an expensive one;
/// over-delivered quantity counts only up to what was ordered.
class _SaleMetrics {
  factory _SaleMetrics(Sale sale) {
    var ordered = Decimal.zero;
    var delivered = Decimal.zero;
    var pending = Decimal.zero;
    for (final i in sale.items) {
      final price = Decimal.tryParse(i.unitPrice) ?? Decimal.zero;
      final qty = Decimal.tryParse(i.quantity) ?? Decimal.zero;
      final got = Decimal.tryParse(i.deliveredQuantity) ?? Decimal.zero;
      ordered += qty * price;
      delivered += (got > qty ? qty : got) * price;
      pending += i.remaining * price;
    }
    final progress = ordered > Decimal.zero
        ? (delivered / ordered).toDouble().clamp(0.0, 1.0).toDouble()
        : 0.0;
    return _SaleMetrics._(pending, progress);
  }

  const _SaleMetrics._(this.pending, this.progress);

  final Decimal pending;
  final double progress;
}

/// Whole percent for display; never shows 100 % before it is complete.
int _percent(double p) {
  final v = (p * 100).round();
  return p < 1 && v >= 100 ? 99 : v;
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.value,
    required this.label,
    required this.text,
  });

  final double value;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: label,
      value: text,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            color: value == 1 ? t.success : t.primary,
            backgroundColor: t.surfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Type / status / payment pills, sale date, delivered date and notes. The
/// invoice number is the app bar title only.
class _Overview extends StatelessWidget {
  const _Overview({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = sale.summary;
    final booked = s.status == 'booked';

    String line(String label, String? ymd) => '$label: ${Fmt.date(ymd)}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(l.saleTypeText(s.type), tone: StatusTone.info),
              if (s.isCancelled)
                StatusPill(l.saleCancelled)
              else ...[
                StatusPill(
                  l.saleStatusText(s.status),
                  tone: booked ? StatusTone.info : StatusTone.success,
                ),
                StatusPill(
                  l.paymentStatusText(s.paymentStatus),
                  tone: StatusPill.toneFor(s.paymentStatus),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.s2),
          _Meta(icon: Icons.event, text: line(l.saleDate, s.saleDate)),
          if (sale.deliveredDate != null && s.type == 'booking')
            _Meta(
              icon: Icons.check_circle_outline,
              text: line(l.deliveredOn, sale.deliveredDate),
            ),
          if (sale.notes != null && sale.notes!.isNotEmpty)
            _Meta(icon: Icons.sticky_note_2_outlined, text: sale.notes!),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: Space.s1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: t.textTertiary),
          const SizedBox(width: Space.s2),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(color: t.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact customer card: avatar, name, phone, address; Call and WhatsApp
/// as icon buttons. Tapping the card opens the customer.
class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.sale});

  final Sale sale;

  Future<void> _contact(
    BuildContext context,
    Future<bool> Function(String) open,
  ) async {
    final ok = await open(sale.summary.customerPhone ?? '');
    if (!ok && context.mounted) {
      showMessage(context, context.l10n.couldNotOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final s = sale.summary;
    final name = s.customerName ?? '—';
    final phone = s.customerPhone;
    return AppCard(
      onTap: s.customerId == null
          ? null
          : () => context.push('/customers/${s.customerId}'),
      child: Row(
        children: [
          InitialsAvatar(name),
          const SizedBox(width: Space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.title.copyWith(color: t.textPrimary),
                ),
                if (phone != null)
                  Text(
                    phone,
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                if (sale.customerAddress != null &&
                    sale.customerAddress!.isNotEmpty)
                  Text(
                    sale.customerAddress!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: t.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          if (phone != null) ...[
            IconButton(
              tooltip: l.call,
              onPressed: () => _contact(context, ContactLauncher.call),
              icon: Icon(Icons.call_outlined, color: t.primary),
            ),
            IconButton(
              tooltip: l.whatsApp,
              onPressed: () => _contact(context, ContactLauncher.whatsApp),
              icon: Icon(Icons.chat_outlined, color: t.success),
            ),
          ] else if (s.customerId != null)
            Icon(Icons.chevron_right, color: t.textTertiary),
        ],
      ),
    );
  }
}

/// Booking only: value-based progress of the whole order.
class _OverallProgress extends StatelessWidget {
  const _OverallProgress({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final m = _SaleMetrics(sale);
    final percentText = l.percentDelivered('${_percent(m.progress)}');
    final pending = !Sale.isZeroAmount(m.pending.toString());
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.s3,
            runSpacing: Space.s1,
            children: [
              Text(
                l.overallDeliveryProgress,
                style: AppTypography.title.copyWith(color: t.textPrimary),
              ),
              Text(
                percentText,
                style: AppTypography.bodyStrong.copyWith(
                  color: m.progress == 1 ? t.success : t.primary,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s2),
          _ProgressBar(
            value: m.progress,
            label: l.overallDeliveryProgress,
            text: percentText,
          ),
          if (pending) ...[
            const SizedBox(height: Space.s2),
            Text(
              l.pendingAmount(Fmt.money(m.pending.toString())),
              style: AppTypography.caption.copyWith(
                color: t.textSecondary,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Items (n)": one card with the items split by dividers on phone and
/// tablet, a table on desktop. Booking items carry ordered / delivered / remaining and progress.
class _Items extends StatelessWidget {
  const _Items({required this.sale, this.table = false});

  final Sale sale;
  final bool table;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final booking = sale.summary.type == 'booking' && !sale.summary.isCancelled;
    final title = Padding(
      padding: const EdgeInsets.only(bottom: Space.s2),
      child: Text(
        l.itemsCount('${sale.items.length}'),
        style: AppTypography.title.copyWith(color: t.textPrimary),
      ),
    );

    Widget body;
    if (table) {
      body = _ItemsTable(items: sale.items, booking: booking);
    } else {
      body = AppCard(
        key: const ValueKey('saleItemsCard'),
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < sale.items.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: t.border),
              _ItemCard(item: sale.items[i], booking: booking),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [title, body],
    );
  }
}

/// One item: name (wraps), qty × price and line total; for a booking also
/// ordered / delivered / remaining, a progress bar, % delivered and the
/// value still pending. Money never ellipsizes.
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.booking});

  final SaleItem item;
  final bool booking;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final p = item.deliveryProgress;
    final done = p == 1;
    final pending =
        item.remaining * (Decimal.tryParse(item.unitPrice) ?? Decimal.zero);
    final percentText = l.percentDelivered('${_percent(p)}');
    return Padding(
      padding: const EdgeInsets.all(Space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductIcon(seed: item.productName, size: 40),
              const SizedBox(width: Space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      style: AppTypography.title.copyWith(color: t.textPrimary),
                    ),
                    Text(
                      '${Fmt.count(item.quantity)} × ${Fmt.money(item.unitPrice)}',
                      style: AppTypography.caption.copyWith(
                        color: t.textSecondary,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s2),
              Text(
                Fmt.money(item.lineTotal),
                style: AppTypography.bodyStrong.copyWith(
                  color: t.textPrimary,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
          if (booking) ...[
            const SizedBox(height: Space.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Stat(label: l.ordered, value: Fmt.count(item.quantity)),
                _Stat(
                  label: l.delivered,
                  value: Fmt.count(item.deliveredQuantity),
                ),
                _Stat(
                  label: l.remaining,
                  value: Fmt.count(item.remaining.toString()),
                ),
              ],
            ),
            const SizedBox(height: Space.s2),
            _ProgressBar(value: p, label: item.productName, text: percentText),
            const SizedBox(height: Space.s2),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.s3,
              runSpacing: Space.s1,
              children: [
                if (done)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, size: 16, color: t.success),
                      const SizedBox(width: Space.s1),
                      Text(
                        l.fullyDelivered,
                        style: AppTypography.caption.copyWith(color: t.success),
                      ),
                    ],
                  )
                else
                  Text(
                    percentText,
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                if (pending > Decimal.zero)
                  Text(
                    l.pendingAmount(Fmt.money(pending.toString())),
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(color: t.textTertiary),
          ),
          Text(
            value,
            style: AppTypography.bodyStrong.copyWith(
              color: t.textPrimary,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// A table cell that shrinks instead of cutting money or numbers.
class _Fit extends StatelessWidget {
  const _Fit(this.text, {this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: (strong ? AppTypography.bodyStrong : AppTypography.body)
            .copyWith(
              color: strong ? t.textPrimary : t.textSecondary,
              fontFeatures: AppTypography.tabular,
            ),
      ),
    );
  }
}

class _ItemsTable extends StatelessWidget {
  const _ItemsTable({required this.items, required this.booking});

  final List<SaleItem> items;
  final bool booking;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    Widget name(SaleItem i) => Row(
      children: [
        ProductIcon(seed: i.productName, size: 32),
        const SizedBox(width: Space.s2),
        Expanded(
          child: Text(
            i.productName,
            style: AppTypography.bodyStrong.copyWith(color: t.textPrimary),
          ),
        ),
      ],
    );
    if (!booking) {
      return DataTableCard(
        columns: [
          TableColumnDef(l.product, flex: 4),
          TableColumnDef(l.unitPriceLabel, flex: 2, alignEnd: true),
          TableColumnDef(l.quantity, flex: 2, alignEnd: true),
          TableColumnDef(l.total, flex: 2, alignEnd: true),
        ],
        rows: [
          for (final i in items)
            [
              name(i),
              _Fit(Fmt.money(i.unitPrice)),
              _Fit(Fmt.count(i.quantity)),
              _Fit(Fmt.money(i.lineTotal), strong: true),
            ],
        ],
      );
    }
    return DataTableCard(
      columns: [
        TableColumnDef(l.product, flex: 4),
        TableColumnDef(l.unitPriceLabel, flex: 2, alignEnd: true),
        TableColumnDef(l.ordered, flex: 2, alignEnd: true),
        TableColumnDef(l.delivered, flex: 2, alignEnd: true),
        TableColumnDef(l.remaining, flex: 2, alignEnd: true),
        TableColumnDef(l.total, flex: 2, alignEnd: true),
        TableColumnDef(l.toDeliverValue, flex: 2, alignEnd: true),
      ],
      rows: [
        for (final i in items)
          [
            // Progress sits under the name, so the numbers keep their room.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                name(i),
                const SizedBox(height: Space.s2),
                Row(
                  children: [
                    Expanded(
                      child: _ProgressBar(
                        value: i.deliveryProgress,
                        label: i.productName,
                        text: l.percentDelivered(
                          '${_percent(i.deliveryProgress)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.s2),
                    Text(
                      '${_percent(i.deliveryProgress)}%',
                      style: AppTypography.caption.copyWith(
                        color: i.deliveryProgress == 1
                            ? t.success
                            : t.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            _Fit(Fmt.money(i.unitPrice)),
            _Fit(Fmt.count(i.quantity)),
            _Fit(Fmt.count(i.deliveredQuantity)),
            _Fit(Fmt.count(i.remaining.toString())),
            _Fit(Fmt.money(i.lineTotal), strong: true),
            _Fit(
              Fmt.money(
                (i.remaining * (Decimal.tryParse(i.unitPrice) ?? Decimal.zero))
                    .toString(),
              ),
            ),
          ],
      ],
    );
  }
}

/// Delivery history, newest first and grouped by month. Long press → Delete
/// (or the ⋮ cell in the desktop table). A flat table on desktop.
class _Deliveries extends StatelessWidget {
  const _Deliveries({
    required this.sale,
    this.onDelete,
    this.onAdd,
    this.showAdd = false,
    this.table = false,
  });

  final Sale sale;

  /// Delete on each delivery (null while an action runs). Also on a
  /// delivered (or closed) booking: deleting reopens it as Booked.
  final ValueChanged<SaleDelivery>? onDelete;

  /// Plus button on the header (null = disabled while busy).
  final VoidCallback? onAdd;
  final bool showAdd;
  final bool table;

  void _openMenu(BuildContext anchor, SaleDelivery d) {
    final l = anchor.l10n;
    showActionMenu(
      anchor,
      groups: [
        [
          ActionMenuItem(
            icon: Icons.delete_outline,
            label: l.delete,
            destructive: true,
            onSelected: () => onDelete!(d),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final names = {for (final i in sale.items) i.id: i.productName};
    final canDelete = onDelete != null && !sale.summary.isCancelled;
    final visible = [...sale.deliveries]
      ..sort((a, b) => b.deliveredDate.compareTo(a.deliveredDate));

    String products(SaleDelivery d) => [
      for (final i in d.items)
        '${names[i.saleItemId] ?? ''} ${Fmt.count(i.quantity)}',
    ].join(', ');

    final header = DetailSectionHeader(
      l.deliveriesCount(sale.deliveries.length),
      showAdd: showAdd,
      onAdd: onAdd,
      addTooltip: l.addDelivery,
    );

    final List<Widget> content;
    if (visible.isEmpty) {
      content = [
        EmptyCard(icon: Icons.local_shipping_outlined, text: l.noDeliveriesYet),
      ];
    } else if (table) {
      content = [
        DataTableCard(
          columns: [
            TableColumnDef(l.date, flex: 2),
            TableColumnDef(l.product, flex: 4),
            TableColumnDef(l.quantity, flex: 2, alignEnd: true),
            TableColumnDef(l.amount, flex: 2, alignEnd: true),
            TableColumnDef(l.actions, alignEnd: true),
          ],
          rows: [
            for (final d in visible)
              [
                _Fit(Fmt.date(d.deliveredDate), strong: true),
                Text(
                  [
                    // One product: the quantity column already says how
                    // many; several: keep each product's own quantity.
                    if (d.items.length == 1)
                      names[d.items.first.saleItemId] ?? ''
                    else
                      products(d),
                    if ((d.note ?? '').isNotEmpty) d.note!,
                  ].join(' · '),
                  style: AppTypography.body.copyWith(color: t.textSecondary),
                ),
                _Fit(
                  Fmt.count(
                    d.items
                        .fold(
                          Decimal.zero,
                          (s, i) =>
                              s +
                              (Decimal.tryParse(i.quantity) ?? Decimal.zero),
                        )
                        .toString(),
                  ),
                ),
                _Fit(Fmt.money(d.amount), strong: true),
                if (canDelete)
                  Builder(
                    builder: (cell) => IconButton(
                      tooltip: l.delete,
                      onPressed: () => _openMenu(cell, d),
                      icon: const Icon(Icons.more_vert),
                    ),
                  )
                else
                  const SizedBox.shrink(),
              ],
          ],
        ),
      ];
    } else {
      // Month groups, newest first.
      final groups = <String, List<SaleDelivery>>{};
      for (final d in visible) {
        final key = d.deliveredDate.length >= 7
            ? d.deliveredDate.substring(0, 7)
            : d.deliveredDate;
        (groups[key] ??= []).add(d);
      }
      // One card per month: the month label on top, then a timeline of
      // deliveries (a truck dot on a line), each with one line per product.
      content = [
        for (final e in groups.entries) ...[
          AppCard(
            key: ValueKey('deliveryMonth-${e.key}'),
            padding: const EdgeInsets.only(top: Space.s4, bottom: Space.s1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.s4),
                  child: Text(
                    Fmt.month(e.key).toUpperCase(),
                    style: AppTypography.label.copyWith(color: t.textTertiary),
                  ),
                ),
                const SizedBox(height: Space.s1),
                for (final (i, d) in e.value.indexed)
                  _DeliveryEntry(
                    key: ValueKey(d.id),
                    delivery: d,
                    names: names,
                    first: i == 0,
                    last: i == e.value.length - 1,
                    onLongPress: !canDelete ? null : (row) => _openMenu(row, d),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.s3),
        ],
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, ...content],
    );
  }
}

/// One delivery on the month timeline:
///
///   (🚚)  27 Nov 2026                      ₹1,800
///    │    Cement Brick                     300 pcs
///    │    Big Fly Ash Brick                150 pcs
///
/// The line joins the dots of the month's deliveries; a divider separates
/// entries. Long press opens the row menu (Delete).
class _DeliveryEntry extends StatelessWidget {
  const _DeliveryEntry({
    super.key,
    required this.delivery,
    required this.names,
    required this.first,
    required this.last,
    this.onLongPress,
  });

  final SaleDelivery delivery;
  final Map<String, String> names;
  final bool first;
  final bool last;
  final ValueChanged<BuildContext>? onLongPress;

  static const _dot = 36.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final d = delivery;
    final caption = AppTypography.caption.copyWith(color: t.textSecondary);
    final line = Container(width: 2, color: t.border);

    return Builder(
      builder: (row) => ListRowSurface(
        onLongPress: onLongPress == null ? null : () => onLongPress!(row),
        padding: const EdgeInsets.symmetric(horizontal: Space.s4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timeline: line above the dot (not on the first), the dot,
              // line below (not on the last).
              SizedBox(
                width: _dot,
                child: Column(
                  children: [
                    SizedBox(height: Space.s3, child: first ? null : line),
                    Container(
                      width: _dot,
                      height: _dot,
                      decoration: BoxDecoration(
                        color: t.successBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.local_shipping_outlined,
                        size: 18,
                        color: t.success,
                      ),
                    ),
                    Expanded(child: last ? const SizedBox() : line),
                  ],
                ),
              ),
              const SizedBox(width: Space.s3),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: last
                        ? null
                        : Border(bottom: BorderSide(color: t.border)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: Space.s3 + 8,
                      bottom: Space.s3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                Fmt.date(d.deliveredDate),
                                style: AppTypography.bodyStrong.copyWith(
                                  color: t.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: Space.s2),
                            Text(
                              Fmt.money(d.amount),
                              style: AppTypography.bodyStrong.copyWith(
                                color: t.textPrimary,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                          ],
                        ),
                        for (final i in d.items) ...[
                          const SizedBox(height: Space.s1),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  names[i.saleItemId] ?? '',
                                  style: caption,
                                ),
                              ),
                              const SizedBox(width: Space.s2),
                              Text(
                                l.piecesCount(Fmt.count(i.quantity)),
                                style: caption.copyWith(
                                  fontFeatures: AppTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if ((d.note ?? '').isNotEmpty) ...[
                          const SizedBox(height: Space.s1),
                          Text(
                            d.note!,
                            style: AppTypography.caption.copyWith(
                              color: t.textTertiary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final s = sale.summary;
    final dueZero = Sale.isZeroAmount(s.dueAmount);
    String money(String v) => Fmt.money(v);
    // A booking's bill is for the whole order; these two lines split it into
    // what the deliveries already carried and what is still to deliver.
    final booking = s.type == 'booking' && !s.isCancelled;
    final delivered = sale.deliveries.fold(
      Decimal.zero,
      (sum, d) => sum + (Decimal.tryParse(d.amount) ?? Decimal.zero),
    );
    final total = Decimal.tryParse(s.total) ?? Decimal.zero;
    final toDeliver = total > delivered ? total - delivered : Decimal.zero;
    // Paid so far against goods delivered so far: money still with the owner
    // for goods not delivered yet, or what the customer owes for goods
    // already delivered.
    final paid = Decimal.tryParse(s.paidAmount) ?? Decimal.zero;
    final advanceLeft = paid >= delivered;
    final balance = advanceLeft ? paid - delivered : delivered - paid;

    return LineItemSummaryCard(
      title: l.amountSummary,
      lines: [
        SummaryLine(l.subtotal, money(sale.subtotal)),
        if (!Sale.isZeroAmount(sale.transportCharge))
          SummaryLine(l.transport, '+ ${money(sale.transportCharge)}'),
        if (!Sale.isZeroAmount(sale.discount))
          SummaryLine(l.discount, '− ${money(sale.discount)}'),
        if (!Sale.isZeroAmount(sale.taxAmount))
          SummaryLine(
            l.taxLine(
              (Decimal.tryParse(sale.taxPercent) ?? Decimal.zero).toString(),
            ),
            '+ ${money(sale.taxAmount)}',
          ),
        SummaryLine(
          l.total,
          money(s.total),
          emphasis: true,
          dividerBefore: true,
        ),
        if (booking) ...[
          SummaryLine(
            l.deliveredValue,
            money(delivered.toString()),
            dividerBefore: true,
          ),
          SummaryLine(l.toDeliverValue, money(toDeliver.toString())),
        ],
        SummaryLine(
          l.paid,
          money(s.paidAmount),
          dividerBefore: true,
          color: t.success,
        ),
        if (booking)
          SummaryLine(
            advanceLeft ? l.advanceLeft : l.dueOnDelivered,
            money(balance.toString()),
            emphasis: true,
            color: balance == Decimal.zero
                ? t.textTertiary
                : advanceLeft
                ? t.info
                : t.error,
          ),
        SummaryLine(
          l.due,
          money(s.dueAmount),
          emphasis: true,
          color: dueZero || s.isCancelled ? t.textTertiary : t.error,
        ),
      ],
    );
  }
}

/// Payments, a page of [pageSize] at a time with a Previous / Next pager
/// under the list once there are more.
class _Payments extends ConsumerStatefulWidget {
  const _Payments({
    required this.sale,
    this.onDelete,
    this.onAdd,
    this.showAdd = false,
  });

  final Sale sale;

  /// Plus button on the header (null = disabled while busy).
  final VoidCallback? onAdd;
  final bool showAdd;

  /// Long press → Delete on each payment (null while an action runs).
  final ValueChanged<SalePayment>? onDelete;

  static const pageSize = 5;

  @override
  ConsumerState<_Payments> createState() => _PaymentsState();
}

class _PaymentsState extends ConsumerState<_Payments> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final onDelete = widget.onDelete;
    final payments = [
      for (final p in widget.sale.payments)
        if (!ref.isRemoved(p.id)) p,
    ];
    const size = _Payments.pageSize;
    final pages = payments.isEmpty ? 1 : (payments.length + size - 1) ~/ size;
    // A delete can empty the last page: stay on the last one left.
    final page = _page.clamp(0, pages - 1);
    final from = page * size;
    final to = (from + size).clamp(0, payments.length);

    return DetailSection(
      title: l.paymentsCount('${payments.length}'),
      empty: l.noPaymentsYet,
      emptyIcon: Icons.payments_outlined,
      showAdd: widget.showAdd,
      onAdd: widget.onAdd,
      addTooltip: l.addPayment,
      footer: pages <= 1
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: Space.s1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    l.pageRange('${from + 1}', '$to', '${payments.length}'),
                    style: AppTypography.label.copyWith(color: t.textTertiary),
                  ),
                  const SizedBox(width: Space.s1),
                  IconButton(
                    tooltip: l.previous,
                    onPressed: page == 0
                        ? null
                        : () => setState(() => _page = page - 1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: l.next,
                    onPressed: page >= pages - 1
                        ? null
                        : () => setState(() => _page = page + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
      children: [
        for (final p in payments.sublist(from, to))
          DetailRow(
            key: ValueKey(p.id),
            leading: PaymentAvatar(paymentMethodIcon(p.method)),
            title:
                '${Fmt.date(p.paymentDate)} · ${l.paymentMethodText(p.method)}',
            subtitle: [if ((p.note ?? '').isNotEmpty) p.note!].join(' · '),
            amount: Fmt.money(p.amount),
            amountColor: t.success,
            onLongPress: onDelete == null
                ? null
                : (row) => showActionMenu(
                    row,
                    groups: [
                      [
                        ActionMenuItem(
                          icon: Icons.delete_outline,
                          label: l.deletePayment,
                          destructive: true,
                          onSelected: () => onDelete(p),
                        ),
                      ],
                    ],
                  ),
          ),
      ],
    );
  }
}

/// Sale detail while loading: header, customer, items, money and payments;
/// two columns on wide screens like the real page.
class SaleDetailSkeleton extends StatelessWidget {
  const SaleDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const header = SkeletonHeader(avatar: false);
    const customer = SkeletonHeader(buttons: 2);
    const items = SkeletonLines(count: 3, title: true);
    const money = SkeletonLines(count: 6, title: true);
    const payments = SkeletonLines(count: 2, title: true);
    const gap = SizedBox(height: Space.s3);
    final width = MediaQuery.sizeOf(context).width;
    if (width >= Breakpoints.expanded) {
      return const DetailSkeleton(
        maxWidth: 1280,
        children: [
          header,
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(children: [items, gap, payments]),
              ),
              SizedBox(width: Space.s4),
              Expanded(child: Column(children: [customer, gap, money])),
            ],
          ),
        ],
      );
    }
    if (width >= Breakpoints.medium) {
      return const DetailSkeleton(
        maxWidth: 1000,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: header),
              SizedBox(width: Space.s3),
              Expanded(child: customer),
            ],
          ),
          gap,
          items,
          gap,
          money,
          gap,
          payments,
        ],
      );
    }
    return const DetailSkeleton(
      children: [header, gap, customer, gap, items, gap, money, gap, payments],
    );
  }
}

enum _ReceiptTo { share, print, whatsApp }
