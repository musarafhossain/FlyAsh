import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/oklch.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'cards.dart';
import 'motion.dart';
import 'status_pill.dart';

/// Circle colours for list avatars, made in OKLCH: ten hues with the same
/// lightness and chroma, so every avatar looks equally strong and white
/// text on top has the same contrast (about 4.8:1) on all of them, in
/// light and dark mode.
final kAvatarColors = <Color>[
  // Hues (degrees); yellows are left out: at this lightness they turn olive.
  for (final hue in const <double>[
    25,
    50,
    140,
    160,
    195,
    235,
    265,
    295,
    325,
    355,
  ])
    oklch(0.55, 0.16, hue),
];

/// The same seed always gets the same colour (stable on every platform).
Color avatarColor(String seed) {
  var h = 0x811c9dc5;
  for (final c in seed.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return kAvatarColors[h % kAvatarColors.length];
}

/// A coloured circle with a white icon or short text, as in list rows.
/// [dimmed] shows it grey (e.g. an inactive record).
class ColorAvatar extends StatelessWidget {
  const ColorAvatar({
    super.key,
    required this.seed,
    this.icon,
    this.text,
    this.size = 48,
    this.dimmed = false,
    this.heroTag,
  }) : assert(icon != null || text != null);

  /// With the same tag on a list row and on the detail page, the avatar
  /// flies from one to the other when the page opens (shared element).
  final Object? heroTag;

  final String seed;
  final IconData? icon;
  final String? text;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final avatar = _circle(t);
    return heroTag == null ? avatar : Hero(tag: heroTag!, child: avatar);
  }

  Widget _circle(AppTokens t) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dimmed ? t.textTertiary : avatarColor(seed),
        shape: BoxShape.circle,
      ),
      child: icon != null
          ? Icon(icon, size: size * 0.5, color: Colors.white)
          : Text(
              text!,
              // Keeps the look while the avatar flies between pages.
              textScaler: TextScaler.noScaling,
              style: AppTypography.label.copyWith(
                decoration: TextDecoration.none,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
              ),
            ),
    );
  }
}

/// Coloured circle with a person's initials ("Rahim Traders" → "RT").
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.size = 48, this.heroTag});

  final String name;
  final double size;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) => ColorAvatar(
    seed: name,
    text: Fmt.initials(name),
    size: size,
    heroTag: heroTag,
  );
}

/// A list of rows split by thin lines (like a phone contacts list). Use
/// with [ListRowSurface] rows.
///
/// [flat]: no card, border or background of its own; the rows sit on the
/// page and line up with the search field above them.
class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children, this.flat = false});

  final List<Widget> children;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(height: 1),
          // Rows come in one after another (stagger); a row that stays
          // after a reload keeps its key and does not replay.
          StaggeredEntrance(key: child.key, index: i, child: child),
        ],
      ],
    );
    if (flat) return _FlatScope(child: rows);
    return AppCard(padding: EdgeInsets.zero, child: rows);
  }
}

/// Tells [ListRowSurface] it is in a flat [ListGroup].
class _FlatScope extends InheritedWidget {
  const _FlatScope({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FlatScope>() != null;

  @override
  bool updateShouldNotify(_FlatScope old) => false;
}

/// One flat, tappable row inside a [ListGroup] (no border of its own).
class ListRowSurface extends StatelessWidget {
  const ListRowSurface({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(
      horizontal: Space.s4,
      vertical: Space.s3,
    ),
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Opens the row's action menu (edit, deactivate, delete …).
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        // Flat lists: no side padding, so rows line up with the page.
        padding: _FlatScope.of(context)
            ? const EdgeInsets.symmetric(vertical: Space.s3)
            : padding,
        child: child,
      ),
    ),
  );
}

/// One row in a list of customers, sales, labours … (§9.7)
///
///   [avatar]  Title                      (pill)
///             Subtitle                   Trailing
///             Meta
class EntityListTile extends StatelessWidget {
  const EntityListTile({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.meta,
    this.trailing,
    this.trailingTone,
    this.status,
    this.statusTone = StatusTone.neutral,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final Widget? leading;
  final String? subtitle;
  final String? meta;

  /// Right-aligned value, e.g. "₹33,500"
  final String? trailing;

  /// Color for the trailing value (e.g. error for a due amount)
  final Color? trailingTone;
  final String? status;
  final StatusTone statusTone;
  final VoidCallback? onTap;

  /// Opens the action menu next to this row (gets the row's context).
  final ValueChanged<BuildContext>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListRowSurface(
      onTap: onTap,
      onLongPress: onLongPress == null ? null : () => onLongPress!(context),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Space.s3)],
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
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                if (meta != null)
                  Text(
                    meta!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: t.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.s2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (status != null) StatusPill(status!, tone: statusTone),
              if (trailing != null) ...[
                if (status != null) const SizedBox(height: Space.s1),
                Text(
                  trailing!,
                  style: AppTypography.bodyStrong.copyWith(
                    color: trailingTone ?? t.textPrimary,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// One line in a summary card.
class SummaryLine {
  const SummaryLine(
    this.label,
    this.value, {
    this.icon,
    this.emphasis = false,
    this.color,
    this.dividerBefore = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final bool emphasis;
  final Color? color;
  final bool dividerBefore;
}

/// Label → amount rows with an optional total line (§9.12),
/// e.g. sale totals.
class LineItemSummaryCard extends StatelessWidget {
  const LineItemSummaryCard({super.key, required this.lines, this.title});

  final String? title;
  final List<SummaryLine> lines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: AppTypography.title.copyWith(color: t.textPrimary),
            ),
            const SizedBox(height: Space.s2),
          ],
          for (final line in lines) ...[
            if (line.dividerBefore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.s2),
                child: Divider(),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s1),
              child: Row(
                children: [
                  if (line.icon != null) ...[
                    Icon(line.icon, size: 18, color: t.textTertiary),
                    const SizedBox(width: Space.s2),
                  ],
                  Expanded(
                    child: Text(
                      line.label,
                      style:
                          (line.emphasis
                                  ? AppTypography.title
                                  : AppTypography.body)
                              .copyWith(
                                color: line.emphasis
                                    ? t.textPrimary
                                    : t.textSecondary,
                              ),
                    ),
                  ),
                  Text(
                    line.value,
                    style:
                        (line.emphasis
                                ? AppTypography.title
                                : AppTypography.bodyStrong)
                            .copyWith(
                              color: line.color ?? t.textPrimary,
                              fontFeatures: AppTypography.tabular,
                            ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Nothing here yet" on a card: a muted icon in a soft circle, then the
/// [text] (an empty list on a detail page or the dashboard).
class EmptyCard extends StatelessWidget {
  const EmptyCard({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: t.textTertiary),
          ),
          const SizedBox(width: Space.s3),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(color: t.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Title row of a detail list ("Payments (3)") with an optional [onAdd]
/// plus button on the right.
class DetailSectionHeader extends StatelessWidget {
  const DetailSectionHeader(
    this.title, {
    super.key,
    this.onAdd,
    this.addTooltip,
    this.showAdd = false,
  });

  final String title;

  /// Null while an action runs (the button shows disabled).
  final VoidCallback? onAdd;
  final String? addTooltip;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s2),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTypography.title.copyWith(color: t.textPrimary),
              ),
            ),
            if (showAdd)
              IconButton.filledTonal(
                tooltip: addTooltip,
                onPressed: onAdd,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add),
              ),
          ],
        ),
      ),
    );
  }
}

/// A titled list inside a detail page (a sale's items, payments …): the
/// title (with an optional plus button), then the rows on one card split by
/// lines, or [empty] text with [emptyIcon], and an optional [footer] under
/// the card (e.g. a pager).
class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.title,
    required this.children,
    this.empty,
    this.emptyIcon = Icons.inbox_outlined,
    this.footer,
    this.onAdd,
    this.addTooltip,
    this.showAdd = false,
  });

  final String title;
  final List<Widget> children;
  final String? empty;
  final IconData emptyIcon;
  final Widget? footer;
  final VoidCallback? onAdd;
  final String? addTooltip;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailSectionHeader(
          title,
          onAdd: onAdd,
          addTooltip: addTooltip,
          showAdd: showAdd,
        ),
        if (children.isEmpty && empty != null)
          EmptyCard(icon: emptyIcon, text: empty!)
        else
          ListGroup(children: children),
        ?footer,
      ],
    );
  }
}

