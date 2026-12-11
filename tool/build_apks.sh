#!/usr/bin/env bash
set -euo pipefail

# Ir a la raíz del proyecto.
cd "$(dirname "$0")/.."

# Obtener la versión desde pubspec.yaml.
version=$(awk '/^version:[[:space:]]*/ {print $2; exit}' pubspec.yaml)

if [[ -z "$version" ]]; then
    echo "Error: no se pudo obtener la versión de pubspec.yaml."
    exit 1
fi

# Eliminar el número de compilación si existe (ej. 1.0.2+3).
version="${version%%+*}"

echo "Compilando Gym App v${version}..."
echo

# Generar los tres APK.
flutter build apk --release --split-per-abi

output_dir="build/app/outputs/flutter-apk"

# Renombrar los APK.
for abi in arm64-v8a armeabi-v7a x86_64; do
    original="${output_dir}/app-${abi}-release.apk"
    renamed="${output_dir}/gym-app-v${version}-${abi}-release.apk"

    if [[ ! -f "$original" ]]; then
        echo "Error: no se encontró ${original}"
        exit 1
    fi

    mv -f "$original" "$renamed"
    echo "Generado: ${renamed}"
done

echo
echo "Compilación completada."
