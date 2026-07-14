<div align="center">
  <img src="assets/images/app-icon.png" alt="Icono de Huertos Urbanos" width="120" />
  <h1>Huertos Urbanos</h1>
  <p>Aplicación móvil para organizar un huerto, consultar recomendaciones de cultivo y recibir recordatorios de cuidado.</p>

  ![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white)
  ![Dart](https://img.shields.io/badge/Dart-%3E%3D3.0-0175C2?logo=dart&logoColor=white)
  ![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20Storage-FFCA28?logo=firebase&logoColor=black)
  ![Estado](https://img.shields.io/badge/estado-MVP-2E7D32)
</div>

## Sobre el proyecto

Desarrollé **Huertos Urbanos** como una aplicación para facilitar el seguimiento de cultivos en espacios pequeños. Mi objetivo fue reunir en un mismo lugar el registro de huertos y plantas, información de cuidado, datos meteorológicos y recordatorios de riego o fertilización.

Este proyecto me permitió practicar desarrollo móvil con Flutter, autenticación y persistencia en Firebase, consumo de una API REST, manejo de ubicación, almacenamiento de imágenes y notificaciones locales.

> El repositorio contiene un MVP enfocado actualmente en Android. Para ejecutarlo es necesario configurar un proyecto propio de Firebase y, si se desea consultar el clima real, una clave de OpenWeatherMap.

## Funcionalidades

- Registro, inicio de sesión y recuperación de contraseña con Firebase Authentication.
- Creación, edición y eliminación de huertos personales.
- Registro de plantas, notas, riegos y fertilizaciones.
- Galería de fotografías respaldada por Firebase Storage.
- Persistencia y actualización en tiempo real con Cloud Firestore.
- Consulta del clima mediante ubicación y OpenWeatherMap.
- Cálculo de recomendaciones de riego según la planta y las condiciones climáticas.
- Recordatorios locales de riego y fertilización.
- Guías para huertos de interior, balcón, patio y cultivo vertical.
- Fichas locales de tomate, papa y limón con consejos de cuidado.

## Tecnologías utilizadas

| Tecnología | Uso en el proyecto |
| --- | --- |
| Flutter y Dart | Interfaz y lógica de la aplicación móvil |
| Provider | Inyección y acceso a servicios desde la interfaz |
| Firebase Authentication | Registro y acceso de usuarios |
| Cloud Firestore | Huertos, perfiles, notas y configuraciones |
| Firebase Storage | Fotografías de perfil, huertos y galerías |
| OpenWeatherMap | Temperatura, humedad y precipitación |
| Geolocator | Obtención de coordenadas del dispositivo |
| flutter_local_notifications | Recordatorios locales |
| Image Picker | Selección de imágenes desde el dispositivo |

## Arquitectura

Organicé el código separando la interfaz, los modelos y el acceso a servicios externos:

```text
lib/
├── data/       # Contenido local de las guías
├── models/     # Entidades de usuario, huerto, planta y nota
├── services/   # Firebase, clima, plantas y notificaciones
├── utils/      # Tema visual y validadores
├── views/      # Pantallas agrupadas por funcionalidad
├── widgets/    # Componentes visuales reutilizables
└── main.dart   # Inicialización, proveedores y navegación principal
```

El recorrido principal es: una pantalla solicita una acción, un servicio se comunica con Firebase o una API y el resultado se transforma en modelos que la interfaz presenta al usuario. La explicación completa está en [Arquitectura](docs/ARQUITECTURA.md).

## Requisitos

- Flutter estable con Dart 3 o superior.
- Android Studio o VS Code con las extensiones de Flutter y Dart.
- Un emulador o dispositivo con Android 6.0 (API 23) o superior.
- Un proyecto de Firebase con Authentication, Firestore y Storage.
- Una clave gratuita de OpenWeatherMap para habilitar el clima real.

## Instalación

1. Clona el repositorio:

   ```bash
   git clone git@github.com:FabiRamiro/Garden.git
   cd Garden
   ```

2. Instala las dependencias:

   ```bash
   flutter pub get
   ```

3. Configura Firebase para Android y coloca `google-services.json` en `android/app/`.

4. Crea tu archivo local de variables a partir del ejemplo:

   ```powershell
   Copy-Item dart_defines.example.json dart_defines.json
   ```

   En macOS o Linux puedes usar:

   ```bash
   cp dart_defines.example.json dart_defines.json
   ```

5. Agrega tu clave de OpenWeatherMap en `dart_defines.json` y ejecuta:

   ```bash
   flutter run --dart-define-from-file=dart_defines.json
   ```

La configuración detallada de Firebase, permisos y variables está en [Configuración local](docs/CONFIGURACION.md).

## Verificación

Antes de crear una versión o subir cambios, utilizo:

```bash
dart format --set-exit-if-changed lib
flutter analyze
flutter test
```

Las pruebas actuales cubren validadores de formularios y reglas básicas del cálculo de riego. La cobertura todavía es inicial y puede ampliarse hacia modelos, servicios y widgets.

## Decisiones técnicas

- La información básica de las plantas vive en la aplicación, así que puede consultarse sin depender de otra API.
- La clave de OpenWeatherMap se recibe con `--dart-define` y nunca debe guardarse en Git.
- Los archivos de configuración de Firebase se ignoran porque cada colaborador debe utilizar su propio proyecto.
- Si Android no concede alarmas exactas, los recordatorios usan una programación aproximada para seguir funcionando.
- El cálculo de riego es una recomendación orientativa; no sustituye la observación directa de la planta.

## Estado y próximas mejoras

El proyecto se encuentra en estado **MVP**. Las siguientes mejoras que tengo contempladas son:

- Ampliar las pruebas unitarias e incorporar pruebas de widgets.
- Ampliar el catálogo local de plantas.
- Incorporar capturas y una demostración en video.
- Mejorar el manejo de estado y de errores de red.
- Configurar firma de producción y distribución de una APK.
- Evaluar notificaciones en segundo plano mediante un servicio adecuado.

## Autor

Desarrollado por **FabiRamiro** como proyecto de aprendizaje y portafolio.

Si encuentras un problema o tienes una sugerencia, puedes abrir un *issue* en este repositorio.
