import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/session.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/cards.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/list_items.dart';
import '../../../../core/widgets/page_layout.dart';
import '../../../../core/widgets/search_picker_sheet.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../raw_materials/data/raw_materials_repository_impl.dart';
import '../../../raw_materials/domain/raw_material.dart';
import '../../../raw_materials/presentation/pages/raw_materials_list_page.dart'
    show RawMaterialTile;
import '../../../sales/presentation/pages/sale_form_page.dart'
    show kPaymentMethods;
import '../../../sales/presentation/sale_labels.dart';
import '../../../suppliers/data/suppliers_repository_impl.dart';
import '../../../suppliers/domain/supplier.dart';
import '../../../suppliers/presentation/pages/suppliers_list_page.dart'
    show SupplierTile;
import '../../data/purchases_repository_impl.dart';
import '../../domain/purchase.dart';

Decimal _dec(String text) => Decimal.tryParse(text.trim()) ?? Decimal.zero;

/// One item card in the form.
class _ItemRow {
  _ItemRow({
    this.rawMaterialId,
    this.rawMaterialName,
    String quantity = '',
    String price = '',
  }) : quantity = TextEditingController(text: quantity),
       price = TextEditingController(text: price);

  final key = UniqueKey();
  String? rawMaterialId;
  String? rawMaterialName;
  final TextEditingController quantity;
  final TextEditingController price;

  Decimal get lineTotal => _dec(quantity.text) * _dec(price.text);

  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

/// New purchase, or edit one (10-Raw-Material-Purchases-Plan):
/// supplier (pick, or add a new one inline) → date → items (raw material
/// fills the price, editable) → transport, discount, tax → payment made
/// now (new purchases only) → notes. The summary bar shows Total · Due
/// live; the server's numbers are final after save. Leaving with unsaved
/// changes asks first. Pops with the saved [Purchase].
class PurchaseFormPage extends ConsumerStatefulWidget {
  const PurchaseFormPage({super.key, this.purchaseId, this.supplierId});

  /// Null = new purchase.
  final String? purchaseId;

  /// Start with this supplier selected (from `?supplier=`).
  final String? supplierId;

