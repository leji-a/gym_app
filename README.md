# Gym App

Aplicación Android para registrar y gestionar entrenamientos de gimnasio, crear rutinas personalizadas y realizar un seguimiento del progreso a lo largo del tiempo.

Desarrollada con Flutter, con almacenamiento local y funcionamiento completamente offline. No requiere cuentas, conexión a Internet ni servicios externos.

---

## Características

### Entrenamientos

- Iniciar entrenamientos a partir de rutinas existentes.
- Agregar ejercicios durante una sesión en curso.
- Registrar peso, repeticiones y series.
- Marcar series como completadas u omitidas.
- Modificar los valores de los ejercicios durante el entrenamiento.
- Reordenar ejercicios de una sesión independientemente de la rutina original.

### Rutinas

- Crear y gestionar rutinas personalizadas.
- Agregar, editar, eliminar y reordenar ejercicios.
- Configurar series, repeticiones y pesos.
- Personalizar los valores iniciales y los incrementos de cada ejercicio.
- Modificar rutinas sin alterar los entrenamientos registrados anteriormente.

### Progreso e historial

- Consultar la evolución individual de cada ejercicio.
- Visualizar gráficos de progreso.
- Consultar el historial de entrenamientos.
- Explorar un calendario con los días de actividad.
- Consultar estadísticas basadas en las series completadas.

### Configuración

- Tema claro y oscuro.
- Personalización de colores de acento.
- Configuración de valores predeterminados para los entrenamientos.
- Ajustes individuales para los ejercicios.

### Copias de seguridad

- Exportar rutinas y entrenamientos por separado.
- Importar rutinas y entrenamientos de forma independiente.
- Almacenar copias de seguridad en archivos JSON.
- Restaurar datos desde archivos previamente exportados.

---

## Capturas de pantalla

<p align="center">
  <img src="screenshots/home.png" width="250" alt="Inicio">
  <img src="screenshots/routines.png" width="250" alt="Rutinas">
</p>

<p align="center">
  <img src="screenshots/workout.png" width="250" alt="Entrenamiento">
  <img src="screenshots/history.png" width="250" alt="Historial">
</p>

<p align="center">
  <img src="screenshots/progress.png" width="250" alt="Progreso">
  <img src="screenshots/settings.png" width="250" alt="Configuración">
</p>

---

## Descargas

Las versiones compiladas de Gym App están disponibles en la sección de GitHub Releases.

**[Descargar la última versión](../../releases/latest)**

Se ofrecen APK para distintas arquitecturas de Android:

| Arquitectura | Descripción |
|---|---|
| ARM64-v8a | Recomendada para la mayoría de los teléfonos Android modernos. |
| Armeabi-v7a | Para dispositivos ARM de 32 bits. |
| x86_64 | Principalmente para emuladores y dispositivos x86 de 64 bits. |

### Instalación

1. Entrar en la sección de Releases.
2. Descargar el APK correspondiente al dispositivo.
3. Abrir el archivo descargado.
4. Autorizar la instalación desde fuentes desconocidas si Android lo solicita.
5. Completar la instalación.

---

## Tecnologías utilizadas

| Tecnología | Uso |
|---|---|
| [Flutter](https://flutter.dev/) | Framework de desarrollo. |
| [Dart](https://dart.dev/) | Lenguaje de programación. |
| [Material UI](https://pub.dev/packages/material_ui) | Componentes e interfaz de usuario. |
| [Riverpod](https://riverpod.dev/) | Gestión del estado. |
| [SQLite](https://www.sqlite.org/) | Almacenamiento local de datos. |
| [Shared Preferences](https://pub.dev/packages/shared_preferences) | Persistencia de preferencias. |

---

## Almacenamiento y privacidad

Gym App está diseñada para funcionar completamente sin conexión.

- Los datos de rutinas y entrenamientos se almacenan localmente mediante SQLite.
- Las preferencias de la aplicación se guardan en el dispositivo.
- No se necesitan cuentas de usuario.
- No depende de servidores externos.
- No requiere conexión a Internet para registrar o consultar entrenamientos.

Los datos permanecen almacenados en el dispositivo. Se recomienda realizar exportaciones periódicas para conservar copias de seguridad.

---

## Desarrollo

### Requisitos

- Flutter SDK compatible con Dart 3.14.2 o superior.
- Android SDK.
- Un dispositivo Android o emulador.

### Configuración inicial

Clonar el repositorio:

```bash
git clone URL_DEL_REPOSITORIO
cd gym_app
```

Instalar las dependencias:

```bash
flutter pub get
```

### Ejecutar la aplicación

```bash
flutter run
```

También se puede ejecutar en modo profile:

```bash
flutter run --profile -d <id-del-dispositivo>
```

### Análisis estático

```bash
flutter analyze
```

### Ejecutar tests

```bash
flutter test
```

---

## Compilación

### Generar APK

Para generar los APK de producción para las distintas arquitecturas:

```bash
flutter build apk --release --split-per-abi
```

Los archivos se generan en:

```text
build/app/outputs/flutter-apk/
```

Se generan tres variantes:

```text
app-arm64-v8a-release.apk
app-armeabi-v7a-release.apk
app-x86_64-release.apk
```

### Generación con nombres personalizados

El proyecto incluye un script para compilar y renombrar automáticamente los APK utilizando la versión definida en `pubspec.yaml`.

Ejecutar:

```bash
./tool/build_apks.sh
```

Los archivos generados tendrán el siguiente formato:

```text
gym-app-v1.0.2-arm64-v8a-release.apk
gym-app-v1.0.2-armeabi-v7a-release.apk
gym-app-v1.0.2-x86_64-release.apk
```

---

## Estructura del proyecto

```text
lib/
├── core/           # Utilidades, formatos y lógica compartida
├── database/       # Base de datos SQLite y migraciones
├── models/         # Modelos y entidades
├── providers/      # Gestión del estado con Riverpod
├── repositories/   # Acceso y gestión de datos
├── screens/        # Pantallas principales
├── theme/          # Temas y personalización visual
├── widgets/        # Componentes reutilizables
├── app.dart        # Configuración de la aplicación
└── main.dart       # Punto de entrada
```

---

## Versionado

El proyecto utiliza versionado semántico (Semantic Versioning).

Formato:

```text
MAJOR.MINOR.PATCH
```

- **MAJOR:** cambios importantes o incompatibles.
- **MINOR:** incorporación de nuevas funcionalidades.
- **PATCH:** correcciones y mejoras menores.

La versión se define en `pubspec.yaml`:

```yaml
version: 1.0.2
```

También debe coincidir con la versión declarada en `lib/core/app_info.dart`. Un test verifica que ambos valores estén sincronizados.

Las versiones publicadas y sus respectivos cambios pueden consultarse en [GitHub Releases](../../releases).

---

## Licencia

El código fuente está disponible públicamente en GitHub, pero no se ha especificado una licencia de código abierto.

La publicación del repositorio no implica autorización para copiar, modificar o redistribuir el código. Los derechos de autor permanecen reservados al autor mientras no se indique lo contrario.
