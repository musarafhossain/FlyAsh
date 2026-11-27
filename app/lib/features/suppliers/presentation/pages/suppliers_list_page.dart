import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_bar_actions.dart';
import '../../../../core/router/app_shell.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/data_table_card.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/paged_list.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/network/data_changed.dart';
import '../../data/suppliers_repository_impl.dart';
import '../../domain/supplier.dart';
import '../supplier_actions.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/router/section_events.dart';
import '../../../../core/widgets/skeletons.dart';

/// Which suppliers the list shows.
enum SupplierFilter { all, hasDue, inactive }

/// Suppliers (03-AppFlow §6, PRD CUST-2): search by name or phone, filters
/// All / Has due / Inactive, the due on every row. Cards on phones and
/// tablets, a table on desktop. Tap → supplier detail.
class SuppliersListPage extends ConsumerStatefulWidget {
  const SuppliersListPage({super.key, this.initialFilter});

  /// From `?filter=due` (Home → Total due).
  final String? initialFilter;

  @override
  ConsumerState<SuppliersListPage> createState() => _SuppliersListPageState();
}

class _SuppliersListPageState extends ConsumerState<SuppliersListPage> {
  final _list = PagedListController();
  final _search = TextEditingController();
  Timer? _debounce;
  late SupplierFilter _filter = widget.initialFilter == 'due'
      ? SupplierFilter.hasDue
      : SupplierFilter.all;

  @override
  void didUpdateWidget(SuppliersListPage old) {
    super.didUpdateWidget(old);
    // The page stays alive in the shell; a new ?filter= applies anew.
    if (widget.initialFilter != old.initialFilter &&
        widget.initialFilter == 'due') {
      _setFilter(SupplierFilter.hasDue);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _list.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _list.refresh);
    setState(() {});
  }

  void _setFilter(SupplierFilter filter) {
    setState(() => _filter = filter);
    _list.refresh();
  }

  /// [extra]: the row's record, so the detail page shows at once (and the
  /// avatar can fly to it) while it loads the latest data.
  Future<void> _open(String location, {Object? extra}) async {
    await context.push(location, extra: extra);
  }

  /// Add form → (saved) → back here; the list reloads with the new one.
  Future<void> _add() => _open('/suppliers/new');

