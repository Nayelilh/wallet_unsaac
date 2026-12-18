import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../domain/entities/movement.dart';

class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    required this.onDelete,
    required this.onEdit,
  });

  final Movement movement;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final color = movement.isIncome ? Colors.green.shade700 : Colors.red.shade700;
    final sign = movement.isIncome ? '+' : '-';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(
          movement.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
          color: color,
        ),
      ),
      title: Text(movement.title),
      subtitle: Text('${movement.category} · ${formatDate(movement.date)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$sign ${formatMoney(movement.amount)}',
              style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          IconButton(
            tooltip: 'Editar ${movement.title}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Eliminar ${movement.title}',
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
