import 'package:equatable/equatable.dart';

/// Clima actual. [isStale] indica que viene de la caché porque la red falló.
class Weather extends Equatable {
  const Weather({
    required this.temperatureC,
    required this.windKmh,
    required this.weatherCode,
    required this.observedAt,
    this.isStale = false,
  });

  final double temperatureC;
  final double windKmh;
  final int weatherCode;
  final DateTime observedAt;
  final bool isStale;

  /// Códigos WMO que devuelve Open-Meteo, traducidos.
  String get condition => switch (weatherCode) {
    0 => 'Despejado',
    1 => 'Mayormente despejado',
    2 => 'Parcialmente nublado',
    3 => 'Nublado',
    45 || 48 => 'Niebla',
    51 || 53 || 55 || 56 || 57 => 'Llovizna',
    61 || 63 || 65 || 66 || 67 => 'Lluvia',
    71 || 73 || 75 || 77 || 85 || 86 => 'Nieve',
    80 || 81 || 82 => 'Chubascos',
    95 || 96 || 99 => 'Tormenta',
    _ => 'Condición desconocida',
  };

  Weather copyWith({bool? isStale}) => Weather(
    temperatureC: temperatureC,
    windKmh: windKmh,
    weatherCode: weatherCode,
    observedAt: observedAt,
    isStale: isStale ?? this.isStale,
  );

  @override
  List<Object?> get props => [
    temperatureC,
    windKmh,
    weatherCode,
    observedAt,
    isStale,
  ];
}
