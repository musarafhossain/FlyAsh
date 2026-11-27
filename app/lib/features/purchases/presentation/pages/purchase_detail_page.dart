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
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/contact_launcher.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_menu.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/page_layout.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../products/presentation/pages/products_list_page.dart'
    show ProductIcon;
import '../../../sales/presentation/sale_labels.dart';
import '../../data/purchases_repository_impl.dart';
import '../../domain/purchase.dart';
import '../purchase_actions.dart';

/// Purchase detail (10-Raw-Material-Purchases-Plan §6): purchase no. and
/// payment status → supplier card (Call / WhatsApp, opens the supplier) →
/// items → money summary (subtotal, transport, discount, tax, total, paid,
/// due) → payments. Actions: Edit (app bar), ⋮ → Add payment · Delete;
/// long press a payment → Delete.
class PurchaseDetailPage extends ConsumerStatefulWidget {
  const PurchaseDetailPage({super.key, required this.purchaseId});

  final String purchaseId;

  @override
  ConsumerState<PurchaseDetailPage> createState() => _PurchaseDetailPageState();
}

class _PurchaseDetailPageState extends ConsumerState<PurchaseDetailPage> {
  Purchase? _purchase;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final purchase = await ref
          .read(purchasesRepositoryProvider)
          .get(widget.purchaseId);
      if (mounted) setState(() => _purchase = purchase);
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _addPayment() async {
    setState(() => _busy = true);
    try {
      final updated = await addPurchasePayment(
        context,
        ref,
        _purchase!.summary,
      );
      if (updated != null && mounted) setState(() => _purchase = updated);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deletePayment(PurchasePayment p) async {
    final l = context.l10n;
    Purchase? updated;
    await confirmDelete(
      context,
      title: l.deletePaymentTitle(Fmt.money(p.amount)),
      message: l.deletePaymentMessage,
      delete: () async {
        final (purchase, message) = await ref
            .read(purchasesRepositoryProvider)
            .deletePayment(widget.purchaseId, p.id);
        updated = purchase;
        return message;
      },
    );
    if (updated != null && mounted) setState(() => _purchase = updated);
  }

  Future<void> _edit() async {
    final updated = await context.push<Purchase>(
      '/purchases/${widget.purchaseId}/edit',
    );
    if (updated != null && mounted) setState(() => _purchase = updated);
  }

  Future<void> _delete() async {
    final deleted = await deletePurchase(context, ref, _purchase!.summary);
    if (!deleted || !mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/purchases');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reload in the background when this data changes anywhere.
    ref.onDataChanged({DataTag.purchases}, () => unawaited(_load()));
    final l = context.l10n;
    final purchase = _purchase;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;

    return Scaffold(
      appBar: AppBar(
        title: Text(purchase?.summary.purchaseNo ?? l.purchaseDetails),
        actions: [
          if (purchase != null)
            IconButton(
              tooltip: l.edit,
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (purchase != null)
            ActionMenuButton(
              tooltip: l.moreActions,
              enabled: !_busy,
              groups: [
                [
                  if (purchase.summary.hasDue)
                    ActionMenuItem(
                      icon: Icons.add_card,
                      label: l.addPayment,
                      onSelected: _addPayment,
                    ),
                ],
                [
                  ActionMenuItem(
                    icon: Icons.delete_outline,
                    label: l.deletePurchase,
                    destructive: true,
                    onSelected: _delete,
                  ),
                ],
              ],
            ),
        ],
      ),
      body: purchase == null
          ? (_error != null
                ? ErrorState(
                    message: failureText(context, _error!),
                    onRetry: _load,
                  )
                : const PurchaseDetailSkeleton())
          : AppRefreshIndicator(
              onRefresh: () => QueryCache.fresh(_load),
              child: wide ? _wide(purchase) : _narrow(purchase),
            ),
    );
  }

  /// Phone/tablet: one column.
  Widget _narrow(Purchase p) => PageBody(
    maxWidth: 720,
    children: [
      _Header(purchase: p),
      const SizedBox(height: Space.s3),
      _SupplierCard(purchase: p),
      const SizedBox(height: Space.s3),
      _Items(purchase: p),
      const SizedBox(height: Space.s3),
      _Summary(purchase: p),
      const SizedBox(height: Space.s3),
      _Payments(purchase: p, onDelete: _busy ? null : _deletePayment),
    ],
  );

  /// Desktop: items and payments on the left; supplier and money summary
  /// on the right.
  Widget _wide(Purchase p) => PageBody(
    maxWidth: 1200,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(purchase: p),
                const SizedBox(height: Space.s3),
                _Items(purchase: p),
                const SizedBox(height: Space.s3),
                _Payments(purchase: p, onDelete: _busy ? null : _deletePayment),
              ],
            ),
          ),
          const SizedBox(width: Space.s4),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SupplierCard(purchase: p),
                const SizedBox(height: Space.s3),
                _Summary(purchase: p),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final s = purchase.summary;
    final notes = purchase.notes;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                s.purchaseNo,
                style: AppTypography.h2.copyWith(color: t.textPrimary),
              ),
              StatusPill(
                l.paymentStatusText(s.paymentStatus),
                tone: StatusPill.toneFor(s.paymentStatus),
              ),
            ],
          ),
          const SizedBox(height: Space.s3),
          _Meta(
            icon: Icons.event,
            text: '${l.purchaseDate}: ${Fmt.date(s.purchaseDate)}',
          ),
          if (notes != null && notes.isNotEmpty)
            _Meta(icon: Icons.sticky_note_2_outlined, text: notes),
          if (purchase.createdBy != null)
            _Meta(
              icon: Icons.person_outline,
              text: l.createdBy(purchase.createdBy!),
            ),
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

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.purchase});

  final Purchase purchase;

  Future<void> _contact(
    BuildContext context,
    Future<bool> Function(String) open,
  ) async {
    final ok = await open(purchase.summary.supplierPhone ?? '');
    if (!ok && context.mounted) {
      showMessage(context, context.l10n.couldNotOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final s = purchase.summary;
    final name = s.supplierName ?? '—';
    final phone = s.supplierPhone;
    final address = purchase.supplierAddress;
    return AppCard(
      onTap: s.supplierId == null
          ? null
          : () => context.push('/suppliers/${s.supplierId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(name),
              const SizedBox(width: Space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.supplier,
                      style: AppTypography.caption.copyWith(
                        color: t.textTertiary,
                      ),
                    ),
                    Text(
                      name,
                      style: AppTypography.title.copyWith(color: t.textPrimary),
                    ),
                    if (phone != null && phone.isNotEmpty)
                      Text(
                        phone,
                        style: AppTypography.caption.copyWith(
                          color: t.textSecondary,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    if (address != null && address.isNotEmpty)
                      Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: t.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
              if (s.supplierId != null)
                Icon(Icons.chevron_right, color: t.textTertiary),
            ],
          ),
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: Space.s3),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _contact(context, ContactLauncher.call),
                    icon: const Icon(Icons.call_outlined),
                    label: Text(l.call),
                  ),
                ),
                const SizedBox(width: Space.s3),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _contact(context, ContactLauncher.whatsApp),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(l.whatsApp),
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

class _Items extends StatelessWidget {
  const _Items({required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DetailSection(
      title: l.itemsCount('${purchase.items.length}'),
      children: [
        for (final item in purchase.items)
          DetailRow(
            leading: ProductIcon(seed: item.rawMaterialName, size: 44),
            title: item.rawMaterialName,
            subtitle:
                '${Fmt.count(item.quantity)} × ${Fmt.money(item.unitPrice)}',
            amount: Fmt.money(item.lineTotal),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final p = purchase;
    final s = p.summary;
    String money(String v) => Fmt.money(v);

    return LineItemSummaryCard(
      title: l.amountSummary,
      lines: [
        SummaryLine(l.subtotal, money(p.subtotal)),
        if (!Purchase.isZeroAmount(p.transportCharge))
          SummaryLine(l.transport, '+ ${money(p.transportCharge)}'),
        if (!Purchase.isZeroAmount(p.discount))
          SummaryLine(l.discount, '− ${money(p.discount)}'),
        if (!Purchase.isZeroAmount(p.taxAmount))
          SummaryLine(
            l.taxLine(
              (Decimal.tryParse(p.taxPercent) ?? Decimal.zero).toString(),
            ),
            '+ ${money(p.taxAmount)}',
          ),
        SummaryLine(
          l.total,
          money(s.total),
          emphasis: true,
          dividerBefore: true,
        ),
        SummaryLine(
          l.paid,
          money(s.paidAmount),
          dividerBefore: true,
          color: t.success,
        ),
        SummaryLine(
          l.due,
          money(s.dueAmount),
          emphasis: true,
          color: s.hasDue ? t.error : t.textTertiary,
        ),
      ],
    );
  }
}

class _Payments extends ConsumerWidget {
  const _Payments({required this.purchase, this.onDelete});

  final Purchase purchase;

  /// Long press → Delete on each payment (null while an action runs).
  final ValueChanged<PurchasePayment>? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = context.tokens;
    final payments = [
      for (final p in purchase.payments)
        if (!ref.isRemoved(p.id)) p,
    ];
    return DetailSection(
      title: l.paymentsCount('${payments.length}'),
      empty: l.noPurchasePaymentsYet,
      children: [
        for (final p in payments)
          DetailRow(
            leading: PaymentAvatar(paymentMethodIcon(p.method)),
            title:
                '${Fmt.date(p.paymentDate)} · ${l.paymentMethodText(p.method)}',
            subtitle: [
              if ((p.note ?? '').isNotEmpty) p.note!,
              if (p.createdBy != null) l.byUser(p.createdBy!),
            ].join(' · '),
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
                          onSelected: () => onDelete!(p),
                        ),
                      ],
                    ],
                  ),
          ),
      ],
    );
  }
}

/// Purchase detail while loading; two columns on wide screens like the
/// real page.
class PurchaseDetailSkeleton extends StatelessWidget {
  const PurchaseDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const header = SkeletonHeader(avatar: false);
    const supplier = SkeletonHeader(buttons: 2);
    const items = SkeletonLines(count: 3, title: true);
    const money = SkeletonLines(count: 6, title: true);
    const payments = SkeletonLines(count: 2, title: true);
    const gap = SizedBox(height: Space.s3);
    if (MediaQuery.sizeOf(context).width >= Breakpoints.expanded) {
      return const DetailSkeleton(
        maxWidth: 1200,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(children: [header, gap, items, gap, payments]),
              ),
              SizedBox(width: Space.s5),
              Expanded(
                flex: 2,
                child: Column(children: [supplier, gap, money]),
              ),
            ],
          ),
        ],
      );
    }
    return const DetailSkeleton(
      children: [header, gap, supplier, gap, items, gap, money, gap, payments],
    );
  }
}
