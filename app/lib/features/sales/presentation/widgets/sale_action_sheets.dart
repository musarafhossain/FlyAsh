import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/sale.dart';
import '../pages/sale_form_page.dart' show kPaymentMethods;
import '../sale_labels.dart';

DateTime _local(String ymd) {
  final d = Ymd.parse(ymd);
  return DateTime(d.year, d.month, d.day);
}

String _ymd(DateTime d) => Ymd.format(DateTime.utc(d.year, d.month, d.day));

/// Date row that opens a date picker between [first] and [last].
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.value,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  final String label;
  final String value;
  final String first;
  final String last;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: Radii.mdAll,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _local(value),
          firstDate: _local(first),
          lastDate: _local(last),
        );
        if (picked != null) onChanged(_ymd(picked));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.event),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(Fmt.date(value)),
      ),
    );
  }
}

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => Padding(
        // Keeps the fields above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.s5, 0, Space.s5, Space.s5),
          child: child,
        ),
      ),
    );

/// Add payment (03-AppFlow §5.2): amount prefilled with the due, date
/// (today), method, note. Pops with a [PaymentInput].
Future<PaymentInput?> showAddPaymentSheet(
  BuildContext context, {
  required Sale sale,
  required String today,
}) => showPaymentSheet(
  context,
  dueAmount: sale.summary.dueAmount,
  minDate: sale.summary.saleDate,
  today: today,
);

/// The same payment sheet for any record with a due (sales, purchases):
/// [dueAmount] is prefilled and the most allowed, [minDate] the first date.
Future<PaymentInput?> showPaymentSheet(
  BuildContext context, {
  required String dueAmount,
  required String minDate,
  required String today,
}) => _sheet(
  context,
  _AddPaymentSheet(dueAmount: dueAmount, minDate: minDate, today: today),
);

class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({
    required this.dueAmount,
    required this.minDate,
    required this.today,
  });

  final String dueAmount;
  final String minDate;
  final String today;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: (Decimal.tryParse(widget.dueAmount) ?? Decimal.zero).toString(),
  );
  final _note = TextEditingController();
  late String _date = widget.today;
  String _method = 'cash';

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final v = Validators.of(context);
    final due = Decimal.tryParse(widget.dueAmount) ?? Decimal.zero;
    final saleDate = widget.minDate;

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.addPayment,
            style: AppTypography.h3.copyWith(color: t.textPrimary),
          ),
          Text(
            l.dueAmount(Fmt.money(widget.dueAmount)),
            style: AppTypography.body.copyWith(color: t.error),
          ),
          const SizedBox(height: Space.s4),
          MoneyField(
            controller: _amount,
            label: l.amount,
            validator: (x) {
              final e = v.money(x);
              if (e != null) return e;
              final value = Decimal.parse(x!.trim());
              if (value <= Decimal.zero) return l.invalidAmount;
              return value > due
                  ? l.cannotExceedDue(Fmt.money(due.toString()))
                  : null;
            },
          ),
          const SizedBox(height: Space.s3),
          _DateRow(
            label: l.paymentDate,
            value: _date,
            first: saleDate.compareTo(widget.today) > 0
                ? widget.today
                : saleDate,
            last: widget.today,
            onChanged: (d) => setState(() => _date = d),
          ),
          const SizedBox(height: Space.s3),
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            children: [
              for (final m in kPaymentMethods)
                ChoiceChip(
                  label: Text(l.paymentMethodText(m)),
                  selected: _method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          const SizedBox(height: Space.s3),
          TextFormField(
            controller: _note,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: l.paymentNoteOptional,
              counterText: '',
            ),
          ),
          const SizedBox(height: Space.s4),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                PaymentInput(
                  amount: _amount.text.trim(),
                  method: _method,
                  note: textOrNull(_note),
                  paymentDate: _date,
                ),
              );
            },
            child: Text(l.addPayment),
          ),
        ],
      ),
    );
  }
}

/// Mark delivered (03-AppFlow §5.2): delivered date, default today.
/// Pops with the date.
Future<String?> showDeliverSheet(
  BuildContext context, {
  required String invoiceNo,
  required String saleDate,
  required String today,
}) => _sheet(
  context,
  _DeliverSheet(invoiceNo: invoiceNo, saleDate: saleDate, today: today),
);

class _DeliverSheet extends StatefulWidget {
  const _DeliverSheet({
    required this.invoiceNo,
    required this.saleDate,
    required this.today,
  });

  final String invoiceNo;
  final String saleDate;
  final String today;

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  late String _date = widget.today;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.markDeliveredTitle(widget.invoiceNo),
          style: AppTypography.h3.copyWith(color: t.textPrimary),
        ),
        const SizedBox(height: Space.s4),
        _DateRow(
          label: l.deliveredOn,
          value: _date,
          first: widget.saleDate.compareTo(widget.today) > 0
              ? widget.today
              : widget.saleDate,
          last: widget.today,
          onChanged: (d) => setState(() => _date = d),
        ),
        const SizedBox(height: Space.s4),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(_date),
          icon: const Icon(Icons.check),
          label: Text(l.markDelivered),
        ),
      ],
    );
  }
}

