import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';

void main() {
  group('Mensajes de error de los servicios', () {
    test('todos los motivos tienen mensaje y no se repiten', () {
      final messages = ApiFailureReason.values.map((r) => r.message).toList();

      expect(messages.every((m) => m.trim().isNotEmpty), isTrue);
      expect(messages.toSet().length, messages.length);
    });

    test('el motivo de red conserva su mensaje', () {
      expect(
        ApiFailureReason.network.message,
        'No hay conexión con el servicio. Revisa tu red e inténtalo de nuevo.',
      );
      expect(
        const ApiException(ApiFailureReason.network).message,
        ApiFailureReason.network.message,
      );
    });

    test('solo red, tiempo agotado y servidor son transitorios', () {
      final transient = {
        for (final reason in ApiFailureReason.values)
          if (reason.isTransient) reason,
      };

      expect(transient, {
        ApiFailureReason.network,
        ApiFailureReason.timeout,
        ApiFailureReason.server,
      });
    });

    test('el detalle del servicio da un mensaje específico', () {
      expect(
        const ApiException(
          ApiFailureReason.forbidden,
          detail: 'invalid-key',
        ).message,
        'La clave del servicio no es válida.',
      );
      expect(
        const ApiException(
          ApiFailureReason.forbidden,
          detail: 'quota-reached',
        ).message,
        'Se agotó la cuota de consultas de la clave.',
      );
    });
  });
}