  @override
  Widget build(BuildContext context) {
    // Leaving the section clears the search (03-AppFlow §13).
    ref.onSectionLeft('/suppliers', () {
      if (_search.text.isEmpty) return;
      setState(_search.clear);
      _debounce?.cancel();
      _list.refresh();
    });
    final l = context.l10n;
    ref.onDataChanged({DataTag.suppliers}, _list.revalidate);
    final repo = ref.watch(suppliersRepositoryProvider);
    final desktop = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final searching = _search.text.trim().isNotEmpty;
    final filtered = searching || _filter != SupplierFilter.all;

    return Scaffold(
      appBar: AppBar(
        leading: ShellMenuButton.maybe(context),
        title: Text(l.navSuppliers),
        actions: const [AppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Own tag: several sections are alive at once (swipe pager).
        heroTag: 'fab-suppliers',
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l.addSupplier),
      ),
      body: PagedList<Supplier>(
        skeleton: const SkeletonRows(trailing: SkeletonTrailing.amount),
        itemId: (item) => item.id,
        showCount: false,
        controller: _list,
        fetch: (page) => repo.list(
          page: page,
          search: _search.text,
          hasDue: _filter == SupplierFilter.hasDue ? true : null,
          active: _filter == SupplierFilter.inactive ? false : null,
        ),
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchField(
              controller: _search,
              hintText: l.searchNamePhone,
              onChanged: _onSearch,
            ),
            const SizedBox(height: Space.s3),
            Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final (filter, label) in [
                  (SupplierFilter.all, l.filterAll),
                  (SupplierFilter.hasDue, l.filterHasDue),
                  (SupplierFilter.inactive, l.inactive),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _filter == filter,
                    onSelected: (_) => _setFilter(filter),
                  ),
              ],
            ),
          ],
        ),
        empty: filtered
            ? EmptyState(icon: Icons.search_off, title: l.noResults)
            : EmptyState(
                icon: Icons.people_outline,
                title: l.suppliersEmptyTitle,
                message: l.suppliersEmptyMessage,
                actionLabel: l.addSupplier,
                onAction: _add,
              ),
        builder: (context, suppliers) => desktop
            ? _SuppliersTable(
                suppliers: suppliers,
                onOpen: (c) => _open('/suppliers/${c.id}', extra: c),
              )
            : ListGroup(
                flat: true,
                children: [
                  for (final c in suppliers)
                    SupplierTile(
                      supplier: c,
                      onTap: () => _open('/suppliers/${c.id}', extra: c),
                      onLongPress: (row) => showSupplierMenu(
                        row,
                        ref,
                        c,
                        onOpen: () => _open('/suppliers/${c.id}', extra: c),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// "₹33,098 due" in red, or "No due" in grey.
class DueText extends StatelessWidget {
  const DueText({super.key, required this.supplier, this.compact = false});

  final Supplier supplier;

  /// Only the amount (tables).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l = context.l10n;
    if (!supplier.hasDue) {
      return Text(
        compact ? '—' : l.noDue,
        style: AppTypography.caption.copyWith(color: t.textTertiary),
      );
    }
    return Text(
      Fmt.money(supplier.totalDue),
      style: AppTypography.bodyStrong.copyWith(
        color: t.error,
        fontFeatures: AppTypography.tabular,
      ),
    );
  }
}

/// Phone/tablet row: initials · name · phone (or "-") | due.
class SupplierTile extends StatelessWidget {
  const SupplierTile({
    super.key,
    required this.supplier,
    this.onTap,
    this.onLongPress,
  });

  final Supplier supplier;
  final VoidCallback? onTap;

  /// Opens the action menu next to this row (gets the row's context).
  final ValueChanged<BuildContext>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final c = supplier;
    return Opacity(
      opacity: c.isActive ? 1 : 0.6,
      child: ListRowSurface(
        onTap: onTap,
        onLongPress: onLongPress == null ? null : () => onLongPress!(context),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s4,
          vertical: Space.s3,
        ),
        child: Row(
          children: [
            InitialsAvatar(c.name, heroTag: 'supplier-${c.id}'),
            const SizedBox(width: Space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(color: t.textPrimary),
                  ),
                  // No address in the list; "-" when there is no phone.
                  Text(
                    c.hasPhone ? c.phone : '-',
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s2),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!c.isActive) ...[
                  StatusPill(l.inactive),
                  const SizedBox(height: Space.s1),
                ],
                DueText(supplier: c),
                if (c.hasDue)
                  Text(
                    l.due,
                    style: AppTypography.micro.copyWith(color: t.textTertiary),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuppliersTable extends StatelessWidget {
  const _SuppliersTable({required this.suppliers, required this.onOpen});

  final List<Supplier> suppliers;
  final ValueChanged<Supplier> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DataTableCard(
      columns: [
        TableColumnDef(l.nameField, flex: 4),
        TableColumnDef(l.phoneField, flex: 2),
        TableColumnDef(l.addressField, flex: 3),
        TableColumnDef(l.purchases, flex: 2, alignEnd: true),
        TableColumnDef(l.paid, flex: 2, alignEnd: true),
        TableColumnDef(l.due, flex: 2, alignEnd: true),
      ],
      rows: [
        for (final c in suppliers)
          [
            Row(
              children: [
                InitialsAvatar(c.name, size: 32, heroTag: 'supplier-${c.id}'),
                const SizedBox(width: Space.s3),
                Expanded(child: CellText(c.name, strong: true)),
                if (!c.isActive) ...[
                  const SizedBox(width: Space.s2),
                  StatusPill(l.inactive),
                ],
              ],
            ),
            CellText(c.hasPhone ? c.phone : '—'),
            CellText(c.address ?? '—'),
            CellText(Fmt.money(c.totalPurchases)),
            CellText(Fmt.money(c.totalPaid)),
            DueText(supplier: c, compact: true),
          ],
      ],
      onTapRow: (i) => onOpen(suppliers[i]),
    );
  }
}
