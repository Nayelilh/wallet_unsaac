# Wallet UNSAAC — Sesión 2: flujo BLoC de movimientos (entregable D1)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)**, Escuela Profesional de Ingeniería Informática y de Sistemas,
UNSAAC. Autora: **Nayeli Constantina Labra Huaita** (código 195048).

Sobre el proyecto de la Sesión 1 (tema persistente, saldo privado, color
semilla y Firebase), la Sesión 2 agrega un **`MovementsBloc`** con eventos y
estados sellados, un repositorio con alta, baja, edición y limpieza, una
pantalla sin lógica de negocio y pruebas con `bloc_test`. Los datos siguen
siendo de demostración en memoria; Firestore llega en la Sesión 5.

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | <pega aquí tu versión de Flutter y Dart> |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 52 pruebas aprobadas |
| Plataforma | Android (emulador) |

> **Punto de partida y pruebas retiradas.** El proyecto partió de **17
> pruebas** (Sesión 1). Se retiraron las 3 pruebas del antiguo `BalanceCubit`
> porque el `MovementsBloc` asumió su responsabilidad (carga, error y
> reintento), y se agregaron las pruebas del bloc, de los estados y de los
> cuatro retos.

## Puesta en marcha

```bash
git clone https://github.com/Nayelilh/wallet_unsaac.git
cd wallet_unsaac
flutter pub get
flutter analyze
flutter test
flutter run
```

La app abre con saldo `S/ 1,274.60` y siete movimientos. **Ingreso** y
**Egreso** registran un movimiento de demostración, la papelera elimina, el
lápiz edita (Reto 1), el selector **Todos / Ingresos / Egresos** filtra
(Reto 4) y el menú ⋮ → **Vaciar historial** borra todo tras confirmar.

Modos de demostración de errores (no necesitan red ni Firebase):

```bash
flutter run --dart-define=SIMULAR_ERROR=lento   # alta con 2 s de latencia
flutter run --dart-define=SIMULAR_ERROR=alta    # la primera escritura falla
flutter run --dart-define=SIMULAR_ERROR=carga   # la primera carga falla
```

## Configurar Firebase

El repositorio **no contiene credenciales**: `lib/firebase_options.dart` es
una plantilla con marcadores `REEMPLAZAR_...`, y con ella la app arranca en
modo local. Para conectarla a un proyecto propio:

1. Crear un proyecto en <https://console.firebase.google.com/>.
2. Instalar las herramientas y autenticarse:

   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```

3. Generar la configuración:

   ```bash
   flutterfire configure
   ```

4. Si FlutterFire modifica archivos de Gradle para usar `google-services.json`,
   revertirlos con `git restore android/`, porque ese JSON está excluido del
   repositorio.
5. **No versionar las credenciales.** Para que Git ignore el archivo local con
   claves reales sin borrar la plantilla publicada:

   ```bash
   git update-index --skip-worktree lib/firebase_options.dart
   ```

`.gitignore` excluye `google-services.json`, `GoogleService-Info.plist`,
`key.properties`, `*.jks`, `*.keystore` y `serviceAccountKey.json`.

## Estructura y regla de dependencia

```text
lib/
├── main.dart, app.dart     # arranque y composición de providers
├── core/                   # tema, configuración de Firebase, utilidades
└── features/wallet/
    ├── domain/             # Movement, WalletSummary, WalletRepository
    ├── data/repositories/  # InMemoryWalletRepository, FlakyWalletRepository
    └── presentation/
        ├── blocs/movements/  # eventos, estados, filtro y bloc
        ├── state/            # PrivacyCubit
        ├── pages/            # wallet_home_page
        └── widgets/          # balance_card, movement_tile, ...
