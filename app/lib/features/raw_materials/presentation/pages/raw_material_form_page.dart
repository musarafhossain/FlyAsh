import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/page_layout.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/raw_materials_repository_impl.dart';
import '../../domain/raw_material.dart';
import '../../../../core/widgets/skeletons.dart';

/// Add a raw material, or edit one (with Activate/Deactivate and Delete).
/// Form: name and default price.
class RawMaterialFormPage extends ConsumerStatefulWidget {
  const RawMaterialFormPage({super.key, this.rawMaterialId});

  /// Null = add a new raw material.
  final String? rawMaterialId;

  @override
  ConsumerState<RawMaterialFormPage> createState() =>
      _RawMaterialFormPageState();
}

class _RawMaterialFormPageState extends ConsumerState<RawMaterialFormPage>
    with FormSubmit {
  final _name = TextEditingController();
  final _price = TextEditingController();

  RawMaterial? _rawMaterial; // the saved raw material when editing
  bool _loaded = false;
  Object? _loadError;

  bool get _isEdit => widget.rawMaterialId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _load();
    } else {
      _loaded = true;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final p = await ref
          .read(rawMaterialsRepositoryProvider)
          .get(widget.rawMaterialId!);
      if (!mounted) return;
      setState(() {
        _rawMaterial = p;
        _name.text = p.name;
        _price.text = _plain(p.defaultPrice);
        _loaded = true;
      });
    } on Failure catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  /// "4.50" → "4.5", "7.00" → "7" (easier to edit; same value).
  static String _plain(String v) =>
      (Decimal.tryParse(v) ?? Decimal.zero).toString();

  Future<void> _save() async {
    final repo = ref.read(rawMaterialsRepositoryProvider);
    final input = RawMaterialInput(
      name: _name.text,
      defaultPrice: _price.text.trim(),
    );
    final ok = await submit(() async {
      _rawMaterial = _isEdit
          ? await repo.update(widget.rawMaterialId!, input)
          : await repo.create(input);
    });
    if (!ok || !mounted) return;
    final l = context.l10n;
    showMessage(context, _isEdit ? l.rawMaterialUpdated : l.rawMaterialCreated);
    Navigator.of(context).pop(_rawMaterial);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l.editRawMaterial : l.addRawMaterial),
      ),
      body: !_loaded
          ? (_loadError != null
                ? ErrorState(
                    message: failureText(context, _loadError!),
                    onRetry: _load,
                  )
                : const FormSkeleton(fields: 3, big: {2}))
          : Form(
              key: formKey,
              child: PageBody(children: _fields(context)),
            ),
    );
  }

  List<Widget> _fields(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final v = Validators.of(context);
    final p = _rawMaterial;

    return [
      if (p != null && !p.isActive) ...[
        Row(
          children: [
            StatusPill(l.inactive),
            const SizedBox(width: Space.s2),
            Expanded(
              child: Text(
                l.inactiveRawMaterialHint,
                style: AppTypography.caption.copyWith(color: t.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s4),
      ],
      TextFormField(
        controller: _name,
        textInputAction: TextInputAction.next,
        textCapitalization: TextCapitalization.words,
        maxLength: 100,
        validator: v.required,
        decoration: InputDecoration(
          labelText: l.rawMaterialName,
          hintText: l.rawMaterialNameHint,
          prefixIcon: const Icon(Icons.view_module_outlined),
          errorText: fieldErrors['name'],
          counterText: '',
        ),
      ),
      const SizedBox(height: Space.s4),
      MoneyField(
        controller: _price,
        label: l.defaultPrice,
        validator: v.money,
        errorText: fieldErrors['default_price'],
      ),
      const SizedBox(height: Space.s4),
      if (error != null) ...[
        FormErrorBanner(error!),
        const SizedBox(height: Space.s3),
      ],
      BusyButton(
        label: _isEdit ? l.save : l.addRawMaterial,
        busy: busy,
        onPressed: _save,
      ),
    ];
  }
}