/// One row in a [DetailSection]: round [leading], title, subtitle and an
/// amount on the right. A long press opens [onLongPress] (its menu).
class DetailRow extends StatefulWidget {
  const DetailRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.footer,
    required this.amount,
    this.amountColor,
    this.onLongPress,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  /// Optional content below the subtitle, for example a delivery progress
  /// indicator on a booked sale item.
  final Widget? footer;
  final String amount;
  final Color? amountColor;

  /// Gets the row's context, to open the action menu next to it.
  final ValueChanged<BuildContext>? onLongPress;

  /// Lines the subtitle shows while collapsed.
  static const collapsedLines = 2;

  @override
  State<DetailRow> createState() => _DetailRowState();
}

/// A subtitle cut off at two lines opens in full on a tap (the row grows
/// with a short animation) and closes on the next tap.
class _DetailRowState extends State<DetailRow> {
  bool _expanded = false;

  /// Whether the subtitle needs more than [DetailRow.collapsedLines] in the
  /// text column; measured on layout, so only such a row reacts to a tap.
  bool _overflows = false;

  void _measured(bool overflows) {
    if (overflows == _overflows) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _overflows = overflows);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final subtitle = widget.subtitle ?? '';
    final subtitleStyle = AppTypography.caption.copyWith(
      color: t.textSecondary,
      fontFeatures: AppTypography.tabular,
    );
    final open = _expanded && _overflows;
    return Builder(
      builder: (row) => ListRowSurface(
        onTap: _overflows ? () => setState(() => _expanded = !_expanded) : null,
        onLongPress: widget.onLongPress == null
            ? null
            : () => widget.onLongPress!(row),
        child: Row(
          crossAxisAlignment: open
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            widget.leading,
            const SizedBox(width: Space.s3),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong.copyWith(
                      color: t.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final painter = TextPainter(
                          text: TextSpan(text: subtitle, style: subtitleStyle),
                          maxLines: DetailRow.collapsedLines,
                          textDirection: Directionality.of(context),
                          textScaler: MediaQuery.textScalerOf(context),
                        )..layout(maxWidth: constraints.maxWidth);
                        _measured(painter.didExceedMaxLines);
                        painter.dispose();
                        return AnimatedSize(
                          duration: Motion.base,
                          curve: Motion.standard,
                          alignment: Alignment.topCenter,
                          child: Text(
                            subtitle,
                            maxLines: open ? null : DetailRow.collapsedLines,
                            overflow: open
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: subtitleStyle,
                          ),
                        );
                      },
                    ),
                  if (widget.footer != null) ...[
                    const SizedBox(height: Space.s2),
                    widget.footer!,
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.s2),
            Text(
              widget.amount,
              style: AppTypography.bodyStrong.copyWith(
                color: widget.amountColor ?? t.textPrimary,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Green round icon for a payment row.
class PaymentAvatar extends StatelessWidget {
  const PaymentAvatar(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: t.successBg, shape: BoxShape.circle),
      child: Icon(icon, size: 22, color: t.success),
    );
  }
}
