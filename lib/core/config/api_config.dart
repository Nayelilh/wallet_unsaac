/// Configuración de los servicios externos. Los valores se cambian al
/// compilar con `--dart-define`; las claves nunca se escriben en el código.
abstract final class ApiConfig {
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );
  static const String exchangeBaseUrl = String.fromEnvironment(
    'EXCHANGE_BASE_URL',
    defaultValue: 'https://open.er-api.com',
  );
  static const String exchangeAuthBaseUrl = String.fromEnvironment(
    'EXCHANGE_AUTH_BASE_URL',
    defaultValue: 'https://v6.exchangerate-api.com',
  );
  static const String exchangeApiKey = String.fromEnvironment(
    'EXCHANGE_API_KEY',
  );

  static const String cityName = 'Cusco';
  static const double cuscoLatitude = -13.5319;
  static const double cuscoLongitude = -71.9675;
}
