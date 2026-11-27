import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/optimistic.dart';
import '../../../core/widgets/form_submit.dart';
import '../../../core/widgets/state_views.dart';
import '../data/raw_materials_repository_impl.dart';
import '../domain/raw_material.dart';

/// RawMaterial actions shared by the list (long press) and the edit page.
/// Each asks first, shows the server's message, and returns the result.

/// Activate / deactivate. Returns the updated raw material, or null when the
/// user cancelled or it failed.
Future<RawMaterial?> toggleRawMaterialActive(
  BuildContext context,
  WidgetRef ref,
  RawMaterial p, {
  ValueChanged<bool>? onBusy,
}) async {
  final l = context.l10n;
  final deactivate = p.isActive;
  final ok = await showConfirmDialog(
    context,
    title: deactivate
        ? l.deactivateRawMaterialTitle(p.name)
        : l.activateRawMaterialTitle(p.name),
    message: deactivate
        ? l.deactivateRawMaterialMessage
        : l.activateRawMaterialMessage,
    confirmLabel: deactivate ? l.deactivate : l.activate,
    destructive: deactivate,
  );
  if (!ok || !context.mounted) return null;
  onBusy?.call(true);
  try {
    // Optimistic: the new state shows at once and goes back on failure.
    final (updated, message) = await ref.optimistic(
      p.id,
      p.withActive(!deactivate),
      () =>
          ref.read(rawMaterialsRepositoryProvider).setActive(p.id, !deactivate),
    );
    if (context.mounted) showMessage(context, message);
    return updated;
  } on Failure catch (f) {
    if (context.mounted) showMessage(context, failureText(context, f));
    return null;
  } finally {
    onBusy?.call(false);
  }
}

/// Delete. Returns true when deleted. A raw material used in purchases is refused
/// (409) and the server's message says to deactivate it instead.
Future<bool> deleteRawMaterial(
  BuildContext context,
  WidgetRef ref,
  RawMaterial p, {
  ValueChanged<bool>? onBusy,
}) async {
  final l = context.l10n;
  // The dialog waits for the server; the row goes when it is really gone.
  return confirmDelete(
    context,
    title: l.deleteRawMaterialTitle(p.name),
    message: l.deleteRawMaterialMessage,
    delete: () => ref.read(rawMaterialsRepositoryProvider).delete(p.id),
  );
}
