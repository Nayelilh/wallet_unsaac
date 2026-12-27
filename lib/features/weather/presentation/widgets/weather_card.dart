import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/resource_bloc.dart';
import 'package:wallet_unsaac/core/widgets/service_card.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/weather_bloc.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ServiceCard<Weather>(
      title: 'Clima en ${ApiConfig.cityName}',
      icon: Icons.wb_sunny_outlined,
      keyPrefix: 'weather',
      idleMessage: 'Consulta la temperatura actual cuando la necesites.',
      idleButton: 'Consultar clima',
      readyBuilder: (context, weather) => _WeatherContent(weather: weather),
    );
  }
}

IconData _iconFor(int code) => switch (code) {
  0 || 1 => Icons.wb_sunny_outlined,
  2 || 3 => Icons.cloud_outlined,
  45 || 48 => Icons.blur_on_rounded,
  51 ||
  53 ||
  55 ||
  56 ||
  57 ||
  61 ||
  63 ||
  65 ||
  66 ||
  67 ||
  80 ||
  81 ||
  82 => Icons.water_drop_outlined,
  71 || 73 || 75 || 77 || 85 || 86 => Icons.ac_unit_rounded,
  95 || 96 || 99 => Icons.thunderstorm_outlined,
  _ => Icons.help_outline_rounded,
};

class _WeatherContent extends StatelessWidget {
  const _WeatherContent({required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _iconFor(weather.weatherCode),
              size: 44,
              color: scheme.primary,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weather.temperatureC.toStringAsFixed(1)} °C',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(weather.condition),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            InfoChip(
              icon: Icons.air_rounded,
              label: '${weather.windKmh.round()} km/h',
            ),
            InfoChip(
              icon: Icons.schedule_rounded,
              label: 'Dato de las ${formatHourMinute(weather.observedAt)}',
            ),
            if (weather.isStale)
              const InfoChip(
                icon: Icons.history_rounded,
                label: 'Desactualizado',
                warning: true,
              ),
          ],
        ),
        if (weather.isStale) ...[
          const SizedBox(height: 8),
          Text(
            'No se pudo actualizar. Se muestra el último dato guardado.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('weather_stale_retry'),
            onPressed: () =>
                context.read<WeatherBloc>().add(const ResourceRetryRequested()),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Datos: Open-Meteo.com',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
