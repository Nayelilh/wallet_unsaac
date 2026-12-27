import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/resource_bloc.dart';

String formatHourMinute(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String formatDay(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Tarjeta de un servicio externo: título, y según el estado del
/// [ResourceBloc], botón de consulta, progreso, error con «Reintentar» o
/// el contenido que dibuja [readyBuilder].
class ServiceCard<T> extends StatelessWidget {
  const ServiceCard({
    super.key,
    required this.title,
    required this.icon,
    required this.keyPrefix,
    required this.idleMessage,
    required this.idleButton,
    required this.readyBuilder,
  });

  final String title;
  final IconData icon;
  final String keyPrefix;
  final String idleMessage;
  final String idleButton;
  final Widget Function(BuildContext context, T data) readyBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: Key('${keyPrefix}_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<ResourceBloc<T>, ResourceState<T>>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        icon,
                        size: 20,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (state is ResourceReady<T>)
                      IconButton(
                        key: Key('${keyPrefix}_refresh'),
                        tooltip: 'Actualizar',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () => context.read<ResourceBloc<T>>().add(
                          const ResourceRequested(),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                switch (state) {
                  ResourceInitial<T>() => _idle(context),
                  ResourceLoading<T>() => _loading(),
                  ResourceFailure<T>(:final reason, :final message) => _failure(
                    context,
                    reason,
                    message,
                  ),
                  ResourceReady<T>(:final data) => readyBuilder(context, data),
                },
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _idle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(idleMessage, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          key: Key('${keyPrefix}_request'),
          onPressed: () =>
              context.read<ResourceBloc<T>>().add(const ResourceRequested()),
          icon: const Icon(Icons.cloud_download_outlined),
          label: Text(idleButton),
        ),
      ],
    );
  }

  Widget _loading() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(),
        SizedBox(height: 8),
        Text('Consultando…'),
      ],
    );
  }

  Widget _failure(
    BuildContext context,
    ApiFailureReason reason,
    String message,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final icon = switch (reason) {
      ApiFailureReason.network ||
      ApiFailureReason.timeout => Icons.wifi_off_rounded,
      ApiFailureReason.unauthorized ||
      ApiFailureReason.forbidden => Icons.lock_outline_rounded,
      _ => Icons.cloud_off_rounded,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.error),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: Key('${keyPrefix}_retry'),
          onPressed: () => context.read<ResourceBloc<T>>().add(
            const ResourceRetryRequested(),
          ),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}

/// Dato corto con ícono (viento, hora, «Desactualizado»…).
class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.icon,
    required this.label,
    this.warning = false,
  });

  final IconData icon;
  final String label;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(
        icon,
        size: 16,
        color: warning ? scheme.onErrorContainer : scheme.onSurfaceVariant,
      ),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: warning ? scheme.errorContainer : null,
    );
  }
}
