import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/data_table_card.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../sales/presentation/sale_labels.dart';
import '../../domain/purchase.dart';

/// The payment status pill of a purchase (paid / partial / due).
class PurchaseStatusPill extends StatelessWidget {
  const PurchaseStatusPill(this.purchase, {super.key});

  final PurchaseSummary purchase;

  @override
  Widget build(BuildContext context) => StatusPill(
    context.l10n.paymentStatusText(purchase.paymentStatus),
    tone: StatusPill.toneFor(purchase.paymentStatus),
  );
}

/// One purchase in a list:
///   [avatar] Supplier name                ₹ total
///            PUR-000104 · 08 Nov 2026     (pill)
/// Without [showSupplier] (supplier page) the purchase no. is the title.
class PurchaseTile extends StatelessWidget {
  const PurchaseTile({
    super.key,
    required this.purchase,
    this.onTap,
    this.onLongPress,
    this.showSupplier = false,
  });

  final PurchaseSummary purchase;
  final VoidCallback? onTap;

  /// Opens the action menu next to this row (gets the row's context).
  final ValueChanged<BuildContext>? onLongPress;
  final bool showSupplier;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final p = purchase;
    final date = Fmt.date(p.purchaseDate);
    final title = showSupplier
        ? (p.supplierName ?? p.purchaseNo)
        : p.purchaseNo;
    final subtitle = showSupplier ? '${p.purchaseNo} · $date' : date;

    return ListRowSurface(
      onTap: onTap,
      onLongPress: onLongPress == null ? null : () => onLongPress!(context),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s4,
        vertical: Space.s3,
      ),
      child: Row(
        children: [
          if (showSupplier) ...[
            InitialsAvatar(p.supplierName ?? '?'),
            const SizedBox(width: Space.s3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(color: t.textPrimary),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(color: t.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.s2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.money(p.total),
                style: AppTypography.bodyStrong.copyWith(
                  color: t.textPrimary,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              const SizedBox(height: Space.s1),
              PurchaseStatusPill(p),
            ],
          ),
        ],
      ),
    );
  }
}

/// Desktop table of purchases. [showSupplier] adds the supplier column.
class PurchasesTable extends StatelessWidget {
  const PurchasesTable({
    super.key,
    required this.purchases,
    this.onOpen,
    this.showSupplier = false,
  });

  final List<PurchaseSummary> purchases;
  final ValueChanged<PurchaseSummary>? onOpen;
  final bool showSupplier;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    return DataTableCard(
      columns: [
        TableColumnDef(l.purchaseNo, flex: 2),
        if (showSupplier) TableColumnDef(l.supplier, flex: 3),
        TableColumnDef(l.date, flex: 2),
        TableColumnDef(l.total, flex: 2, alignEnd: true),
        TableColumnDef(l.due, flex: 2, alignEnd: true),
        TableColumnDef(l.status, flex: 2, alignEnd: true),
      ],
      rows: [
        for (final p in purchases)
          [
            CellText(p.purchaseNo, strong: true),
            if (showSupplier)
              Row(
                children: [
                  InitialsAvatar(p.supplierName ?? '?', size: 32),
                  const SizedBox(width: Space.s3),
                  Expanded(child: CellText(p.supplierName ?? '—')),
                ],
              ),
            Text(
              Fmt.date(p.purchaseDate),
              maxLines: 1,
              style: AppTypography.body.copyWith(color: t.textSecondary),
            ),
            CellText(Fmt.money(p.total)),
            _DueCell(purchase: p),
            PurchaseStatusPill(p),
          ],
      ],
      onTapRow: onOpen == null ? null : (i) => onOpen!(purchases[i]),
    );
  }
}

class _DueCell extends StatelessWidget {
  const _DueCell({required this.purchase});

  final PurchaseSummary purchase;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final none = !purchase.hasDue;
    return Text(
      none ? '—' : Fmt.money(purchase.dueAmount),
      style: AppTypography.body.copyWith(
        color: none ? t.textTertiary : t.error,
        fontFeatures: AppTypography.tabular,
      ),
    );
  }
}
