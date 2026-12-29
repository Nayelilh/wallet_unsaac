# Wallet UNSAAC â€” SesiÃ³n 2: flujo BLoC de movimientos (entregable D1)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)**, Escuela Profesional de IngenierÃ­a InformÃ¡tica y de Sistemas,
UNSAAC. Autora: **Nayeli Constantina Labra Huaita** (cÃ³digo 195048).

Sobre el proyecto de la SesiÃ³n 1 (tema persistente, saldo privado, color
semilla y Firebase), la SesiÃ³n 2 agrega un **`MovementsBloc`** con eventos y
estados sellados, un repositorio con alta, baja, ediciÃ³n y limpieza, una
pantalla sin lÃ³gica de negocio y pruebas con `bloc_test`. Los datos siguen
siendo de demostraciÃ³n en memoria; Firestore llega en la SesiÃ³n 5.

## Estado verificado

| VerificaciÃ³n | Resultado |
|---|---|
| `flutter --version` | <pega aquÃ­ tu versiÃ³n de Flutter y Dart> |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 52 pruebas aprobadas |
| Plataforma | Android (emulador) |

> **Punto de partida y pruebas retiradas.** El proyecto partiÃ³ de **17
> pruebas** (SesiÃ³n 1). Se retiraron las 3 pruebas del antiguo `BalanceCubit`
> porque el `MovementsBloc` asumiÃ³ su responsabilidad (carga, error y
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
**Egreso** registran un movimiento de demostraciÃ³n, la papelera elimina, el
lÃ¡piz edita (Reto 1), el selector **Todos / Ingresos / Egresos** filtra
(Reto 4) y el menÃº â‹® â†’ **Vaciar historial** borra todo tras confirmar.

Modos de demostraciÃ³n de errores (no necesitan red ni Firebase):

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

3. Generar la configuraciÃ³n:

   ```bash
   flutterfire configure
   ```

4. Si FlutterFire modifica archivos de Gradle para usar `google-services.json`,
   revertirlos con `git restore android/`, porque ese JSON estÃ¡ excluido del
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
â”œâ”€â”€ main.dart, app.dart     # arranque y composiciÃ³n de providers
â”œâ”€â”€ core/                   # tema, configuraciÃ³n de Firebase, utilidades
â””â”€â”€ features/wallet/
    â”œâ”€â”€ domain/             # Movement, WalletSummary, WalletRepository
    â”œâ”€â”€ data/repositories/  # InMemoryWalletRepository, FlakyWalletRepository
    â””â”€â”€ presentation/
        â”œâ”€â”€ blocs/movements/  # eventos, estados, filtro y bloc
        â”œâ”€â”€ state/            # PrivacyCubit
        â”œâ”€â”€ pages/            # wallet_home_page
        â””â”€â”€ widgets/          # balance_card, movement_tile, ...
```

**Regla de dependencia:** `presentation â†’ domain â† data`. El dominio no
importa Flutter ni Firebase. El bloc depende del contrato `WalletRepository`,
no de la implementaciÃ³n en memoria.

## Flujo BLoC de movimientos

| Eventos (`sealed MovementsEvent`) | QuÃ© pide |
|---|---|
| `MovementsStarted` | Carga inicial y botÃ³n Reintentar. |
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

Decisiones de diseÃ±o:

1. **Eventos en lugar de mÃ©todos de un Cubit:** cada intenciÃ³n queda nombrada
   y se prueba por separado.
2. **El repositorio devuelve el resumen actualizado:** el bloc no hace una
   segunda lectura ni calcula totales; el saldo sale del dominio.
3. **Solo la carga inicial emite `Loading`:** en alta, baja y ediciÃ³n la lista
   ya estÃ¡ visible y un indicador de pantalla completa la ocultarÃ­a.
4. **Igualdad por valor (`Equatable`):** el bloc no emite estados idÃ©nticos.
5. **`emit.isDone` antes y despuÃ©s de cada `await`:** evita un `StateError` si
   el bloc se cierra mientras espera.

## Retos

| Reto | Rama | QuÃ© se implementÃ³ |
|---|---|---|
| 1. EdiciÃ³n | `reto-1` | `copyWith` sin `id`, `MovementUpdated`, `updateMovement` y formulario con validaciÃ³n. |
| 2. Guardado visible | `reto-2` | `isSaving` en `MovementsReady` y Â«Guardandoâ€¦Â» con barra de progreso. |
| 3. Error visible | `reto-3` | `MovementsFailure` con el Ãºltimo resumen, `BlocListener` con `listenWhen` y SnackBar con Â«ReintentarÂ». |
| 4. Filtro | `reto-4` | `MovementFilter`, `BlocSelector` y `buildWhen` para no reconstruir la tarjeta de saldo. |

> **Nota sobre el historial.** La implementaciÃ³n de la ediciÃ³n (Reto 1) se
> desarrollÃ³ junto con el Reto 2 y quedÃ³ integrada en el commit `0b79760`. La
> rama `reto-1` contiene las pruebas del formulario de ediciÃ³n (validaciÃ³n,
> coma decimal y cancelaciÃ³n).

## Pruebas

`flutter test` ejecuta **52 pruebas**: bloc (carga, alta, baja, limpieza,
errores y supresiÃ³n de emisiones), igualdad por valor, y las de cada reto
(ediciÃ³n, `isSaving`, error con reintento y filtro). Las tres obligatorias de
D1 son: *inicia en `MovementsInitial`*, *emite el resumen con el movimiento
nuevo al agregar* y *emite el resumen sin el movimiento al eliminar*.

## Historial y ramas

- `main`: versiÃ³n entregada. `sesion-02`: trabajo de la sesiÃ³n.
- `reto-1` â€¦ `reto-4`: una rama por reto, integradas con `--no-ff`.
- Etiquetas: `sesion-01-retos` y `sesion-02-d1` (este entregable).

## Uso de IA

<Escribe aquÃ­, con tus palabras y con honestidad: quÃ© herramienta usaste, para
quÃ© (cÃ³digo, pruebas, explicaciones, diagnÃ³stico de errores de Git) y quÃ©
revisaste y ejecutaste tÃº. Termina diciendo que puedes explicar cada archivo.>

## Referencias

- Angelov, F. (2026). *bloc_test* [Software]. https://pub.dev/packages/bloc_test
- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Collantes Valer, Y. (2026). *GuÃ­a de aplicaciÃ³n â€” SesiÃ³n 2: Primer flujo BLoC y pruebas unitarias* [Material de curso]. UNSAAC.
- Google. (2026). *Testing Flutter apps*. https://docs.flutter.dev/testing/overview

---

# SesiÃ³n 4: navegaciÃ³n protegida con GoRouter (D2)

La navegaciÃ³n imperativa (`Navigator` + `AuthGate`) se reemplazÃ³ por una tabla
de rutas declarativa con **go_router**. `AuthBloc` sigue siendo la fuente de
verdad; el enrutador solo consume su estado.

## Tabla de rutas

| Ruta | Nombre | Pantalla | Acceso |
|---|---|---|---|
| `/splash` | `splash` | SplashPage | Transitoria |
| `/login` | `login` | LoginPage | PÃºblica |
| `/register` | `register` | RegisterPage | PÃºblica |
| `/home` | `home` | WalletHomePage (rama 0 del shell) | Privada |
| `/profile` | `profile` | ProfilePage (rama 1 del shell) | Privada |
| `/movement/:id` | `movementDetail` | MovementDetailPage | Privada |
| cualquier otra | â€” | RouteErrorPage (`errorBuilder`) | â€” |

## Matriz de accesos

| Estado | `/login` | `/register` | `/home` | `/profile` | `/movement/tx-001` | Ruta invÃ¡lida |
|---|---|---|---|---|---|---|
| Sin sesiÃ³n | Permitido | Permitido | Redirige a login | Redirige a login | Redirige a login | Redirige a login |
| Con sesiÃ³n | Redirige a home | Redirige a home | Permitido | Permitido | Permitido | Error |

El guardiÃ¡n (`redirect`) traduce el estado: `AuthInitial` â†’ `/splash`;
`AuthLoading` â†’ conserva la ruta (no desmonta formularios);
`Authenticated` â†’ `/home` si estÃ¡ en login, registro o splash;
`Unauthenticated`/`AuthError` â†’ `/login` si la ruta es privada.

## refreshListenable

`redirect` solo se evalÃºa al navegar. `GoRouterRefreshStream` convierte el
`Stream` de `AuthBloc` en un `Listenable` y notifica en cada emisiÃ³n, de modo
que el guardiÃ¡n se reevalÃºa cuando la sesiÃ³n cambia (login, logout, sesiÃ³n
restaurada). Cancela la suscripciÃ³n en `dispose`.

## go, push y pop

- `go` reemplaza la ubicaciÃ³n (secciones).
- `push` apila una pantalla (registro, detalle).
- `pop` vuelve atrÃ¡s.

## Pruebas de navegaciÃ³n (`test/navigation_test.dart`)

1. Sin sesiÃ³n, `/home` redirige a `/login`.
2. Con sesiÃ³n, `/login` redirige a `/home`.
3. Cerrar sesiÃ³n desde el perfil vuelve al login.
4. `/movement/tx-001` muestra el detalle con el id.
5. Una ruta inexistente muestra la pÃ¡gina de error.
## SesiÃ³n 7: APIs REST

- **Clima:** [Open-Meteo](https://open-meteo.com/en/docs), sin clave.
- **Tipo de cambio (Reto 1):** [ExchangeRate-API](https://www.exchangerate-api.com/), acceso abierto con atribuciÃ³n.
- **Servicio con clave (Reto 3):** variante autenticada del mismo servicio.

Variables (`--dart-define`): `OPEN_METEO_BASE_URL`, `EXCHANGE_BASE_URL`,
`EXCHANGE_API_KEY`. La clave nunca se guarda en el repositorio ni en la cachÃ©.

Errores: network y timeout (reintento automÃ¡tico una vez), server (una vez),
401, 403, 404, JSON invÃ¡lido (sin reintento). Servicio apagado: ejecutar con
`--dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example`.

## Sesión 8: panel y gráficas (D4 y E3)

- **Cálculo:** `DashboardCalculator` (dominio, sin widgets, `fl_chart` ni Firestore) calcula totales, categorías, serie mensual, saldo acumulado por día (Reto 1) y variación porcentual de egresos frente al mes anterior (Reto 2), respetando filtros y excluyendo elementos en papelera.
- **Panel:** tercera pestaña (`/dashboard`) conectada al mismo `MovementsBloc` de la billetera, con filtros por tipo y rango de fechas, indicadores, gráfico circular por categoría, barras mensuales, línea de saldo acumulado, tarjeta de comparación y exportación CSV (Reto 3).
- **Validación:** `flutter analyze` y `flutter test --concurrency=1 --timeout=60s`.

## Sesión 9: pruebas, rendimiento y seguridad (D5)

- **Pruebas:** unitarias y de bloc con `mocktail`, de widget, integración en
  `integration_test/app_test.dart` y reglas de Firestore en `rules_test/`.
  Ejecutar con `flutter test --concurrency=1`.
- **Cobertura:** `flutter test --coverage` y `tool/coverage_summary.ps1`.
- **Reglas con el emulador:** requiere Node 18+, Java 11+ y Firebase CLI.
  `firebase emulators:exec --only firestore --project demo-wallet-unsaac
  --config firebase.emulator.json "npm test --prefix rules_test"`.
- **Secretos:** `gitleaks detect --source . --redact`. Detalle en
  `docs/seguridad.md`.
- **Rendimiento:** `flutter run --profile`; registrar la medición en DevTools
  Performance y documentar la decisión en `docs/seguridad.md`.
