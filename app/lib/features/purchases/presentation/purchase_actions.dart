import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/failure.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/session.dart';
import '../../../core/widgets/action_menu.dart';
import '../../../core/widgets/form_submit.dart';
import '../../sales/presentation/widgets/sale_action_sheets.dart'
    show showPaymentSheet;
import '../data/purchases_repository_impl.dart';
import '../domain/purchase.dart';

/// The long-press menu of a purchase row (purchases list, a supplier's
/// purchases): View · Edit | Add payment | Delete.
/// Lists reload by themselves after a change (`dataChangedProvider`).
Future<void> showPurchaseMenu(
  BuildContext row,
  WidgetRef ref,
  PurchaseSummary p, {
  required VoidCallback onOpen,
}) {
  final l = row.l10n;
  return showActionMenu(
    row,
    groups: [
      [
        ActionMenuItem(
          icon: Icons.visibility_outlined,
          label: l.view,
          onSelected: onOpen,
        ),
        ActionMenuItem(
          icon: Icons.edit_outlined,
          label: l.edit,
          onSelected: () => row.push('/purchases/${p.id}/edit'),
        ),
      ],
      [
        if (p.hasDue)
          ActionMenuItem(
            icon: Icons.add_card,
            label: l.addPayment,
            onSelected: () => addPurchasePayment(row, ref, p),
          ),
      ],
      [
        ActionMenuItem(
          icon: Icons.delete_outline,
          label: l.delete,
          destructive: true,
          onSelected: () => deletePurchase(row, ref, p),
        ),
      ],
    ],
  );
}

/// Asks for a payment against [p]'s due and records it. Returns the updated
/// purchase (null when cancelled or failed).
Future<Purchase?> addPurchasePayment(
  BuildContext context,
  WidgetRef ref,
  PurchaseSummary p,
) async {
  final input = await showPaymentSheet(
    context,
    dueAmount: p.dueAmount,
    minDate: p.purchaseDate,
    today: ref.read(businessDateProvider),
  );
  if (input == null || !context.mounted) return null;
  try {
    final (updated, message) = await ref
        .read(purchasesRepositoryProvider)
        .addPayment(p.id, input);
    if (context.mounted) showMessage(context, message);
    return updated;
  } on Failure catch (f) {
    if (context.mounted) showMessage(context, failureText(context, f));
    return null;
  }
}

/// Confirms and deletes [p]. True when deleted.
Future<bool> deletePurchase(
  BuildContext context,
  WidgetRef ref,
  PurchaseSummary p,
) {
  final l = context.l10n;
  return confirmDelete(
    context,
    title: l.deletePurchaseTitle(p.purchaseNo),
    message: l.deletePurchaseMessage,
    delete: () => ref.read(purchasesRepositoryProvider).delete(p.id),
  );
}