  @override
  ConsumerState<PurchaseFormPage> createState() => _PurchaseFormPageState();
}

class _PurchaseFormPageState extends ConsumerState<PurchaseFormPage>
    with FormSubmit {
  Supplier? _supplier;
  bool _newSupplier = false;
  final _nsName = TextEditingController();
  final _nsPhone = TextEditingController();

  late String _purchaseDate = ref.read(businessDateProvider);

  final List<_ItemRow> _items = [_ItemRow()];
  final _transport = TextEditingController();
  final _discount = TextEditingController();
  final _tax = TextEditingController();
  final _payAmount = TextEditingController();
  final _payNote = TextEditingController();
  String _payMethod = 'cash';
  final _notes = TextEditingController();

  /// Already paid (edit): the new total cannot be below it.
  String _paidBefore = '0';

  bool _loaded = false;
  Object? _loadError;
  bool _dirty = false;
  String? _supplierError;

  /// After the first Save tap: empty item cards say "Select a raw material".
  bool _triedSave = false;

  bool get _isEdit => widget.purchaseId != null;
  String get _today => ref.read(businessDateProvider);

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadPurchase();
    } else if (widget.supplierId != null) {
      _loadSupplier(widget.supplierId!);
    } else {
      _loaded = true;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nsName,
      _nsPhone,
      _transport,
      _discount,
      _tax,
      _payAmount,
      _payNote,
      _notes,
    ]) {
      c.dispose();
    }
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- load

  Future<void> _loadSupplier(String id) async {
    try {
      final s = await ref.read(suppliersRepositoryProvider).get(id);
      if (mounted) setState(() => _supplier = s);
    } on Failure {
      // Still usable: the user picks a supplier.
    } finally {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _loadPurchase() async {
    setState(() => _loadError = null);
    try {
      final p = await ref
          .read(purchasesRepositoryProvider)
          .get(widget.purchaseId!);
      if (!mounted) return;
      final s = p.summary;
      String plain(String v) => _dec(v).toString();
      String amount(String v) => Purchase.isZeroAmount(v) ? '' : plain(v);
      setState(() {
        _supplier = Supplier(
          id: s.supplierId ?? '',
          name: s.supplierName ?? '',
          phone: s.supplierPhone ?? '',
          address: p.supplierAddress,
        );
        _purchaseDate = s.purchaseDate;
        for (final i in _items) {
          i.dispose();
        }
        _items
          ..clear()
          ..addAll([
            for (final item in p.items)
              _ItemRow(
                rawMaterialId: item.rawMaterialId,
                rawMaterialName: item.rawMaterialName,
                quantity: plain(item.quantity),
                price: plain(item.unitPrice),
              ),
          ]);
        if (_items.isEmpty) _items.add(_ItemRow());
        _transport.text = amount(p.transportCharge);
        _discount.text = amount(p.discount);
        _tax.text = amount(p.taxPercent);
        _notes.text = p.notes ?? '';
        _paidBefore = s.paidAmount;
        _loaded = true;
      });
    } on Failure catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  // -------------------------------------------------------------- totals

  Decimal get _subtotal =>
      _items.fold(Decimal.zero, (sum, i) => sum + i.lineTotal);

  /// Subtotal + transport − discount (what tax is a percent of).
  Decimal get _taxable =>
      _subtotal + _dec(_transport.text) - _dec(_discount.text);

  /// Tax rounded to paise, like the server.
  Decimal get _taxAmount => (_taxable * _dec(_tax.text) / Decimal.fromInt(100))
      .toDecimal(scaleOnInfinitePrecision: 6)
      .round(scale: 2);
  Decimal get _total => _taxable + _taxAmount;
  Decimal get _paid => _isEdit ? _dec(_paidBefore) : _dec(_payAmount.text);

  void _changed() => setState(() => _dirty = true);

  // ------------------------------------------------------------- pickers

  Future<void> _pickSupplier() async {
    final l = context.l10n;
    final repo = ref.read(suppliersRepositoryProvider);
    final picked = await showSearchPicker<Supplier>(
      context,
      title: l.selectSupplier,
      searchHint: l.searchSuppliers,
      fetch: (page, search) =>
          repo.list(page: page, search: search, active: true),
      header: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            setState(() {
              _newSupplier = true;
              _supplier = null;
              _supplierError = null;
              _dirty = true;
            });
          },
          icon: const Icon(Icons.add_business_outlined),
          label: Text(l.newSupplier),
        ),
      ),
      // The same row as the supplier list.
      itemBuilder: (context, s) =>
          SupplierTile(supplier: s, onTap: () => Navigator.of(context).pop(s)),
    );
    if (picked != null) {
      setState(() {
        _supplier = picked;
        _newSupplier = false;
        _supplierError = null;
        _dirty = true;
      });
    }
  }

  Future<void> _pickRawMaterial(_ItemRow row) async {
    final l = context.l10n;
    final repo = ref.read(rawMaterialsRepositoryProvider);
    final picked = await showSearchPicker<RawMaterial>(
      context,
      title: l.selectRawMaterial,
      searchHint: l.searchRawMaterials,
      fetch: (page, search) =>
          repo.list(page: page, search: search, active: true),
      // The same row as the raw material list.
      itemBuilder: (context, m) => RawMaterialTile(
        rawMaterial: m,
        onTap: () => Navigator.of(context).pop(m),
      ),
    );
    if (picked == null) return;
    setState(() {
      row
        ..rawMaterialId = picked.id
        ..rawMaterialName = picked.name;
      row.price.text = _dec(picked.defaultPrice).toString();
      _dirty = true;
    });
  }

  Future<void> _pickDate() async {
    DateTime local(String ymd) {
      final d = Ymd.parse(ymd);
      return DateTime(d.year, d.month, d.day);
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: local(_purchaseDate),
      firstDate: local('2020-01-01'),
      lastDate: local(_today),
    );
    if (picked != null) {
      setState(
        () => _purchaseDate = Ymd.format(
          DateTime.utc(picked.year, picked.month, picked.day),
        ),
      );
      _changed();
    }
  }

  // ---------------------------------------------------------------- save

  Future<void> _save() async {
    final l = context.l10n;
    // Checks the form fields cannot express.
    setState(() {
      _triedSave = true;
      _supplierError = (_supplier == null && !_newSupplier)
          ? l.selectSupplierError
          : null;
    });
    final missingMaterial = _items.any((i) => i.rawMaterialId == null);
    if (_supplierError != null || missingMaterial) {
      formKey.currentState?.validate();
      return;
    }

    String orZero(TextEditingController c) =>
        c.text.trim().isEmpty ? '0' : c.text.trim();

    final input = PurchaseInput(
      supplierId: _newSupplier ? null : _supplier!.id,
      newSupplier: _newSupplier
          ? NewSupplierInput(name: _nsName.text, phone: _nsPhone.text)
          : null,
      purchaseDate: _purchaseDate,
      items: [
        for (final i in _items)
          PurchaseItemInput(
            rawMaterialId: i.rawMaterialId!,
            quantity: i.quantity.text.trim(),
            unitPrice: i.price.text.trim(),
          ),
      ],
      transportCharge: orZero(_transport),
      discount: orZero(_discount),
      taxPercent: orZero(_tax),
      payment: !_isEdit && _dec(_payAmount.text) > Decimal.zero
          ? PaymentInput(
              amount: _payAmount.text.trim(),
              method: _payMethod,
              note: textOrNull(_payNote),
            )
          : null,
      notes: textOrNull(_notes),
    );

    final repo = ref.read(purchasesRepositoryProvider);
    late (Purchase, String) result;
    final ok = await submit(() async {
      result = _isEdit
          ? await repo.update(widget.purchaseId!, input)
          : await repo.create(input);
    });
    if (!ok || !mounted) return;
    final (purchase, message) = result;
    setState(() => _dirty = false);
    showMessage(context, message);
    // Back to where the form was opened from (list, detail or supplier).
    // A form opened on its own goes to the purchases list.
    if (context.canPop()) {
      context.pop(purchase);
    } else {
      context.go('/purchases');
    }
  }

  /// "This phone belongs to …" → use that supplier instead.
  Future<void> _useExisting(String id) async {
    try {
      final s = await ref.read(suppliersRepositoryProvider).get(id);
      if (!mounted) return;
      setState(() {
        _supplier = s;
        _newSupplier = false;
        fieldErrors = const {};
        errorData = null;
      });
    } on Failure catch (f) {
      if (mounted) showMessage(context, failureText(context, f));
    }
  }

  Future<void> _confirmLeave() async {
    final l = context.l10n;
    final leave = await showConfirmDialog(
      context,
      title: _isEdit ? l.discardChangesTitle : l.discardPurchaseTitle,
      message: l.discardSaleMessage,
      confirmLabel: l.discard,
      cancelLabel: l.keepEditing,
      destructive: true,
    );
    if (leave && mounted) {
      setState(() => _dirty = false);
      Navigator.of(context).pop();
    }
  }

  // ----------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEdit ? l.editPurchase : l.newPurchase)),
        body: !_loaded
            ? (_loadError != null
                  ? ErrorState(
                      message: failureText(context, _loadError!),
                      onRetry: _loadPurchase,
                    )
                  : const DetailSkeleton(
                      maxWidth: 760,
                      children: [
                        SkeletonLines(count: 2, title: true),
                        SizedBox(height: Space.s3),
                        SkeletonLines(count: 3, title: true),
                        SizedBox(height: Space.s3),
                        SkeletonLines(count: 4, title: true),
                      ],
                    ))
            : Form(
                key: formKey,
                child: PageBody(maxWidth: 760, children: _sections(context)),
              ),
        bottomNavigationBar: _loaded
            ? _SummaryBar(
                total: _total,
                paid: _paid,
                due: _total - _paid,
                busy: busy,
                saveLabel: _isEdit ? l.save : l.savePurchase,
                onSave: _save,
              )
            : null,
      ),
    );
  }

  List<Widget> _sections(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final v = Validators.of(context);
    final existingId = idOrNull(errorData?['existing_supplier_id']);

    String? payValidator(String? value) {
      if ((value ?? '').trim().isEmpty) return null;
      final e = v.money(value);
      if (e != null) return e;
      return _dec(value!) > _total
          ? l.cannotExceedTotal(Fmt.money(_total.toString()))
          : null;
    }

    String? discountValidator(String? value) {
      if ((value ?? '').trim().isEmpty) return null;
      final e = v.money(value);
      if (e != null) return e;
      final max = _subtotal + _dec(_transport.text);
      return _dec(value!) > max ? l.discountTooHigh : null;
    }

    return [
      // Supplier
      _Section(
        title: l.supplierDetails,
        child: _newSupplier
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nsName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: v.required,
                    onChanged: (_) => _changed(),
                    decoration: InputDecoration(
                      labelText: l.nameField,
                      prefixIcon: const Icon(Icons.store_outlined),
                      errorText: fieldErrors['new_supplier.name'],
                    ),
                  ),
                  const SizedBox(height: Space.s3),
                  TextFormField(
                    controller: _nsPhone,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [const PhoneInputFormatter()],
                    validator: v.optionalPhone,
                    onChanged: (_) => _changed(),
                    decoration: InputDecoration(
                      labelText: l.phoneOptional,
                      prefixText: '+91 ',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      errorText: fieldErrors['new_supplier.phone'],
                    ),
                  ),
                  if (existingId != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _useExisting(existingId),
                        icon: const Icon(Icons.how_to_reg, size: 18),
                        label: Text(l.useThisSupplier),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _pickSupplier,
                      icon: const Icon(Icons.search),
                      label: Text(l.pickExistingSupplier),
                    ),
                  ),
                ],
              )
            : _PickerField(
                label: l.selectSupplier,
                value: _supplier == null
                    ? null
                    : [
                        _supplier!.name,
                        if (_supplier!.hasPhone) _supplier!.phone,
                      ].join(' · '),
                icon: Icons.store_outlined,
                errorText: _supplierError ?? fieldErrors['supplier_id'],
                onTap: _isEdit ? null : _pickSupplier,
              ),
      ),

      // Date
      _Section(
        title: l.date,
        child: _PickerField(
          label: l.purchaseDate,
          value: Fmt.date(_purchaseDate),
          icon: Icons.event,
          errorText: fieldErrors['purchase_date'],
          onTap: _pickDate,
        ),
      ),

      // Items
      _Section(
        title: l.itemsCount('${_items.length}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fieldErrors['items'] != null) ...[
              Text(
                fieldErrors['items']!,
                style: AppTypography.caption.copyWith(color: t.error),
              ),
              const SizedBox(height: Space.s2),
            ],
            for (final (i, row) in _items.indexed) ...[
              _ItemCard(
                key: row.key,
                index: i,
                row: row,
                errors: fieldErrors,
                showMaterialError: _triedSave,
                validators: v,
                canRemove: _items.length > 1,
                onPickMaterial: () => _pickRawMaterial(row),
                onChanged: _changed,
                onRemove: () {
                  setState(() => _items.removeAt(i).dispose());
                  _changed();
                },
              ),
              const SizedBox(height: Space.s3),
            ],
            OutlinedButton.icon(
              onPressed: _items.length >= 50
                  ? null
                  : () {
                      setState(() => _items.add(_ItemRow()));
                      _changed();
                    },
              icon: const Icon(Icons.add),
              label: Text(l.addItem),
            ),
          ],
        ),
      ),

      // Charges
      _Section(
        title: l.amountSummary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: MoneyField(
                    controller: _transport,
                    label: l.transport,
                    validator: (x) =>
                        (x ?? '').trim().isEmpty ? null : v.money(x),
                    errorText: fieldErrors['transport_charge'],
                    onChanged: (_) => _changed(),
                  ),
                ),
                const SizedBox(width: Space.s3),
                Expanded(
                  child: MoneyField(
                    controller: _discount,
                    label: l.discount,
                    validator: discountValidator,
                    errorText: fieldErrors['discount'],
                    onChanged: (_) => _changed(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s3),
            TextFormField(
              controller: _tax,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              validator: (x) {
                final s = (x ?? '').trim();
                if (s.isEmpty) return null;
                final d = Decimal.tryParse(s);
                if (d == null ||
                    d < Decimal.zero ||
                    d > Decimal.fromInt(100) ||
                    d.scale > 2) {
                  return l.invalidTaxPercent;
                }
                return null;
              },
              onChanged: (_) => _changed(),
              decoration: InputDecoration(
                labelText: l.taxPercentField,
                hintText: '0',
                suffixText: '%',
                prefixIcon: const Icon(Icons.percent),
                errorText: fieldErrors['tax_percent'],
                suffixIcon: _tax.text.trim().isEmpty
                    ? null
                    : IconButton(
                        tooltip: l.removeTax,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _tax.clear();
                          _changed();
                        },
                      ),
              ),
            ),
            // Quick tax: 5 · 12 · 18 %.
            Wrap(
              spacing: Space.s2,
              children: [
                for (final rate in const ['5', '12', '18'])
                  CompactChoiceChip(
                    key: Key('tax-$rate'),
                    label: '$rate%',
                    selected: _tax.text.trim() == rate,
                    onSelected: (_) {
                      _tax.text = rate;
                      _changed();
                    },
                  ),
              ],
            ),
            const SizedBox(height: Space.s3),
            LineItemSummaryCard(
              lines: [
                SummaryLine(l.subtotal, Fmt.money(_subtotal.toString())),
                if (_taxAmount > Decimal.zero)
                  SummaryLine(
                    l.taxLine(_dec(_tax.text).toString()),
                    '+ ${Fmt.money(_taxAmount.toString())}',
                  ),
                SummaryLine(
                  l.total,
                  Fmt.money(_total.toString()),
                  emphasis: true,
                ),
                if (_isEdit)
                  SummaryLine(
                    l.alreadyPaid,
                    Fmt.money(_paidBefore),
                    color: t.success,
                  ),
              ],
            ),
          ],
        ),
      ),

      // Payment now (new purchases only; later ones go on the detail page)
      if (!_isEdit)
        _Section(
          title: l.paymentMade,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MoneyField(
                controller: _payAmount,
                label: l.amountOptional,
                validator: payValidator,
                errorText: fieldErrors['payment.amount'],
                onChanged: (_) => _changed(),
              ),
              const SizedBox(height: Space.s3),
              Wrap(
                spacing: Space.s2,
                runSpacing: Space.s2,
                children: [
                  for (final m in kPaymentMethods)
                    CompactChoiceChip(
                      label: l.paymentMethodText(m),
                      selected: _payMethod == m,
                      onSelected: (_) {
                        setState(() => _payMethod = m);
                        _changed();
                      },
                    ),
                ],
              ),
              const SizedBox(height: Space.s3),
              TextFormField(
                controller: _payNote,
                maxLength: 500,
                onChanged: (_) => _changed(),
                decoration: InputDecoration(
                  labelText: l.paymentNoteOptional,
                  counterText: '',
                  errorText: fieldErrors['payment.note'],
                ),
              ),
            ],
          ),
        ),

      _Section(
        title: l.notesOptional,
        child: TextFormField(
          controller: _notes,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => _changed(),
          decoration: InputDecoration(
            hintText: l.purchaseNotesHint,
            errorText: fieldErrors['notes'],
          ),
        ),
      ),

      if (error != null) ...[
        FormErrorBanner(error!),
        const SizedBox(height: Space.s3),
      ],
    ];
  }
}

