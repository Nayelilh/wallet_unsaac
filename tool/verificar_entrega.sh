#!/usr/bin/env bash
set -euo pipefail

coverage=0
rules=0
for arg in "$@"; do
  case "$arg" in
    --coverage) coverage=1 ;;
    --rules) rules=1 ;;
    -h|--help)
      echo "Uso: bash tool/verificar_entrega.sh [--coverage] [--rules]"
      exit 0
      ;;
    *) echo "Argumento desconocido: $arg" >&2; exit 2 ;;
  esac
done

command -v flutter >/dev/null || { echo "No se encontró Flutter en PATH." >&2; exit 1; }

echo "== Análisis estático =="
flutter analyze

echo "== Pruebas Flutter =="
if [[ "$coverage" -eq 1 ]]; then
  flutter test --coverage
  if [[ ! -f coverage/lcov.info ]]; then
    echo "No se generó coverage/lcov.info." >&2
    exit 1
  fi
  awk -F: '$1 == "LF" { total += $2 } $1 == "LH" { hit += $2 }
    END { if (total == 0) { print "Cobertura no disponible."; exit 1 }
          printf "Cobertura global: %.1f%% (%d/%d líneas)\n", 100 * hit / total, hit, total }' coverage/lcov.info
else
  flutter test
fi

echo "== Revisión de entrega =="
grep -Eq '<uses-permission android:name="android.permission.INTERNET"' android/app/src/main/AndroidManifest.xml \
  || { echo "Falta INTERNET en AndroidManifest.xml." >&2; exit 1; }
test -f android/key.properties.example \
  || { echo "Falta android/key.properties.example." >&2; exit 1; }

tracked_signing_files="$(git ls-files | grep -E '(^|/)(key\.properties|[^/]+\.(jks|keystore|p12))$' || true)"
if [[ -n "$tracked_signing_files" ]]; then
  echo "No se deben versionar archivos de firma:" >&2
  echo "$tracked_signing_files" >&2
  exit 1
fi
echo "OK: permiso INTERNET y plantilla de firma presentes; credenciales/keystores no versionados."

if [[ -f build/app/outputs/bundle/release/app-release.aab ]]; then
  ls -lh build/app/outputs/bundle/release/app-release.aab
else
  echo "PENDIENTE: no existe el AAB de release; genera y valida el paquete por separado."
fi

if [[ "$rules" -eq 1 ]]; then
  command -v firebase >/dev/null || { echo "No se encontró Firebase CLI." >&2; exit 1; }
  command -v npm >/dev/null || { echo "No se encontró npm." >&2; exit 1; }
  echo "== Reglas de Firestore en emulador =="
  firebase emulators:exec --only firestore --project demo-wallet-unsaac "npm --prefix rules_test test"
fi