```

**Regla de dependencia:** `presentation → domain ← data`. El dominio no
importa Flutter ni Firebase. El bloc depende del contrato `WalletRepository`,
no de la implementación en memoria.

## Flujo BLoC de movimientos

| Eventos (`sealed MovementsEvent`) | Qué pide |
|---|---|
| `MovementsStarted` | Carga inicial y botón Reintentar. |
| `MovementAdded` | Registrar un movimiento. |
| `MovementRemoved` | Eliminar un movimiento. |
| `MovementsCleared` | Vaciar el historial. |
| `MovementUpdated` | Reemplazar un movimiento editado (Reto 1). |
| `MovementsFilterChanged` | Cambiar el filtro por tipo (Reto 4). |

| Estados (`sealed MovementsState`) | Vista |
|---|---|
| `MovementsInitial` / `MovementsLoading` | Indicador de progreso. |
| `MovementsReady(summary, isSaving, filter)` | Saldo, acciones y lista. |
| `MovementsFailure(message, summary)` | Sin `summary`: vista de error. Con `summary`: lista + SnackBar. |

Decisiones de diseño:

1. **Eventos en lugar de métodos de un Cubit:** cada intención queda nombrada
   y se prueba por separado.
2. **El repositorio devuelve el resumen actualizado:** el bloc no hace una
   segunda lectura ni calcula totales; el saldo sale del dominio.
3. **Solo la carga inicial emite `Loading`:** en alta, baja y edición la lista
   ya está visible y un indicador de pantalla completa la ocultaría.
4. **Igualdad por valor (`Equatable`):** el bloc no emite estados idénticos.
5. **`emit.isDone` antes y después de cada `await`:** evita un `StateError` si
   el bloc se cierra mientras espera.

## Retos

| Reto | Rama | Qué se implementó |
|---|---|---|
| 1. Edición | `reto-1` | `copyWith` sin `id`, `MovementUpdated`, `updateMovement` y formulario con validación. |
| 2. Guardado visible | `reto-2` | `isSaving` en `MovementsReady` y «Guardando…» con barra de progreso. |
| 3. Error visible | `reto-3` | `MovementsFailure` con el último resumen, `BlocListener` con `listenWhen` y SnackBar con «Reintentar». |
| 4. Filtro | `reto-4` | `MovementFilter`, `BlocSelector` y `buildWhen` para no reconstruir la tarjeta de saldo. |

> **Nota sobre el historial.** La implementación de la edición (Reto 1) se
> desarrolló junto con el Reto 2 y quedó integrada en el commit `0b79760`. La
> rama `reto-1` contiene las pruebas del formulario de edición (validación,
> coma decimal y cancelación).

## Pruebas

`flutter test` ejecuta **52 pruebas**: bloc (carga, alta, baja, limpieza,
errores y supresión de emisiones), igualdad por valor, y las de cada reto
(edición, `isSaving`, error con reintento y filtro). Las tres obligatorias de
D1 son: *inicia en `MovementsInitial`*, *emite el resumen con el movimiento
nuevo al agregar* y *emite el resumen sin el movimiento al eliminar*.

## Historial y ramas

- `main`: versión entregada. `sesion-02`: trabajo de la sesión.
- `reto-1` … `reto-4`: una rama por reto, integradas con `--no-ff`.
- Etiquetas: `sesion-01-retos` y `sesion-02-d1` (este entregable).

## Uso de IA

<Escribe aquí, con tus palabras y con honestidad: qué herramienta usaste, para
qué (código, pruebas, explicaciones, diagnóstico de errores de Git) y qué
revisaste y ejecutaste tú. Termina diciendo que puedes explicar cada archivo.>

## Referencias

- Angelov, F. (2026). *bloc_test* [Software]. https://pub.dev/packages/bloc_test
- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Collantes Valer, Y. (2026). *Guía de aplicación — Sesión 2: Primer flujo BLoC y pruebas unitarias* [Material de curso]. UNSAAC.
- Google. (2026). *Testing Flutter apps*. https://docs.flutter.dev/testing/overview

---

# Sesión 4: navegación protegida con GoRouter (D2)

La navegación imperativa (`Navigator` + `AuthGate`) se reemplazó por una tabla
de rutas declarativa con **go_router**. `AuthBloc` sigue siendo la fuente de
verdad; el enrutador solo consume su estado.

## Tabla de rutas

| Ruta | Nombre | Pantalla | Acceso |
|---|---|---|---|
| `/splash` | `splash` | SplashPage | Transitoria |
| `/login` | `login` | LoginPage | Pública |
| `/register` | `register` | RegisterPage | Pública |
| `/home` | `home` | WalletHomePage (rama 0 del shell) | Privada |
| `/profile` | `profile` | ProfilePage (rama 1 del shell) | Privada |
| `/movement/:id` | `movementDetail` | MovementDetailPage | Privada |
| cualquier otra | — | RouteErrorPage (`errorBuilder`) | — |

## Matriz de accesos

| Estado | `/login` | `/register` | `/home` | `/profile` | `/movement/tx-001` | Ruta inválida |
|---|---|---|---|---|---|---|
| Sin sesión | Permitido | Permitido | Redirige a login | Redirige a login | Redirige a login | Redirige a login |
| Con sesión | Redirige a home | Redirige a home | Permitido | Permitido | Permitido | Error |

El guardián (`redirect`) traduce el estado: `AuthInitial` → `/splash`;
`AuthLoading` → conserva la ruta (no desmonta formularios);
`Authenticated` → `/home` si está en login, registro o splash;
`Unauthenticated`/`AuthError` → `/login` si la ruta es privada.

## refreshListenable

`redirect` solo se evalúa al navegar. `GoRouterRefreshStream` convierte el
`Stream` de `AuthBloc` en un `Listenable` y notifica en cada emisión, de modo
que el guardián se reevalúa cuando la sesión cambia (login, logout, sesión
restaurada). Cancela la suscripción en `dispose`.

## go, push y pop

- `go` reemplaza la ubicación (secciones).
- `push` apila una pantalla (registro, detalle).
- `pop` vuelve atrás.

## Pruebas de navegación (`test/navigation_test.dart`)

1. Sin sesión, `/home` redirige a `/login`.
2. Con sesión, `/login` redirige a `/home`.
3. Cerrar sesión desde el perfil vuelve al login.
4. `/movement/tx-001` muestra el detalle con el id.
5. Una ruta inexistente muestra la página de error.
## Sesión 7: APIs REST

- **Clima:** [Open-Meteo](https://open-meteo.com/en/docs), sin clave.
- **Tipo de cambio (Reto 1):** [ExchangeRate-API](https://www.exchangerate-api.com/), acceso abierto con atribución.
- **Servicio con clave (Reto 3):** variante autenticada del mismo servicio.

Variables (`--dart-define`): `OPEN_METEO_BASE_URL`, `EXCHANGE_BASE_URL`,
`EXCHANGE_API_KEY`. La clave nunca se guarda en el repositorio ni en la caché.

Errores: network y timeout (reintento automático una vez), server (una vez),
401, 403, 404, JSON inválido (sin reintento). Servicio apagado: ejecutar con
`--dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example`.
