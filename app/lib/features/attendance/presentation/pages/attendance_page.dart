import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/data_changed.dart';
import '../../../../core/network/query_cache.dart';
import '../../../../core/network/session.dart';
import '../../../../core/router/app_bar_actions.dart';
import '../../../../core/router/app_shell.dart';
import '../../../../core/router/section_app_bar.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/attendance_repository_impl.dart';
import '../../domain/attendance.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/router/section_events.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';

/// Attendance for a day: ‹ date › (no future), search, and one row per
/// labour with a switch. Turning a switch on marks the labour present (a row
/// is saved); turning it off marks them absent (the row is removed). Each
/// switch saves at once, so there is no Save button.
class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key, this.initialDate});

  /// From `?date=YYYY-MM-DD`; default today.
  final String? initialDate;

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  late String _date = _validDate(widget.initialDate);

  /// Page 1 of the day (null while loading); the rows shown are [_entries].
  AttendanceDay? _day;

  /// Every page loaded so far (20 labours a page, by name).
  final List<AttendanceEntry> _entries = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loadingMore = false;

  /// The day's counts (every labour, not only the loaded pages).
  int _presentCount = 0;
  int _employed = 0;

  final _scroll = ScrollController();
  Timer? _searchDebounce;

  /// Ignores answers to an older request (date or search changed).
  int _request = 0;
  Object? _error;
  final _search = TextEditingController();

  /// Labour id → present, as shown (changes before the server answers).
  final Map<String, bool> _present = {};

  /// Labours whose switch is being saved.
  final Set<String> _saving = {};

  /// Saves in flight. A save also marks labours as changed (balances), and
  /// that echo must not reload the day: the switches already show it.
  int _ownSaves = 0;

  String get _today => ref.read(businessDateProvider);

  String _validDate(String? ymd) {
    final today = ref.read(businessDateProvider);
    final ok = ymd != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(ymd);
    return ok && ymd.compareTo(today) <= 0 ? ymd : today;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Near the end of the list: the next 20.
  void _onScroll() {
    if (_scroll.position.extentAfter < 400) unawaited(_loadMore());
  }

  /// A short first page on a tall screen: keep loading until it scrolls.
  void _fillScreen() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients && _scroll.position.extentAfter < 400) {
      unawaited(_loadMore());
    }
  });

  /// Search on the server, a moment after typing stops.
  void _searchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(_load(keep: true));
    });
  }

  /// Page 1 for the date and search. [keep]: the rows stay on screen
  /// until the answer comes (a new search), instead of the skeleton.
  Future<void> _load({bool keep = false}) async {
    final request = ++_request;
    final date = _date;
    setState(() {
      if (!keep) _day = null;
      _error = null;
      _loadingMore = false;
    });
    try {
      final day = await ref
          .read(attendanceRepositoryProvider)
          .day(date, search: _search.text.trim());
      if (!mounted || request != _request) return;
      setState(() {
        _day = day;
        _entries
          ..clear()
          ..addAll(day.entries);
        _page = day.page;
        _hasMore = day.hasMore;
        _presentCount = day.present;
        _employed = day.employed;
        _present
          ..clear()
          ..addAll({for (final e in day.entries) e.labourId: e.present});
        _saving.clear();
      });
      _fillScreen();
    } on Failure catch (e) {
      if (mounted && request == _request) setState(() => _error = e);
    }
  }

  /// The next page, added under the rows already shown.
  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore || _day == null) return;
    final request = _request;
    setState(() => _loadingMore = true);
    try {
      final next = await ref
          .read(attendanceRepositoryProvider)
          .day(_date, page: _page + 1, search: _search.text.trim());
      if (!mounted || request != _request) return;
      setState(() {
        final known = {for (final e in _entries) e.labourId};
        for (final e in next.entries) {
          if (!known.add(e.labourId)) continue;
          _entries.add(e);
          _present.putIfAbsent(e.labourId, () => e.present);
        }
        _page = next.page;
        _hasMore = next.hasMore;
        // Counts from the server, unless a switch is still being saved.
        if (_saving.isEmpty) {
          _presentCount = next.present;
          _employed = next.employed;
        }
      });
      _fillScreen();
    } on Failure catch (f) {
      if (mounted) showMessage(context, failureText(context, f));
    } finally {
      if (mounted && request == _request) {
        setState(() => _loadingMore = false);
      }
    }
  }

  /// Shows the new value at once, saves it, and puts it back on failure.
  Future<void> _toggle(AttendanceEntry e, bool present) async {
    final date = _date;
    final id = e.labourId;
    unawaited(HapticFeedback.selectionClick()); // a small tick with the switch
    setState(() {
      _present[id] = present;
      _saving.add(id);
      _presentCount += present ? 1 : -1;
    });
    _ownSaves++;
    try {
      final saved = await ref.read(attendanceRepositoryProvider).save(date, {
        id: present,
      });
      if (!mounted || date != _date) return;
      // Saved rows replace the shown ones; counts come from the server
      // once nothing else is being saved.
      setState(() {
        for (final s in saved.entries) {
          final i = _entries.indexWhere((x) => x.labourId == s.labourId);
          if (i >= 0) _entries[i] = s;
        }
        if (_saving.length == 1) {
          _presentCount = saved.present;
          _employed = saved.employed;
        }
      });
    } on Failure catch (f) {
      if (!mounted || date != _date) return;
      setState(() {
        _present[id] = !present;
        _presentCount += present ? -1 : 1;
      });
      showMessage(context, failureText(context, f));
    } finally {
      _ownSaves--;
      if (mounted && date == _date) setState(() => _saving.remove(id));
    }
  }

  void _goTo(String date) {
    if (date == _date || date.compareTo(_today) > 0) return;
    _date = date;
    unawaited(_load());
  }

  Future<void> _pickDate() async {
    final today = Ymd.parse(_today);
    final current = Ymd.parse(_date);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null) {
      _goTo(Ymd.format(DateTime.utc(picked.year, picked.month, picked.day)));
    }
  }

  String _dateLabel(AppLocalizations l) {
    final date = Fmt.date(_date);
    if (_date == _today) return l.todayWithDate(date);
    if (_date == Ymd.addDays(_today, -1)) return l.yesterdayWithDate(date);
    return date;
  }

  @override
  Widget build(BuildContext context) {
    // Leaving the section clears the search and goes back to today, so
    // Attendance always opens on today (03-AppFlow §7, §13).
    ref.onSectionLeft('/attendance', () {
      final searched = _search.text.isNotEmpty;
      if (searched) setState(_search.clear);
      if (_date != _today) {
        _goTo(_today);
      } else if (searched) {
        unawaited(_load(keep: true));
      }
    });
    // A labour added or deactivated elsewhere shows here, keeping the rows
    // on screen meanwhile. Own switches are already on screen, so their
    // saves (which also touch labours) do not reload the day.
    ref.onDataChanged({DataTag.labours}, () {
      if (_ownSaves == 0) unawaited(_load(keep: true));
    });
    final l = context.l10n;
    final gutter = Breakpoints.gutter(MediaQuery.sizeOf(context).width);

    return Scaffold(
      // In the swipe pager the bar stays put; only its contents change.
      backgroundColor: sectionBackground(context),
      appBar: SectionAppBar(
        leading: ShellMenuButton.maybe(context),
        title: Text(l.navAttendance),
        actions: const [AppBarActions()],
      ),
      body: AppRefreshIndicator(
        // Keep the rows on screen while refreshing (no skeleton flash).
        onRefresh: () => QueryCache.fresh(() => _load(keep: true)),
        child: ListView(
          controller: _scroll,
          // Pull works even when the rows do not fill the screen.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(vertical: gutter),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: gutter),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DateBar(
                            label: _dateLabel(l),
                            onPrevious: () => _goTo(Ymd.addDays(_date, -1)),
                            onNext: _date.compareTo(_today) < 0
                                ? () => _goTo(Ymd.addDays(_date, 1))
                                : null,
                            onPick: _pickDate,
                          ),
                          const SizedBox(height: Space.s3),
                          const Divider(height: 1),
                          const SizedBox(height: Space.s3),
                          SearchField(
                            controller: _search,
                            hintText: l.searchLabour,
                            onChanged: _searchChanged,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.s2),
                    ..._content(context, gutter),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, double gutter) {
    final l = context.l10n;
    final day = _day;
    final pad = EdgeInsets.symmetric(horizontal: gutter);
    if (_error != null) {
      return [
        Padding(
          padding: pad,
          child: ErrorState(
            message: failureText(context, _error!),
            onRetry: _load,
          ),
        ),
      ];
    }
    if (day == null) {
      // The count line keeps its words; only the numbers and rows wait.
      return [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, Space.s2, gutter, Space.s2),
          child: SkeletonText(
            l.attendanceCount('', ''),
            style: AppTypography.caption.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: pad,
          child: const SkeletonRows(
            avatar: false,
            trailing: SkeletonTrailing.toggle,
            padding: EdgeInsets.symmetric(vertical: Space.s2),
          ),
        ),
      ];
    }
    if (_employed == 0) {
      return [
        Padding(
          padding: pad,
          child: EmptyState(
            icon: Icons.how_to_reg_outlined,
            title: l.noLaboursOnDate,
            message: l.noLaboursOnDateMessage,
            actionLabel: l.addLabour,
            onAction: () async {
              await context.push('/labours/new');
              if (mounted) await _load();
            },
          ),
        ),
      ];
    }

    final present = _presentCount;
    final shown = _entries;

    return [
      Padding(
        padding: EdgeInsets.fromLTRB(gutter, Space.s2, gutter, Space.s2),
        child: Text(
          l.attendanceCount('$present', '${_employed - present}'),
          style: AppTypography.caption.copyWith(
            color: context.tokens.textSecondary,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ),
      if (shown.isEmpty)
        Padding(
          padding: pad,
          child: EmptyState(icon: Icons.search_off, title: l.noResults),
        ),
      for (final e in shown) ...[
        _AttendanceRow(
          entry: e,
          present: _present[e.labourId] ?? false,
          saving: _saving.contains(e.labourId),
          gutter: gutter,
          onChanged: (v) => _toggle(e, v),
        ),
        const Divider(height: 1),
      ],
      // While the next page loads (scrolling near the end starts it).
      if (_loadingMore)
        const Padding(
          key: Key('attendanceMore'),
          padding: EdgeInsets.all(Space.s4),
          child: Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      const SizedBox(height: Space.s6),
    ];
  }
}

/// ‹  [ Select date · Today, 11 Nov 2026  📅 ]  ›
class _DateBar extends StatelessWidget {
  const _DateBar({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    return Row(
      children: [
        IconButton(
          tooltip: l.previous,
          onPressed: onPrevious,
          color: t.primary,
          icon: const Icon(Icons.chevron_left, size: 32),
        ),
        Expanded(
          child: InkWell(
            onTap: onPick,
            borderRadius: Radii.smAll,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: l.selectDate,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyStrong.copyWith(
                  color: t.textPrimary,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l.next,
          onPressed: onNext,
          color: t.primary,
          icon: const Icon(Icons.chevron_right, size: 32),
        ),
      ],
    );
  }
}

/// Name and the present switch.
class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({
    required this.entry,
    required this.present,
    required this.saving,
    required this.gutter,
    required this.onChanged,
  });

  final AttendanceEntry entry;
  final bool present;
  final bool saving;
  final double gutter;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      key: ValueKey('attendanceRow-${entry.labourId}'),
      padding: EdgeInsets.fromLTRB(gutter, Space.s2, gutter, Space.s2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title.copyWith(color: t.textPrimary),
            ),
          ),
          const SizedBox(width: Space.s3),
          Switch(
            value: present,
            onChanged: saving ? null : onChanged,
            activeTrackColor: t.success,
            // White on green when present; a clear grey knob when absent.
            thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? Colors.white
                  : t.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
