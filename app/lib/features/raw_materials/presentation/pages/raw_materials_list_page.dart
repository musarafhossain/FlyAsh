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
import '../../../../core/widgets/action_menu.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/data_table_card.dart';
import '../../../../core/widgets/paged_list.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/network/data_changed.dart';
import '../../data/raw_materials_repository_impl.dart';
import '../../domain/raw_material.dart';
import '../raw_material_actions.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/router/section_events.dart';
import '../../../../core/widgets/skeletons.dart';

/// Which raw materials the list shows.
enum RawMaterialFilter { all, active, inactive }

/// RawMaterials (03-AppFlow §6, PRD PROD-1…5): search, All/Active/Inactive,
/// rows on phones and tablets, a table on desktop. Tap a raw material to view it.
class RawMaterialsListPage extends ConsumerStatefulWidget {
  const RawMaterialsListPage({super.key});

  @override
  ConsumerState<RawMaterialsListPage> createState() =>
      _RawMaterialsListPageState();
}

class _RawMaterialsListPageState extends ConsumerState<RawMaterialsListPage> {
  final _list = PagedListController();
  final _search = TextEditingController();
  Timer? _debounce;
  RawMaterialFilter _filter = RawMaterialFilter.all;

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

  void _setFilter(RawMaterialFilter filter) {
    setState(() => _filter = filter);
    _list.refresh();
  }

  /// Opens a page and reloads the list when the user comes back.
  /// [extra]: the row's record, so the detail page shows at once (and the
  /// avatar can fly to it) while it loads the latest data.
  Future<void> _open(String location, {Object? extra}) async {
    await context.push(location, extra: extra);
  }

