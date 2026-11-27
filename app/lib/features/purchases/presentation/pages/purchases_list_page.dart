import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/data_changed.dart';
import '../../../../core/network/session.dart';
import '../../../../core/router/app_bar_actions.dart';
import '../../../../core/router/app_shell.dart';
import '../../../../core/router/section_app_bar.dart';
import '../../../../core/router/section_events.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/paged_list.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../sales/presentation/sale_labels.dart';
import '../../data/purchases_repository_impl.dart';
import '../../domain/purchase.dart';
import '../purchase_actions.dart';
import '../widgets/purchase_filter_sheet.dart';
import '../widgets/purchase_list_items.dart';

/// Purchases list (03-AppFlow §5.x, 10-Purchases-Plan §7): totals of every
/// matching purchase (total / paid / due), search by purchase no., supplier
/// or phone (400 ms debounce), filter sheet (date + payment status),
/// infinite scroll. Cards on phones and tablets, a table on desktop.
class PurchasesListPage extends ConsumerStatefulWidget {
  const PurchasesListPage({super.key, this.initialStatus});

  /// From `?status=unpaid` (Home → Supplier due), or paid / partial / due.
  final String? initialStatus;

  @override
  ConsumerState<PurchasesListPage> createState() => _PurchasesListPageState();
}

const _statuses = {'paid', 'partial', 'due', 'unpaid'};

class _PurchasesListPageState extends ConsumerState<PurchasesListPage> {
  final _list = PagedListController();
  final _search = TextEditingController();
  Timer? _debounce;
  late PurchaseFilter _filter = _filterFor(widget.initialStatus);
  PurchaseTotals? _totals;

  /// True while page 1 (which carries the totals) is loading.
  bool _totalsLoading = true;

  PurchaseFilter _filterFor(String? status) =>
      PurchaseFilter(paymentStatus: _statuses.contains(status) ? status : null);

  @override
  void didUpdateWidget(PurchasesListPage old) {
    super.didUpdateWidget(old);
    // The page stays alive in the shell; a new ?status= applies anew.
    if (widget.initialStatus != old.initialStatus &&
        widget.initialStatus != null) {
      _apply(_filterFor(widget.initialStatus));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _list.dispose();
    _search.dispose();
    super.dispose();
  }

  void _apply(PurchaseFilter filter) {
    setState(() {
      _filter = filter;
      _totals = null;
      _totalsLoading = true;
    });
    _list.refresh();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _apply(_filter.copyWith(search: text)),
    );
    setState(() {});
  }

  Future<void> _openFilters() async {
    final next = await showPurchaseFilterSheet(
      context,
      filter: _filter,
      today: ref.read(businessDateProvider),
    );
    if (next != null) _apply(next);
  }

  Future<void> _open(String location) async {
    await context.push(location);
  }

  Future<void> _newPurchase() => _open('/purchases/new');

  Future<Paginated<PurchaseSummary>> _fetch(int page) async {
    final filter = _filter;
    try {
      final result = await ref
          .read(purchasesRepositoryProvider)
          .list(page: page, filter: filter);
      if (page == 1 && mounted && filter == _filter) {
        setState(() => _totals = result.totals);
      }
      return result.page;
    } finally {
      // Loaded or failed: stop the placeholder (a failure shows "—").
      if (page == 1 && mounted && filter == _filter) {
        setState(() => _totalsLoading = false);
      }
    }
  }

  String _statusText(String status) {
    final l = context.l10n;
    return status == 'unpaid' ? l.paymentUnpaid : l.paymentStatusText(status);
  }

  @override
  Widget build(BuildContext context) {
    // Leaving the section clears the search (03-AppFlow §13).
    ref.onSectionLeft('/purchases', () {
      if (_search.text.isEmpty) return;
      setState(_search.clear);
      _debounce?.cancel();
      _apply(_filter.copyWith(search: ''));
    });
    final l = context.l10n;
    ref.onDataChanged({DataTag.purchases}, _list.revalidate);
    final desktop = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final searching = _search.text.trim().isNotEmpty;
    final filtered = searching || _filter.activeCount > 0;
    final totals = _totals;
    final kpiLoading = totals == null && _totalsLoading;
    String money(String? v) => totals == null ? '—' : Fmt.money(v);

    return Scaffold(
      backgroundColor: sectionBackground(context),
      appBar: SectionAppBar(
        leading: ShellMenuButton.maybe(context),
        title: Text(l.navPurchases),
        actions: const [AppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Own tag: several sections are alive at once (swipe pager).
        heroTag: 'fab-purchases',
        onPressed: _newPurchase,
        icon: const Icon(Icons.add),
        label: Text(l.newPurchase),
      ),
      body: PagedList<PurchaseSummary>(
        skeleton: const SkeletonRows(),
        itemId: (item) => item.id,
        showCount: false,
        controller: _list,
        fetch: _fetch,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KpiRow(
              children: [
                KpiChip(
                  icon: Icons.shopping_cart_outlined,
                  label: l.total,
                  value: money(totals?.total),
                  loading: kpiLoading,
                ),
                KpiChip(
                  icon: Icons.check_circle_outline,
                  label: l.paid,
                  value: money(totals?.paid),
                  tint: KpiTint.green,
                  loading: kpiLoading,
                ),
                KpiChip(
                  icon: Icons.schedule,
                  label: l.due,
                  value: money(totals?.due),
                  tint: KpiTint.rose,
                  loading: kpiLoading,
                ),
              ],
            ),
            const SizedBox(height: Space.s3),
            Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _search,
                    hintText: l.searchPurchases,
                    onChanged: _onSearch,
                  ),
                ),
                const SizedBox(width: Space.s2),
                Badge.count(
                  count: _filter.activeCount,
                  isLabelVisible: _filter.activeCount > 0,
                  child: IconButton.outlined(
                    tooltip: l.filterPurchases,
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune),
                  ),
                ),
              ],
            ),
            if (_filter.activeCount > 0) ...[
              const SizedBox(height: Space.s2),
              Wrap(
                spacing: Space.s2,
                runSpacing: Space.s2,
                children: [
                  if (!_filter.range.isEmpty)
                    InputChip(
                      avatar: const Icon(Icons.event, size: 18),
                      label: Text(purchaseRangeText(l, _filter)),
                      onPressed: _openFilters,
                      onDeleted: () => _apply(
                        _filter.copyWith(
                          range: const DateRange(),
                          preset: () => null,
                        ),
                      ),
                    ),
                  if (_filter.paymentStatus != null)
                    InputChip(
                      label: Text(_statusText(_filter.paymentStatus!)),
                      onPressed: _openFilters,
                      onDeleted: () =>
                          _apply(_filter.copyWith(paymentStatus: () => null)),
                    ),
                ],
              ),
            ],
          ],
        ),
        empty: filtered
            ? EmptyState(icon: Icons.search_off, title: l.noResults)
            : EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: l.noPurchasesYet,
                message: l.noPurchasesYetMessage,
                actionLabel: l.newPurchase,
                onAction: _newPurchase,
              ),
        builder: (context, purchases) => desktop
            ? PurchasesTable(
                purchases: purchases,
                showSupplier: true,
                onOpen: (p) => _open('/purchases/${p.id}'),
              )
            : ListGroup(
                flat: true,
                children: [
                  for (final p in purchases)
                    PurchaseTile(
                      purchase: p,
                      showSupplier: true,
                      onTap: () => _open('/purchases/${p.id}'),
                      onLongPress: (row) => showPurchaseMenu(
                        row,
                        ref,
                        p,
                        onOpen: () => _open('/purchases/${p.id}'),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