/// Titled card section of the form.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s4),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTypography.title.copyWith(color: t.textPrimary),
            ),
            const SizedBox(height: Space.s3),
            child,
          ],
        ),
      ),
    );
  }
}

/// A tappable field showing a chosen value (supplier, raw material, date).
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback? onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: onTap != null,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.mdAll,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixIcon: onTap == null
                ? null
                : const Icon(Icons.arrow_drop_down),
            errorText: errorText,
            enabled: onTap != null,
          ),
          child: value == null
              ? null
              : Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(color: t.textPrimary),
                ),
        ),
      ),
    );
  }
}

/// One item: raw material, quantity, price and the line total.
class _ItemCard extends StatelessWidget {
  const _ItemCard({
    super.key,
    required this.index,
    required this.row,
    required this.errors,
    required this.showMaterialError,
    required this.validators,
    required this.canRemove,
    required this.onPickMaterial,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _ItemRow row;
  final Map<String, String> errors;
  final bool showMaterialError;
  final Validators validators;
  final bool canRemove;
  final VoidCallback onPickMaterial;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final v = validators;
    String? err(String field) => errors['items.$index.$field'];

    return Container(
      padding: const EdgeInsets.all(Space.s3),
      decoration: BoxDecoration(
        color: t.surfaceVariant,
        borderRadius: Radii.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _PickerField(
                  label: l.selectRawMaterial,
                  value: row.rawMaterialName,
                  icon: Icons.inventory_2_outlined,
                  errorText:
                      err('raw_material_id') ??
                      (showMaterialError && row.rawMaterialId == null
                          ? l.selectRawMaterialError
                          : null),
                  onTap: onPickMaterial,
                ),
              ),
              if (canRemove)
                IconButton(
                  tooltip: l.removeItem,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: Space.s3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: row.quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d{0,9}(\.\d{0,2})?'),
                    ),
                  ],
                  validator: v.quantity,
                  onChanged: (_) => onChanged(),
                  decoration: InputDecoration(
                    labelText: l.quantity,
                    errorText: err('quantity'),
                    // One line; a long message is cut with "…".
                    errorMaxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: Space.s3),
              Expanded(
                child: MoneyField(
                  controller: row.price,
                  label: l.unitPriceLabel,
                  validator: v.money,
                  errorText: err('unit_price'),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s3),
          // "Line total" on the left, the amount on the right.
          Row(
            children: [
              Text(
                l.lineTotal,
                style: AppTypography.body.copyWith(color: t.textSecondary),
              ),
              const SizedBox(width: Space.s3),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Fmt.money(row.lineTotal.toString()),
                      style: AppTypography.title.copyWith(
                        color: t.textPrimary,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sticky bar: Total · Paid · Due (live) and Save.
class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.total,
    required this.paid,
    required this.due,
    required this.busy,
    required this.saveLabel,
    required this.onSave,
  });

  final Decimal total;
  final Decimal paid;
  final Decimal due;
  final bool busy;
  final String saveLabel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;

    Widget figure(String label, Decimal value, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(color: t.textSecondary),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Fmt.money(value.toString()),
              style: AppTypography.title.copyWith(
                color: color,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: t.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.s4,
            Space.s3,
            Space.s4,
            Space.s3,
          ),
          // heightFactor 1: only as tall as the bar, not the whole screen.
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Row(
                children: [
                  figure(l.total, total, t.textPrimary),
                  figure(l.paid, paid, t.success),
                  figure(
                    l.due,
                    due,
                    due > Decimal.zero ? t.error : t.textTertiary,
                  ),
                  const SizedBox(width: Space.s2),
                  BusyButton(label: saveLabel, busy: busy, onPressed: onSave),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