  /// Long press: View · Edit | Deactivate / Activate | Delete, next to the row.
  /// The row changes at once (optimistic); the list then reloads in the
  /// background (see `dataChangedProvider`).
  Future<void> _actions(BuildContext row, RawMaterial p) {
    final l = context.l10n;
    return showActionMenu(
      row,
      groups: [
        [
          ActionMenuItem(
            icon: Icons.visibility_outlined,
            label: l.view,
            onSelected: () => _open('/raw-materials/${p.id}', extra: p),
          ),
          ActionMenuItem(
            icon: Icons.edit_outlined,
            label: l.edit,
            onSelected: () => _open('/raw-materials/${p.id}/edit'),
          ),
        ],
        [
          ActionMenuItem(
            icon: p.isActive ? Icons.block : Icons.check_circle_outline,
            label: p.isActive ? l.deactivate : l.activate,
            onSelected: () => toggleRawMaterialActive(context, ref, p),
          ),
        ],
        [
          ActionMenuItem(
            icon: Icons.delete_outline,
            label: l.delete,
            destructive: true,
            onSelected: () => deleteRawMaterial(context, ref, p),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Leaving the section clears the search (03-AppFlow §13).
    ref.onSectionLeft('/raw-materials', () {
      if (_search.text.isEmpty) return;
      setState(_search.clear);
      _debounce?.cancel();
      _list.refresh();
    });
    final l = context.l10n;
    ref.onDataChanged({DataTag.rawMaterials}, _list.revalidate);
    final repo = ref.watch(rawMaterialsRepositoryProvider);
    final desktop = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final searching = _search.text.trim().isNotEmpty;
    final filtered = searching || _filter != RawMaterialFilter.all;

    return Scaffold(
      appBar: AppBar(
        leading: ShellMenuButton.maybe(context),
        title: Text(l.navRawMaterials),
        actions: const [AppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Own tag: several sections are alive at once (swipe pager).
        heroTag: 'fab-rawMaterials',
        onPressed: () => _open('/raw-materials/new'),
        icon: const Icon(Icons.add),
        label: Text(l.addRawMaterial),
      ),
      body: PagedList<RawMaterial>(
        skeleton: const SkeletonRows(
          subtitle: false,
          trailing: SkeletonTrailing.amount,
        ),
        itemId: (item) => item.id,
        showCount: false,
        controller: _list,
        fetch: (page) => repo.list(
          page: page,
          search: _search.text,
          active: switch (_filter) {
            RawMaterialFilter.all => null,
            RawMaterialFilter.active => true,
            RawMaterialFilter.inactive => false,
          },
        ),
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchField(
              controller: _search,
              hintText: l.searchRawMaterials,
              onChanged: _onSearch,
            ),
            const SizedBox(height: Space.s3),
            Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final (filter, label) in [
                  (RawMaterialFilter.all, l.filterAll),
                  (RawMaterialFilter.active, l.active),
                  (RawMaterialFilter.inactive, l.inactive),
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
                icon: Icons.inventory_2_outlined,
                title: l.rawMaterialsEmptyTitle,
                message: l.rawMaterialsEmptyMessage,
                actionLabel: l.addRawMaterial,
                onAction: () => _open('/raw-materials/new'),
              ),
        builder: (context, rawMaterials) => desktop
            ? _RawMaterialsTable(
                rawMaterials: rawMaterials,
                onOpen: (p) => _open('/raw-materials/${p.id}', extra: p),
              )
            : ListGroup(
                flat: true,
                children: [
                  for (final p in rawMaterials)
                    RawMaterialTile(
                      rawMaterial: p,
                      onTap: () => _open('/raw-materials/${p.id}', extra: p),
                      onLongPress: (row) => _actions(row, p),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Brick icon in a coloured circle (colour from the name; grey when inactive).
class RawMaterialIcon extends StatelessWidget {
  const RawMaterialIcon({
    super.key,
    this.seed = '',
    this.active = true,
    this.size = 48,
    this.heroTag,
  });

  final String seed;
  final bool active;
  final double size;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) => ColorAvatar(
    seed: seed,
    icon: Icons.view_module_rounded,
    size: size,
    dimmed: !active,
    heroTag: heroTag,
  );
}

/// Phone/tablet row: icon · name | price.
class RawMaterialTile extends StatelessWidget {
  const RawMaterialTile({
    super.key,
    required this.rawMaterial,
    this.onTap,
    this.onLongPress,
  });

  final RawMaterial rawMaterial;
  final VoidCallback? onTap;

  /// Opens the action menu next to this row (gets the row's context).
  final ValueChanged<BuildContext>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final p = rawMaterial;

    return Opacity(
      opacity: p.isActive ? 1 : 0.6,
      child: ListRowSurface(
        onTap: onTap,
        onLongPress: onLongPress == null ? null : () => onLongPress!(context),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s4,
          vertical: Space.s3,
        ),
        child: Row(
          children: [
            RawMaterialIcon(
              seed: p.name,
              active: p.isActive,
              heroTag: 'rawMaterial-${p.id}',
            ),
            const SizedBox(width: Space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(color: t.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s2),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!p.isActive) ...[
                  StatusPill(l.inactive),
                  const SizedBox(height: Space.s1),
                ],
                Text(
                  Fmt.money(p.defaultPrice),
                  style: AppTypography.bodyStrong.copyWith(
                    color: t.textPrimary,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RawMaterialsTable extends StatelessWidget {
  const _RawMaterialsTable({required this.rawMaterials, required this.onOpen});

  final List<RawMaterial> rawMaterials;
  final ValueChanged<RawMaterial> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String money(String v) => Fmt.money(v);
    return DataTableCard(
      columns: [
        TableColumnDef(l.rawMaterialName, flex: 4),
        TableColumnDef(l.defaultPrice, flex: 2, alignEnd: true),
        TableColumnDef(l.status, flex: 2, alignEnd: true),
      ],
      rows: [
        for (final p in rawMaterials)
          [
            Row(
              children: [
                RawMaterialIcon(
                  seed: p.name,
                  active: p.isActive,
                  size: 32,
                  heroTag: 'rawMaterial-${p.id}',
                ),
                const SizedBox(width: Space.s3),
                Expanded(child: CellText(p.name, strong: true)),
              ],
            ),
            CellText(money(p.defaultPrice)),
            StatusPill(
              p.isActive ? l.active : l.inactive,
              tone: p.isActive ? StatusTone.success : StatusTone.neutral,
            ),
          ],
      ],
      onTapRow: (i) => onOpen(rawMaterials[i]),
    );
  }
}
