import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Hoja modal para crear o editar un movimiento financiero.
///
/// No conoce el BLoC ni el repositorio: valida los campos y devuelve un
/// [Movement] al cerrar con `Navigator.pop(context, movement)`.
class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({super.key, this.movement});

  final Movement? movement;

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _category;
  late final TextEditingController _amount;
  late MovementType _type;
  late DateTime _date;

  bool get _isEditing => widget.movement != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.movement;
    _title = TextEditingController(text: existing?.title ?? '');
    _category = TextEditingController(text: existing?.category ?? '');
    _amount = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(2),
    );
    _type = existing?.type ?? MovementType.expense;
    _date = existing?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    final existing = widget.movement;

    final movement = Movement(
      id: existing?.id ?? 'tx-${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      category: _category.text.trim(),
      amount: parsedAmount,
      type: _type,
      date: _date,
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
      createdBy: existing?.createdBy,
      deletedAt: existing?.deletedAt,
    );

    Navigator.of(context).pop(movement);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Editar movimiento' : 'Nueva transacción',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('movement_title'),
                controller: _title,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Escribe un título.';
                  if (text.length > 120) return 'Máximo 120 caracteres.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('movement_category'),
                controller: _category,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Escribe una categoría.';
                  if (text.length > 60) return 'Máximo 60 caracteres.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('movement_amount'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: 'S/ ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final normalized = (value ?? '').trim().replaceAll(',', '.');
                  final parsed = double.tryParse(normalized);
                  if (parsed == null || parsed <= 0) {
                    return 'Ingresa un monto mayor que 0.';
                  }
                  if (parsed > 1000000) {
                    return 'El monto supera el límite permitido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SegmentedButton<MovementType>(
                segments: const [
                  ButtonSegment(
                    value: MovementType.income,
                    label: Text('Ingreso'),
                    icon: Icon(Icons.south_west_rounded),
                  ),
                  ButtonSegment(
                    value: MovementType.expense,
                    label: Text('Egreso'),
                    icon: Icon(Icons.north_east_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() => _type = selection.first);
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                key: const Key('movement_date'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Fecha'),
                subtitle: Text(
                  '${_date.day.toString().padLeft(2, '0')}/'
                  '${_date.month.toString().padLeft(2, '0')}/'
                  '${_date.year}',
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('movement_save'),
                onPressed: _submit,
                icon: const Icon(Icons.save_rounded),
                label: Text(_isEditing ? 'Guardar cambios' : 'Registrar'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
