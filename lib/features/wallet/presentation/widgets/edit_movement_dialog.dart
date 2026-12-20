import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Formulario de edición. Devuelve el movimiento editado con Navigator.pop
/// o null si el usuario cancela. No conoce el bloc: solo valida entradas.
class EditMovementDialog extends StatefulWidget {
  const EditMovementDialog({super.key, required this.movement});

  final Movement movement;

  @override
  State<EditMovementDialog> createState() => _EditMovementDialogState();
}

class _EditMovementDialogState extends State<EditMovementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.movement.title,
  );
  late final TextEditingController _amount = TextEditingController(
    text: widget.movement.amount.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Acepta coma o punto, máximo dos decimales, mayor que cero.
  static double? parseAmount(String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return null;
    final value = double.tryParse(text);
    if (value == null || value <= 0) return null;
    return value;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      widget.movement.copyWith(
        title: _title.text.trim(),
        amount: parseAmount(_amount.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar movimiento'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Título'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Escribe un título'
                  : null,
            ),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Monto (S/)',
                helperText: 'Ejemplo: 25.50 o 25,50',
              ),
              validator: (value) => parseAmount(value ?? '') == null
                  ? 'Monto positivo, máximo 2 decimales'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
