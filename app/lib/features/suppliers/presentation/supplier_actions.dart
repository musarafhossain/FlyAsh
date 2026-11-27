import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/failure.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/optimistic.dart';
import '../../../core/utils/contact_launcher.dart';
import '../../../core/widgets/action_menu.dart';
import '../../../core/widgets/form_submit.dart';
import '../../../core/widgets/state_views.dart';
import '../data/suppliers_repository_impl.dart';
import '../domain/supplier.dart';

/// Long-press menu of a supplier row:
///   View · Edit | Call · WhatsApp | Deactivate / Activate | Delete
Future<void> showSupplierMenu(
  BuildContext row,
  WidgetRef ref,
  Supplier c, {
  required VoidCallback onOpen,
}) {
  final l = row.l10n;
  Future<void> contact(Future<bool> Function(String) open) async {
    final ok = await open(c.phone);
    if (!ok && row.mounted) showMessage(row, l.couldNotOpen);
  }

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
          onSelected: () => row.push('/suppliers/${c.id}/edit'),
        ),
      ],
      [
        if (c.hasPhone) ...[
          ActionMenuItem(
            icon: Icons.call_outlined,
            label: l.call,
            onSelected: () => contact(ContactLauncher.call),
          ),
          ActionMenuItem(
            icon: Icons.chat_outlined,
            label: l.whatsApp,
            onSelected: () => contact(ContactLauncher.whatsApp),
          ),
        ],
      ],
      [
        ActionMenuItem(
          icon: c.isActive ? Icons.block : Icons.check_circle_outline,
          label: c.isActive ? l.deactivate : l.activate,
          onSelected: () => toggleSupplierActive(row, ref, c),
        ),
      ],
      [
        ActionMenuItem(
          icon: Icons.delete_outline,
          label: l.delete,
          destructive: true,
          onSelected: () => deleteSupplier(row, ref, c),
        ),
      ],
    ],
  );
}

/// Asks, then activates / deactivates. Returns the updated supplier, or
/// null when cancelled or refused.
Future<Supplier?> toggleSupplierActive(
  BuildContext context,
  WidgetRef ref,
  Supplier c,
) async {
  final l = context.l10n;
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
  if (!ok || !context.mounted) return null;
  try {
    // Optimistic: the new state shows at once and goes back on failure.
    final (updated, message) = await ref.optimistic(
      c.id,
      c.withActive(!deactivate),
      () => ref.read(suppliersRepositoryProvider).setActive(c.id, !deactivate),
    );
    if (context.mounted) showMessage(context, message);
    return updated;
  } on Failure catch (f) {
    if (context.mounted) showMessage(context, failureText(context, f));
    return null;
  }
}

/// Asks, then deletes. True when deleted. A supplier with purchases is refused
/// (409) and the server's message says to deactivate instead.
Future<bool> deleteSupplier(
  BuildContext context,
  WidgetRef ref,
  Supplier c,
) async {
  final l = context.l10n;
  // The dialog waits for the server; the row goes when it is really gone.
  return confirmDelete(
    context,
    title: l.deleteSupplierTitle(c.name),
    message: l.deleteSupplierMessage,
    delete: () => ref.read(suppliersRepositoryProvider).delete(c.id),
  );
}
