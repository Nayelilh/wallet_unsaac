# Revisión de seguridad (Sesión 9)

## Secretos
- Herramienta: gitleaks (versión pendiente de registrar). Comando: `gitleaks detect --source . --redact --verbose`.
- Resultado: pendiente de ejecutar el escaneo del historial.
- Falsos positivos: pendiente de revisar los resultados. `lib/firebase_options.dart` contiene marcadores `REEMPLAZAR_...`; son valores de ejemplo, no credenciales reales.

## Reglas de Firestore
- Pruebas automáticas con el emulador: `rules_test/`.
- Resultado: 23 pruebas aprobadas y 0 fallidas.
- Hallazgo H1: corregido. `users/{uid}` valida que el documento contenga únicamente `displayName`, que sea texto y que tenga entre 1 y 120 caracteres.

## Compilación ofuscada
Comando indicado:

```powershell
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Pendiente de ejecutar. Conserva `build/symbols` de forma segura y fuera del repositorio; se necesita para interpretar los reportes de fallos de la versión ofuscada.

## Rendimiento con DevTools
- Medición antes: pendiente de ejecutar `flutter run --profile` y grabar en DevTools → Performance.
- Cambio aplicado tras el benchmark: cálculo en isolate para resúmenes de 10 000 movimientos o más; cálculo directo para resúmenes menores.
- Captura y duración máxima de cuadro: pendientes.

## Benchmark del cálculo del panel
- 1 000 movimientos: directo 50.89 ms; `compute` 55.29 ms. Se conserva el cálculo directo.
- 10 000 movimientos: directo 505.68 ms; `compute` 483.69 ms. `compute` fue 21.99 ms más rápido en esta medición.
- Decisión: usar `compute` desde 10 000 movimientos; con 1 000, el isolate fue más lento. Estos tiempos vienen de `flutter test`; falta contrastarlos con la captura de DevTools en modo profile.
