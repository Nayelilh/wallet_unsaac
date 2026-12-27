/// Motivos de fallo al consultar un servicio externo.
enum ApiFailureReason {
  network(
    'No hay conexión con el servicio. Revisa tu red e inténtalo de nuevo.',
  ),
  timeout('El servicio tardó demasiado en responder.'),
  unauthorized('La clave del servicio no es válida o fue revocada.'),
  forbidden(
    'La clave no tiene permiso o la cuenta del servicio no está activa.',
  ),
  notFound('El servicio no encontró lo solicitado.'),
  rateLimited(
    'Se alcanzó el límite de consultas del servicio. Espera un momento.',
  ),
  server('El servicio tuvo un problema. Inténtalo más tarde.'),
  invalidResponse('El servicio respondió con datos que no se pueden leer.'),
  unexpected('Ocurrió un error inesperado al consultar el servicio.');

  const ApiFailureReason(this.message);

  final String message;

  /// Solo estos fallos se reintentan automáticamente (una vez).
  bool get isTransient => this == network || this == timeout || this == server;
}

class ApiException implements Exception {
  const ApiException(this.reason, {this.statusCode, this.detail});

  final ApiFailureReason reason;
  final int? statusCode;

  /// Detalle que devuelve el servicio (por ejemplo `invalid-key`).
  final String? detail;

  String get message => switch (detail) {
    'invalid-key' => 'La clave del servicio no es válida.',
    'inactive-account' => 'La cuenta del servicio no está activa.',
    'quota-reached' => 'Se agotó la cuota de consultas de la clave.',
    _ => reason.message,
  };

  @override
  String toString() =>
      'ApiException($reason, status: $statusCode, detail: $detail)';
}
