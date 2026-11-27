import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/contact_launcher.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_menu.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/paged_list.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../purchases/domain/purchase.dart';
import '../../../purchases/presentation/widgets/purchase_list_items.dart';
import '../../data/suppliers_repository_impl.dart';
import '../../domain/supplier.dart';
import '../../../purchases/presentation/purchase_actions.dart';
import '../../../../core/network/data_changed.dart';
import '../../../../core/network/optimistic.dart';
import '../../../../core/widgets/skeletons.dart';

enum _MenuAction { toggleActive, delete }

/// Supplier detail (03-AppFlow §6, PRD CUST-5/6/7): contact card with Call
/// and WhatsApp, totals (Purchases · Paid · Due), their purchases (paginated),
/// Edit and ⋮ (Deactivate/Activate · Delete).
class SupplierDetailPage extends ConsumerStatefulWidget {
  const SupplierDetailPage({super.key, required this.supplierId, this.initial});

  final String supplierId;

  /// The record from the list row, shown at once while the latest data
  /// loads (no skeleton; the avatar flies in from the row).
  final Supplier? initial;

  @override
  ConsumerState<SupplierDetailPage> createState() => _SupplierDetailPageState();
}

class _SupplierDetailPageState extends ConsumerState<SupplierDetailPage> {
  final _purchases = PagedListController();
  late Supplier? _supplier = widget.initial;

  /// When [_supplier] was set; optimistic changes made after that are shown on
  /// top of it (see `OptimisticRef.patched`).
  DateTime _loadedAt = DateTime.now();

  void _show(Supplier value) {
    _supplier = value;
    _loadedAt = DateTime.now();
  }

  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _purchases.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final c = await ref
          .read(suppliersRepositoryProvider)
          .get(widget.supplierId);
      if (mounted) setState(() => _show(c));
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _edit() async {
    final updated = await context.push<Supplier>(
      '/suppliers/${widget.supplierId}/edit',
    );
    if (updated != null && mounted) setState(() => _show(updated));
  }

  /// New purchase with this supplier selected → back here with fresh totals.
  Future<void> _newPurchase() async {
    await context.push('/purchases/new?supplier=${widget.supplierId}');
    if (!mounted) return;
    _purchases.refresh();
    unawaited(_load()); // fresh totals
  }

  Future<void> _contact(Future<bool> Function(String) open) async {
    final ok = await open(_supplier!.phone);
    if (!ok && mounted) showMessage(context, context.l10n.couldNotOpen);
  }

