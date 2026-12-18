# Wallet UNSAAC — Sesión 2 (taller + retos 1 a 4)

Proyecto guía de **Desarrollo de Software II (IF616BIN)** · UNSAAC · Semestre 2026-II.
Entregable **D1**.

## Estado verificado

| Comando | Resultado esperado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | Todas las pruebas aprobadas (14 nuevas de la sesión + las de la Sesión 1) |

> Completa aquí la salida real de tu máquina (versión de Flutter/Dart y número de pruebas).

## Requisitos

- Flutter 3.41.1 (verificación) / Dart 3.11.0
- flutter_bloc 9.1.1 · equatable 3.0.0 · bloc_test 10.0.0 (dev)

## Puesta en marcha

```bash
git clone <url-del-repositorio>
cd wallet-unsaac-apellido-nombre
flutter pub get
flutter analyze
flutter test
flutter run
```

## Configuración de Firebase

La app abre en **modo local** ("Firebase: no configurado") mientras `firebase_options.dart`
conserve los marcadores. Para configurarlo:

1. Crear un proyecto en la consola de Firebase.
2. Instalar las herramientas: `dart pub global activate flutterfire_cli`.
3. Ejecutar `flutterfire configure` y elegir la plataforma Android.
4. Se genera `lib/firebase_options.dart`. En el repositorio público se conserva solo la plantilla,
   **sin credenciales reales**.
5. `google-services.json`, `key.properties`, `*.jks`, `*.keystore` y `serviceAccountKey.json`
   están en `.gitignore` y **nunca** se versionan.

## Estructura y regla de dependencia

```
lib/
  core/                         # tema, formato
  features/wallet/
    domain/                     # entidades + contrato (no depende de nada)
    data/                       # implementación del repositorio
    presentation/
      blocs/movements/          # eventos, estados, bloc
      pages/  widgets/          # solo traducen estados a widgets
```

Regla: `presentation → domain ← data`. La presentación y el dominio no conocen la infraestructura.

## Flujo BLoC

| Evento | Carga útil | Estados emitidos |
|---|---|---|
| `MovementsStarted` | — | `Loading` → `Ready` / `Failure` |
| `MovementAdded` | `Movement` | `Ready` / `Failure` |
| `MovementRemoved` | `String id` | `Ready` / `Failure` |
| `MovementsCleared` | — | `Ready` / `Failure` |

Decisiones: estados exclusivos con jerarquía sellada; `Equatable` en entidades y estados;
alta y baja no emiten `Loading` (la lista sigue visible); el repositorio devuelve el resumen
actualizado; `removeMovement` es idempotente; el bloc captura `Exception`, no `Error`.

## Pruebas

| Archivo | Pruebas | Qué verifica |
|---|---|---|
| `movements_bloc_test.dart` | 9 | inicial, carga, alta, baja, supresión, limpieza, errores |
| `movements_state_test.dart` | 5 | igualdad de estados y eventos |

## Errores frecuentes

- `ProviderNotFoundException`: el provider está debajo del consumidor.
- La prueba espera `Loading` en alta/baja: esos manejadores no lo emiten.
- La pantalla no cambia: se usó `context.read` para pintar en vez de `BlocBuilder`.

## Fuentes

Bloc Library (bloclibrary.dev) · Flutter Team (docs.flutter.dev/testing) · Dart Team (class modifiers) ·
Angelov, F. (2025/2026) paquetes flutter_bloc, bloc_test y equatable.

## Retos

| Reto | Qué se agregó | Pruebas |
|---|---|---|
| 1. Edición | `Movement.copyWith` (sin `id`), `MovementUpdated`, `updateMovement`, diálogo de edición | `test/retos_bloc_test.dart` |
| 2. Guardado visible | `MovementsReady.isSaving` + `copyWith`; secuencia `[Ready(saving), Ready]` | idem |
| 3. Error visible y reintento | `BlocListener` + `SnackBar` con «Reintentar»; `MovementsFailure.previous`; `WalletApp(repository:)` | idem + `wallet_failure_widget_test.dart` |
| 4. Filtro por tipo | `MovementFilter`, `visibleMovements`, `MovementsFilterChanged`, `BlocSelector` | idem (3 pruebas obligatorias + 2) |

Decisiones: en un fallo de alta/baja se emite `Failure(previous: lastReady)` para que la lista no
desaparezca y `isSaving` no quede atascado; el filtro vive en el estado de presentación, no en
`WalletSummary`; `copyWith` de `Movement` no permite cambiar el `id`.
