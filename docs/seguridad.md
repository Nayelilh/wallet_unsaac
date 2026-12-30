# Revisión de seguridad y release · 29/12/2026

## Secretos y archivos locales

`android/key.properties` y los archivos `*.jks`, `*.keystore` y `*.p12` están excluidos en `.gitignore`. La plantilla `android/key.properties.example` contiene marcadores, sin credenciales. `android/app/google-services.json` también se excluye; `lib/firebase_options.dart` es configuración de cliente, no una credencial de cuenta de servicio.

Gitleaks se ejecutó con `gitleaks detect --source . --redact --verbose`: no encontró fugas en 68 commits ni en aproximadamente 375 MB revisados. Las claves públicas de cliente deben restringirse desde Firebase/Google Cloud.

## Firebase y Firestore

El proyecto usa Firebase Auth y Cloud Firestore. Las reglas limitan documentos bajo `users/{uid}` al usuario autenticado cuyo UID coincide con `{uid}` y validan campos del perfil y transacciones. No hay una regla catch-all de lectura/escritura. Falta repetir las pruebas de reglas del emulador y adjuntar su salida.

## Firma Android

`android/app/build.gradle.kts` usa el keystore indicado por `android/key.properties` cuando existe. Sin ese archivo, la variante release cae a firma debug y solo debe usarse para pruebas internas. `android/key.properties.example` documenta los campos sin valores reales. No se ha generado una clave privada de entrega ni se ha publicado en Google Play.

El proyecto usa `2.0.0+2`. El archivo `build/app/outputs/bundle/release/app-release.aab` existe y contiene manifest y metadatos de firma, pero Flutter informó fallo al retirar símbolos de depuración nativos. Debe corregirse/validarse antes de presentarlo como build limpio o distribuirlo.

## Integración y rendimiento

La integración en CRT LX3 (Android 14/API 34) pasó 1/1. `flutter analyze` no reportó observaciones. La suite y la suite con cobertura pasaron 158/158; cobertura total 76,4 %. El benchmark automatizado de 10 000 movimientos registró 415 ms directo y 538 ms con isolate en una ejecución; falta captura de Flutter DevTools en modo profile.

## Pendiente

- Instalar Android SDK Command-line Tools desde Android Studio SDK Manager y confirmar licencias Android.
- Resolver el fallo de `strip debug symbols` y validar el AAB.
- Repetir pruebas de reglas con el emulador y guardar la salida.
- Obtener métricas/captura de DevTools y capturas de flujos manuales.
- Adjuntar historial/prompts de Claude, modelo y fechas reales.
