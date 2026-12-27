import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/widgets/service_card.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

class ExchangeRateCard extends StatelessWidget {
  const ExchangeRateCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceCard<ExchangeRate>(
      title: 'Dólar hoy',
      icon: Icons.currency_exchange,
      keyPrefix: 'exchange',
      idleMessage: 'Consulta cuántos soles vale un dólar.',
      idleButton: 'Consultar tipo de cambio',
      readyBuilder: (context, rate) => _ExchangeContent(rate: rate),
    );
  }
}

class _ExchangeContent extends StatelessWidget {
  const _ExchangeContent({required this.rate});

  final ExchangeRate rate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'US \$ 1 = S/ ${rate.rate.toStringAsFixed(3)}',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            InfoChip(
              icon: Icons.event_rounded,
              label: 'Actualizado ${formatDay(rate.updatedAt)}',
            ),
            if (rate.authenticated)
              const InfoChip(
                icon: Icons.vpn_key_outlined,
                label: 'Con clave (Bearer)',
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Tipos de cambio por ExchangeRate-API',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
