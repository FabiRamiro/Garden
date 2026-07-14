# Arquitectura del proyecto

## Objetivo

Separé la aplicación por responsabilidades para evitar que las pantallas tengan que conocer directamente todos los detalles de Firebase, ubicación, clima o notificaciones.

```mermaid
flowchart LR
    U[Usuario] --> V[Views y widgets]
    V --> P[Provider]
    P --> S[Servicios]
    S --> F[(Firebase)]
    S --> W[OpenWeatherMap]
    S --> N[Notificaciones locales]
    S --> M[Modelos]
    M --> V
```

## Capas principales

### Vistas y widgets

`lib/views` contiene las pantallas organizadas por funcionalidad: autenticación, inicio, huertos, guías, notificaciones y perfil. `lib/widgets` reúne componentes que se reutilizan, por ejemplo tarjetas, campos y botones.

Su responsabilidad es presentar información, recopilar acciones del usuario y mostrar estados de carga o error.

### Modelos

`lib/models` define las entidades principales:

- `UserModel`: datos del perfil.
- `HuertoModel`: datos generales del huerto y su ubicación.
- `PlantaModel`: fechas y estado de cuidado de una planta.
- `NotaModel`: anotaciones asociadas a un huerto.

Cada modelo convierte objetos de Dart a mapas y viceversa para almacenarlos en Firestore.

### Servicios

- `AuthService`: encapsula Firebase Authentication.
- `DatabaseService`: operaciones de Firestore para usuarios, huertos e historial.
- `WeatherService`: permisos de ubicación y peticiones a OpenWeatherMap.
- `PlantApiService`: catálogo local y recomendaciones básicas de plantas.
- `NotificationService`: permisos, programación y cancelación de recordatorios.
- `SmartNotificationService`: combina planta, clima y fechas de cuidado.

### Inyección con Provider

`main.dart` registra los servicios con `MultiProvider`. De esta forma, una pantalla puede obtener el servicio que necesita desde el contexto sin crear y conectar manualmente todas sus dependencias.

## Flujo de ejemplo: crear un huerto

1. El usuario completa el formulario de `AddHuertoView`.
2. La vista valida los campos y, si existe una foto, la sube a Firebase Storage.
3. Se crea un `HuertoModel` con la planta inicial y las coordenadas opcionales.
4. `DatabaseService` guarda el mapa del huerto en Firestore.
5. `SmartNotificationService` calcula los primeros recordatorios.
6. Firestore emite el cambio y la pantalla principal actualiza la lista.

## Limitaciones actuales

- Algunas vistas concentran todavía lógica de presentación y acceso a Storage.
- Provider se usa principalmente para localizar servicios, no como una capa completa de estado.
- El temporizador de actualización vive en el proceso de la aplicación; no garantiza trabajo periódico cuando Android la cierra.
- Las recomendaciones se basan en reglas simples y en un catálogo reducido.
- Faltan interfaces o repositorios abstractos que faciliten sustituir Firebase en pruebas.

## Evolución sugerida

Una siguiente versión puede introducir repositorios por dominio, estados explícitos para cada pantalla y dependencias inyectables. Ese cambio permitiría escribir pruebas unitarias sin conectarse a Firebase y reduciría la lógica dentro de los widgets.