/// Sheet for one (partial) delivery of a booking: a date, a quantity per item
/// and a note. More than what is left is allowed (the customer took extra):
/// the extra is billed, so saving first confirms how much the bill goes up.
/// Returns null when dismissed.
Future<DeliveryInput?> showAddDeliverySheet(
  BuildContext context, {
  required Sale sale,
  required String today,
}) => _sheet(context, _AddDeliverySheet(sale: sale, today: today));

class _AddDeliverySheet extends StatefulWidget {
  const _AddDeliverySheet({required this.sale, required this.today});

  final Sale sale;
  final String today;

  @override
  State<_AddDeliverySheet> createState() => _AddDeliverySheetState();
}

class _AddDeliverySheetState extends State<_AddDeliverySheet> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  // Every item, also fully delivered ones: extra can still be added to them.
  late final List<SaleItem> _items = [
    for (final i in widget.sale.items)
      if (i.id.isNotEmpty) i,
  ];
  late final List<TextEditingController> _qty = [
    for (final _ in _items) TextEditingController(text: '0'),
  ];
  late String _date = widget.today;

  @override
  void dispose() {
    _note.dispose();
    for (final c in _qty) {
      c.dispose();
    }
    super.dispose();
  }

  Decimal _value(TextEditingController c) =>
      Decimal.tryParse(c.text.trim()) ?? Decimal.zero;

  void _fillAll() {
    setState(() {
      for (var i = 0; i < _items.length; i++) {
        _qty[i].text = _items[i].remaining.toString();
      }
    });
  }

  /// When a quantity is more than what is left, asks before saving: one line
  /// per item with its billed extra and the total the bill goes up by.
  /// True when nothing is extra or the user agreed.
  Future<bool> _confirmExtra() async {
    final l = context.l10n;
    final lines = <String>[];
    var total = Decimal.zero;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final extra = _value(_qty[i]) - item.remaining;
      if (extra <= Decimal.zero) continue;
      final price = Decimal.tryParse(item.unitPrice) ?? Decimal.zero;
      final amount = extra * price;
      total += amount;
      lines.add(
        l.overDeliveryLine(
          item.productName,
          Fmt.count(extra.toString()),
          Fmt.money(item.unitPrice),
          Fmt.money(amount.toString()),
        ),
      );
    }
    if (lines.isEmpty) return true;
    final taxed =
        (Decimal.tryParse(widget.sale.taxPercent) ?? Decimal.zero) >
        Decimal.zero;
    return showConfirmDialog(
      context,
      title: l.overDeliveryTitle,
      message: [
        ...lines,
        '',
        l.overDeliveryTotal(Fmt.money(total.toString())),
        if (taxed) l.overDeliveryTax,
      ].join('\n'),
      confirmLabel: l.saveDelivery,
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final items = <(String, String)>[
      for (var i = 0; i < _items.length; i++)
        if (_value(_qty[i]) > Decimal.zero)
          (_items[i].id, _value(_qty[i]).toString()),
    ];
    if (items.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.enterSomeQuantity)));
      return;
    }
    if (!await _confirmExtra()) return;
    if (!mounted) return;
    Navigator.of(context).pop(
      DeliveryInput(
        deliveredDate: _date,
        note: textOrNull(_note),
        items: items,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final v = Validators.of(context);
    final saleDate = widget.sale.summary.saleDate;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.addDeliveryTitle(widget.sale.summary.invoiceNo),
            style: AppTypography.h3.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: Space.s4),
          _DateRow(
            label: l.deliveredOn,
            value: _date,
            first: saleDate.compareTo(widget.today) > 0
                ? widget.today
                : saleDate,
            last: widget.today,
            onChanged: (d) => setState(() => _date = d),
          ),
          for (var i = 0; i < _items.length; i++) ...[
            const SizedBox(height: Space.s3),
            TextFormField(
              controller: _qty[i],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d{0,9}(\.\d{0,2})?'),
                ),
              ],
              decoration: InputDecoration(
                labelText: _items[i].productName,
                helperText: l.remainingQty(
                  Fmt.count(_items[i].remaining.toString()),
                ),
              ),
              validator: (x) => (x ?? '').trim().isEmpty ? null : v.money(x),
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _fillAll,
              child: Text(l.deliverAllRemaining),
            ),
          ),
          TextFormField(
            controller: _note,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: l.deliveryNoteOptional,
              counterText: '',
            ),
          ),
          const SizedBox(height: Space.s4),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(l.saveDelivery),
          ),
        ],
      ),
    );
  }
}
