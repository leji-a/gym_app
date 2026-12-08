# Gym App

Registro de entrenamientos de gimnasio. Funciona sin conexión: no usa
internet ni cuentas, y todo se guarda en el teléfono (SQLite).

## Desarrollo

    flutter pub get
    flutter analyze
    flutter test
    flutter run --profile -d <id-del-dispositivo>

## Versión final para el teléfono

    flutter build apk --release --split-per-abi

Instala `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (la
mayoría de los teléfonos actuales). También se puede usar
`flutter run --release`.

## Copias de seguridad

Configuración > Exportar datos guarda todo en un archivo `.json`;
Importar datos lo restaura (reemplaza lo actual). Las copias no incluyen el
tema.

## Versión

La versión de `pubspec.yaml` y `lib/core/app_info.dart` tienen que
coincidir; un test lo comprueba.