  Future<void> _onMenu(_MenuAction action) async {
    final c = _supplier!;
    final l = context.l10n;
    final repo = ref.read(suppliersRepositoryProvider);
    switch (action) {
      case _MenuAction.toggleActive:
        final deactivate = c.isActive;
        final ok = await showConfirmDialog(
          context,
          title: deactivate
              ? l.deactivateSupplierTitle(c.name)
              : l.activateSupplierTitle(c.name),
          message: deactivate
              ? l.deactivateSupplierMessage
              : l.activateSupplierMessage,
          confirmLabel: deactivate ? l.deactivate : l.activate,
          destructive: deactivate,
        );
        if (!ok || !mounted) return;
        try {
          final (updated, message) = await repo.setActive(c.id, !deactivate);
          if (!mounted) return;
          setState(() => _show(updated));
          showMessage(context, message);
        } on Failure catch (f) {
          if (mounted) showMessage(context, failureText(context, f));
        }
      case _MenuAction.delete:
        // 409 (has purchases): the server's message says to deactivate instead;
        // the dialog stays open with it.
        final deleted = await confirmDelete(
          context,
          title: l.deleteSupplierTitle(c.name),
          message: l.deleteSupplierMessage,
          delete: () => repo.delete(c.id),
        );
        if (deleted && mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    ref.onDataChanged({DataTag.suppliers, DataTag.purchases}, () {
      _purchases.revalidate();
      unawaited(_load());
    });
    final c = ref.patched(_supplier, (x) => x.id, _loadedAt);
    final desktop = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;

    return Scaffold(
      appBar: AppBar(
        title: Text(c?.name ?? l.supplierDetails),
        actions: [
          if (c != null) ...[
            IconButton(
              tooltip: l.edit,
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            // The same ⋮ menu as every other detail page.
            ActionMenuButton(
              tooltip: l.moreActions,
              groups: [
                [
                  ActionMenuItem(
                    icon: c.isActive ? Icons.block : Icons.check_circle_outline,
                    label: c.isActive ? l.deactivate : l.activate,
                    onSelected: () => _onMenu(_MenuAction.toggleActive),
                  ),
                ],
                [
                  ActionMenuItem(
                    icon: Icons.delete_outline,
                    label: l.delete,
                    destructive: true,
                    onSelected: () => _onMenu(_MenuAction.delete),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
      body: c == null
          ? (_error != null
                ? ErrorState(
                    message: failureText(context, _error!),
                    onRetry: _load,
                  )
                : const DetailSkeleton(
                    maxWidth: 960,
                    children: [
                      SkeletonHeader(buttons: 2),
                      SizedBox(height: Space.s3),
                      SkeletonKpis(),
                      SkeletonSectionTitle(action: true),
                      SkeletonList(count: 4),
                    ],
                  ))
          : PagedList<PurchaseSummary>(
              skeleton: const SkeletonRows(),
              itemId: (item) => item.id,
              showCount: false,
              onRefresh: _load,
              controller: _purchases,
              maxWidth: 960,
              headerGap: 0, // the divider under "Purchases" is the gap
              fetch: (page) => ref
                  .read(suppliersRepositoryProvider)
                  .purchases(widget.supplierId, page: page),
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ContactCard(
                    supplier: c,
                    onCall: () => _contact(ContactLauncher.call),
                    onWhatsApp: () => _contact(ContactLauncher.whatsApp),
                  ),
                  const SizedBox(height: Space.s3),
                  KpiRow(
                    children: [
                      KpiChip(
                        icon: Icons.shopping_bag_outlined,
                        label: l.purchases,
                        value: Fmt.money(c.totalPurchases),
                      ),
                      KpiChip(
                        icon: Icons.payments_outlined,
                        label: l.paid,
                        value: Fmt.money(c.totalPaid),
                        tint: KpiTint.green,
                      ),
                      KpiChip(
                        icon: Icons.account_balance_wallet_outlined,
                        label: l.totalDue,
                        value: Fmt.money(c.totalDue),
                        tint: c.hasDue ? KpiTint.rose : KpiTint.sky,
                      ),
                      KpiChip(
                        icon: Icons.receipt_long_outlined,
                        label: l.purchasesCountLabel,
                        value: '${c.purchasesCount}',
                        tint: KpiTint.amber,
                      ),
                    ],
                  ),
                  SectionHeader(
                    l.purchases,
                    actionLabel: c.isActive ? l.newPurchase : null,
                    onAction: c.isActive ? _newPurchase : null,
                  ),
                  const Divider(height: 1),
                ],
              ),
              empty: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: l.noPurchasesYet,
                message: l.noPurchasesYetMessage,
              ),
              builder: (context, purchases) => desktop
                  ? PurchasesTable(
                      purchases: purchases,
                      onOpen: (p) => context.push('/purchases/${p.id}'),
                    )
                  : ListGroup(
                      flat: true,
                      children: [
                        for (final p in purchases)
                          PurchaseTile(
                            purchase: p,
                            onTap: () => context.push('/purchases/${p.id}'),
                            onLongPress: (row) => showPurchaseMenu(
                              row,
                              ref,
                              p,
                              onOpen: () => context.push('/purchases/${p.id}'),
                            ),
                          ),
                      ],
                    ),
            ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.supplier,
    required this.onCall,
    required this.onWhatsApp,
  });

  final Supplier supplier;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final c = supplier;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(c.name, size: 56, heroTag: 'supplier-${c.id}'),
              const SizedBox(width: Space.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.name,
                      style: AppTypography.h3.copyWith(color: t.textPrimary),
                    ),
                    if (c.hasPhone)
                      SelectableText(
                        c.phone,
                        style: AppTypography.body.copyWith(
                          color: t.textSecondary,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    if (!c.isActive) ...[
                      const SizedBox(height: Space.s1),
                      StatusPill(l.inactive),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (c.address != null && c.address!.isNotEmpty) ...[
            const SizedBox(height: Space.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.place_outlined, size: 20, color: t.textTertiary),
                const SizedBox(width: Space.s2),
                Expanded(
                  child: Text(
                    c.address!,
                    style: AppTypography.body.copyWith(color: t.textSecondary),
                  ),
                ),
              ],
            ),
          ],
          if (c.hasPhone) ...[
            const SizedBox(height: Space.s4),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onCall,
                    icon: const Icon(Icons.call_outlined),
                    label: Text(l.call),
                  ),
                ),
                const SizedBox(width: Space.s3),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onWhatsApp,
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
