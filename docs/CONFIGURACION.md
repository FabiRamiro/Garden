# Configuración local

Esta guía explica los servicios externos que necesita Huertos Urbanos. Los archivos con credenciales no se incluyen en el repositorio para evitar publicar información de un proyecto real.

## 1. Preparar Flutter

Comprueba primero que Flutter esté instalado y disponible:

```bash
flutter doctor
flutter pub get
```

El proyecto utiliza Dart 3 o superior y está configurado para Android con una versión mínima API 23.

## 2. Configurar Firebase

1. Crea un proyecto desde [Firebase Console](https://console.firebase.google.com/).
2. Registra una aplicación Android. El identificador actual es `com.example.garden_app`.
3. Descarga `google-services.json`.
4. Coloca el archivo en `android/app/google-services.json`.
5. En Authentication, habilita el proveedor **Correo electrónico/contraseña**.
6. Crea una base de datos de Cloud Firestore.
7. Habilita Firebase Storage.

`google-services.json` está incluido en `.gitignore`: debe existir localmente, pero nunca debe confirmarse en Git.

### Datos usados en Firestore

La aplicación crea principalmente estas colecciones:

- `usuarios`: perfiles de usuario; cada documento puede incluir la subcolección `settings`.
- `huertos`: huertos, plantas y notas; cada documento puede incluir `gallery` y `care_log`.
- `clima`: consultas de clima guardadas por ciudad.

La programación inteligente también se registra como una actividad dentro de `huertos/{id}/care_log`.

Las reglas de Firestore y Storage deben permitir que cada usuario autenticado acceda únicamente a sus propios datos. Las reglas abiertas de modo prueba no son adecuadas para producción.

## 3. Configurar OpenWeatherMap

1. Crea una cuenta en [OpenWeatherMap](https://openweathermap.org/api).
2. Genera una API key.
3. Copia el archivo de ejemplo:

   ```powershell
   Copy-Item dart_defines.example.json dart_defines.json
   ```

4. Sustituye el valor de ejemplo por tu clave:

   ```json
   {
     "OPENWEATHER_API_KEY": "tu_clave_real"
   }
   ```

5. Inicia la aplicación pasando el archivo al compilador:

   ```bash
   flutter run --dart-define-from-file=dart_defines.json
   ```

También puedes pasar la variable directamente:

```bash
flutter run --dart-define=OPENWEATHER_API_KEY=tu_clave_real
```

Si no se configura la clave, el resto de la aplicación puede iniciar, pero la consulta de clima devolverá un resultado vacío.

> `dart-define` evita dejar la clave escrita en el repositorio, pero una aplicación móvil no puede ocultar completamente un secreto incluido en el binario. Para producción conviene restringir la clave desde OpenWeatherMap o consultar el servicio desde un backend propio.

## 4. Permisos de Android

La aplicación solicita permisos para:

- acceso a internet;
- ubicación aproximada y precisa;
- cámara y selección de imágenes;
- publicación de notificaciones;
- alarmas y restauración de recordatorios.

En Android recientes, algunos permisos se conceden durante la ejecución. Si no se autoriza una alarma exacta, la aplicación utiliza una alarma aproximada.

## 5. Ejecutar y compilar

Para desarrollo:

```bash
flutter run --dart-define-from-file=dart_defines.json
```

Para generar un APK de depuración:

```bash
flutter build apk --debug --dart-define-from-file=dart_defines.json
```

La configuración actual de `release` todavía usa la firma de depuración. Antes de publicar en una tienda es necesario crear un *keystore* y configurar la firma de producción.

## Problemas frecuentes

### Firebase no se inicializa

Verifica que `android/app/google-services.json` exista y corresponda al mismo identificador Android del proyecto.

### No aparece el clima

Comprueba que `OPENWEATHER_API_KEY` tenga un valor válido, que la clave ya esté activa y que el dispositivo tenga internet.

### No se obtiene la ubicación

Activa la ubicación del dispositivo y concede el permiso desde los ajustes de Android.

### No llegan recordatorios

Autoriza las notificaciones. En algunos dispositivos también es necesario permitir alarmas y excluir la aplicación de restricciones agresivas de batería.
