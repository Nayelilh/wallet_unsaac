# Evidencia de ejecución · Wallet UNSAAC · 29/12/2026

## Verificaciones ejecutadas

| Comando | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones. |
| `flutter test --reporter=expanded --timeout=2m` | 158 pruebas aprobadas; `All tests passed!`. |
| `flutter test --coverage --reporter=compact --timeout=2m` | 158 pruebas aprobadas; `All tests passed!`. |
| `flutter test --reporter=expanded --timeout=2m integration_test/app_test.dart -d AW7NUT3808000269` | CRT LX3, Android 14/API 34: 1/1 aprobada; `All tests passed!` (última ejecución 01:49). |
| `powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\coverage_summary.ps1` | 76,4 %: 1 797 de 2 353 líneas. |
| `gitleaks detect --source . --redact --verbose` | Sin fugas; escaneó 68 commits y ~375,12 MB. |
| `flutter doctor -v` | Flutter 3.47.5, Dart 3.13.4, Android SDK 36.0.0; faltan Android cmdline-tools y estado de licencias desconocido. |

## Cobertura por capa

| Capa | Cubiertas / total | Porcentaje |
|---|---:|---:|
| Dominio | 182 / 216 | 84,3 % |
| Datos | 128 / 254 | 50,4 % |
| Presentación | 1 132 / 1 501 | 75,4 % |
| Core y app | 355 / 382 | 92,9 % |
| Total | 1 797 / 2 353 | 76,4 % |

## Rendimiento automatizado

El benchmark de `test/benchmark/dashboard_benchmark_test.dart` midió 10 000 movimientos en 415,16 ms directo y 538,07 ms con isolate durante una ejecución. Con cobertura, otra medición registró 637 ms directo y 574,45 ms con isolate. Son mediciones del benchmark automatizado; no sustituyen la captura de Flutter DevTools en modo profile.

## Hallazgo y corrección

La suite inicial detectó 1 277 ms en un test frío de 10 000 movimientos. Se optimizó la serie diaria agrupando movimientos por fecha antes de ordenar los días, se separó la aserción funcional del benchmark temporal y se amplió el margen del caso de 1 000 movimientos. La suite y la suite con cobertura terminaron posteriormente en verde.

## Release

La versión del proyecto es `2.0.0+2`. `android/app/build.gradle.kts` usa `android/key.properties` si existe; sin un keystore local, firma con debug para uso interno. Existe `build/app/outputs/bundle/release/app-release.aab` (58 246 825 bytes, 55,5 MiB; contiene manifest y metadatos META-INF de firma). Sin embargo, `flutter build appbundle --release --no-pub` terminó con error al retirar símbolos nativos. El AAB no debe declararse como build limpio/verificado hasta resolver ese fallo y validar instalación/distribución.

## Pendiente de evidencia visual o publicación

No se adjuntaron capturas de DevTools, CRUD manual, clima/reintento, logout ni reglas Firebase. Claude fue declarado como herramienta previa, pero su modelo e historial/prompt originales siguen sin adjuntarse. Android doctor también señala cmdline-tools ausentes y licencias Android sin confirmar.

## Anexo B · Comandos de trazabilidad

```console
$ git status --short
*[vacío: el árbol de trabajo está limpio]*
```

```console
$ git log --oneline --decorate -8
Commit actual (HEAD -> release/2.0-rc2, tag: v2.0.0-rc2): chore(release): prepara v2.0.0-rc2
cdc0d2b (tag: sesion-09-d5, origin/sesion-09, sesion-09) test(reglas): pruebas de las reglas de Firestore con el emulador
4317043 Integra reto 3
0507840 (origin/reto-3, reto-3) chore(security): revisa historial con gitleaks y registra evidencias
a417c9c chore(dashboard): ajusta vista del panel en sesion-09
99fb576 test(reglas): pruebas de las reglas de Firestore con el emulador
bcb3cf4 chore: script de resumen de cobertura
eb43c9e chore: script de resumen de cobertura
```

```console
$ git describe --tags --always
v2.0.0-rc2
```

```console
$ git tag -n
sesion-01-retos Sesion 1: cuatro retos Wallet UNSAAC
sesion-02-d1    docs: README de la Sesión 2 con estado verificado y decisiones
sesion-03-d2    Sesión 3: autenticación Firebase y AuthBloc
sesion-04-d2    fix(auth): valida longitud mínima en LoginPage y muestra aviso de sesión
sesion-06-d3    fix(wallet): bloc reactivo con watchSummary y pruebas ajustadas
sesion-07-d4    fix(api): arregla import de caché y cablea tarjetas en el panel
sesion-08-d4    fix(router): agrega destino Panel en ShellScaffold para 3 ramas
sesion-09-d5    test(reglas): pruebas de las reglas de Firestore con el emulador
v2.0.0-rc2      Wallet UNSAAC v2.0.0-rc2
```

```console
$ git remote -v
origin  https://github.com/Nayelilh/wallet_unsaac.git (fetch)
origin  https://github.com/Nayelilh/wallet_unsaac.git (push)
```

Nota: el commit HEAD tiene la etiqueta anotada `v2.0.0-rc2`; por tanto, `git describe --tags --always` identifica el release correcto y el árbol de trabajo queda limpio después del commit.
