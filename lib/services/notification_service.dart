import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // NUEVO: Variable para rastrear el estado del permiso
  bool _hasExactAlarmPermission = false;

  Future<void> initialize() async {
    tz.initializeTimeZones();

    // Antes de inicializar las notificaciones, solicita y verifica los permisos
    await _requestPermissions();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    // ... resto de tu código de initialize ...
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      // ...
    );
    await _notifications.initialize(initializationSettings);
  }

  // MÉTODO _requestPermissions MEJORADO
  Future<void> _requestPermissions() async {
    // Permiso de notificaciones para Android 13+
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    // Permiso de alarmas exactas para Android 12+
    final status = await Permission.scheduleExactAlarm.request();
    if (status.isGranted) {
      _hasExactAlarmPermission = true;
    } else {
      _hasExactAlarmPermission = false;
      debugPrint(
          "Permiso de alarmas exactas denegado. Las notificaciones pueden tener retrasos.");
    }
  }

  // Programar notificación de riego
  Future<void> scheduleWateringNotification({
    required int id,
    required String huertoName,
    required String plantName,
    required DateTime scheduledTime,
  }) async {
    // CORRECCIÓN: Verificar que la fecha no sea en el pasado
    DateTime scheduleTime = scheduledTime;
    if (scheduleTime.isBefore(DateTime.now())) {
      // Si es en el pasado, programar para el próximo día a la misma hora
      scheduleTime = DateTime.now().add(const Duration(days: 1));
      scheduleTime = DateTime(
        scheduleTime.year,
        scheduleTime.month,
        scheduleTime.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );
      debugPrint('Adjusted past date to: $scheduleTime for $plantName');
    }

    await _notifications.zonedSchedule(
      id,
      'Tiempo de riego 💧',
      'Tu $plantName en "$huertoName" necesita agua',
      tz.TZDateTime.from(scheduleTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'watering_channel',
          'Notificaciones de Riego',
          channelDescription: 'Recordatorios para regar las plantas',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: _hasExactAlarmPermission
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      // Removido parámetro problemático
    );

    debugPrint(
        'Scheduled watering notification for $plantName at $scheduleTime (ID: $id)');
  }

  // Programar notificación de fertilizante
  Future<void> scheduleFertilizerNotification({
    required int id,
    required String huertoName,
    required String plantName,
    required DateTime scheduledTime,
  }) async {
    // CORRECCIÓN: Verificar que la fecha no sea en el pasado
    DateTime scheduleTime = scheduledTime;
    if (scheduleTime.isBefore(DateTime.now())) {
      // Si es en el pasado, programar para el próximo día a la misma hora
      scheduleTime = DateTime.now().add(const Duration(days: 1));
      scheduleTime = DateTime(
        scheduleTime.year,
        scheduleTime.month,
        scheduleTime.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );
      debugPrint(
          'Adjusted past fertilizer date to: $scheduleTime for $plantName');
    }

    await _notifications.zonedSchedule(
      id,
      'Tiempo de fertilizar 🌱',
      'Tu $plantName en "$huertoName" necesita fertilizante',
      tz.TZDateTime.from(scheduleTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fertilizer_channel',
          'Notificaciones de Fertilizante',
          channelDescription: 'Recordatorios para fertilizar las plantas',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: _hasExactAlarmPermission
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      // Removido parámetro problemático
    );

    debugPrint(
        'Scheduled fertilizer notification for $plantName at $scheduleTime (ID: $id)');
  }

  // Mostrar notificación inmediata
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await _notifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'instant_channel',
          'Notificaciones Instantáneas',
          channelDescription: 'Notificaciones inmediatas del huerto',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Cancelar notificación específica
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  // Cancelar todas las notificaciones de un huerto
  // Versión corregida para cancelar notificaciones
  Future<void> cancelHuertoPlantNotifications({
    required String huertoId,
    required String plantName,
    required DateTime plantSowingDate,
  }) async {
    // Recreamos el ID de riego exactamente como se genera en la programación
    final String wateringIdString =
        '${huertoId}_${plantName}_${plantSowingDate.toIso8601String()}_watering';
    await _notifications.cancel(wateringIdString.hashCode);
    debugPrint(
        'Cancelled watering notification ID: ${wateringIdString.hashCode}');

    // Recreamos el ID de fertilizante exactamente como se genera en la programación
    final String fertilizerIdString =
        '${huertoId}_${plantName}_${plantSowingDate.toIso8601String()}_fertilizer';
    await _notifications.cancel(fertilizerIdString.hashCode);
    debugPrint(
        'Cancelled fertilizer notification ID: ${fertilizerIdString.hashCode}');
  }

  // Cancelar todas las notificaciones
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // NUEVO MÉTODO: Reprogramar notificaciones después de regar una planta
  Future<void> rescheduleAfterWatering({
    required String huertoId,
    required String huertoName,
    required String plantName,
    required DateTime plantSowingDate,
    required DateTime wateringDate,
    required Map<String, dynamic> plantInfo,
    Map<String, dynamic>? weatherData,
  }) async {
    try {
      // 1. Cancelar notificaciones existentes
      await cancelHuertoPlantNotifications(
        huertoId: huertoId,
        plantName: plantName,
        plantSowingDate: plantSowingDate,
      );

      // 2. Calcular próxima fecha de riego
      int wateringDays = plantInfo['riego_frecuencia_dias'] ?? 3;
      if (weatherData != null && weatherData['temperature'] != null) {
        final temp = weatherData['temperature'];
        final tempMax = plantInfo['temp_max'] ?? 30;
        if (temp > tempMax) {
          wateringDays = (wateringDays * 0.7).round();
        }
      }

      DateTime nextWatering = wateringDate.add(Duration(days: wateringDays));
      // Programar para las 8:00 AM
      nextWatering = DateTime(
        nextWatering.year,
        nextWatering.month,
        nextWatering.day,
        8, // 8:00 AM
        0,
      );

      // 3. Reprogramar notificación de riego
      final String wateringIdString =
          '${huertoId}_${plantName}_${plantSowingDate.toIso8601String()}_watering';
      final int wateringNotificationId = wateringIdString.hashCode;

      await scheduleWateringNotification(
        id: wateringNotificationId,
        huertoName: huertoName,
        plantName: plantName,
        scheduledTime: nextWatering,
      );

      debugPrint(
          'Rescheduled watering notification for $plantName on $nextWatering');
    } catch (e) {
      debugPrint('Error rescheduling notifications: $e');
    }
  }

  // NUEVO MÉTODO: Para debugger notificaciones programadas
  Future<void> debugScheduledNotifications() async {
    try {
      final pendingNotifications =
          await _notifications.pendingNotificationRequests();
      debugPrint(
          '=== NOTIFICACIONES PROGRAMADAS (${pendingNotifications.length}) ===');
      for (final notification in pendingNotifications) {
        debugPrint(
            'ID: ${notification.id}, Title: ${notification.title}, Body: ${notification.body}');
      }
      debugPrint('=== FIN DE NOTIFICACIONES ===');
    } catch (e) {
      debugPrint('Error getting pending notifications: $e');
    }
  }

  // NUEVO MÉTODO: Obtener cantidad de notificaciones pendientes
  Future<int> getPendingNotificationsCount() async {
    try {
      final pendingNotifications =
          await _notifications.pendingNotificationRequests();
      return pendingNotifications.length;
    } catch (e) {
      debugPrint('Error getting pending notifications count: $e');
      return 0;
    }
  }

  // NUEVO MÉTODO: Obtener notificaciones pendientes para debugging
  Future<void> debugPendingNotifications() async {
    try {
      final pendingNotificationRequests =
          await _notifications.pendingNotificationRequests();
      debugPrint('=== PENDING NOTIFICATIONS ===');
      debugPrint('Total pending: ${pendingNotificationRequests.length}');
      for (final notification in pendingNotificationRequests) {
        debugPrint(
            'ID: ${notification.id}, Title: ${notification.title}, Body: ${notification.body}');
      }
      debugPrint('=============================');
    } catch (e) {
      debugPrint('Error getting pending notifications: $e');
    }
  }

  // Programar notificaciones recurrentes para un huerto
  // En tu NotificationService

  Future<void> scheduleHuertoNotifications({
    required int huertoId,
    required String huertoName,
    required List<Map<String, dynamic>> plantas,
    required Map<String, dynamic> weatherData,
    required Map<String, Map<String, dynamic>> plantsInfo,
  }) async {
    for (int i = 0; i < plantas.length; i++) {
      final planta = plantas[i];
      final String plantName = planta['nombre'];
      final plantType = plantName.toString().toLowerCase();
      final plantInfo = plantsInfo[plantType];

      if (plantInfo != null) {
        // CORRECCIÓN CLAVE: Usar ultimoRiego o fecha_siembra como fallback
        DateTime lastWatered;
        if (planta['ultimo_riego'] != null) {
          lastWatered = DateTime.parse(planta['ultimo_riego']);
        } else {
          lastWatered = DateTime.parse(
              planta['fecha_siembra'] ?? DateTime.now().toIso8601String());
        }

        // --- Lógica de Riego (mover antes de la verificación) ---
        int wateringDays = plantInfo['riego_frecuencia_dias'] ?? 3;
        if (weatherData['temperature'] != null &&
            weatherData['temperature'] > (plantInfo['temp_max'] ?? 30)) {
          wateringDays = (wateringDays * 0.7).round();
        }

        // Verificar si la planta fue regada recientemente (último día)
        bool shouldSkipWatering = false;
        if (planta['ultimo_riego'] != null) {
          final lastWateredDate = DateTime.parse(planta['ultimo_riego']);
          final hoursSinceWatered =
              DateTime.now().difference(lastWateredDate).inHours;
          final daysSinceWatered =
              DateTime.now().difference(lastWateredDate).inDays;

          // Si fue regada hace menos de 8 horas, definitivamente skip
          if (hoursSinceWatered < 8) {
            shouldSkipWatering = true;
            debugPrint(
                'Legacy: Skipping ${plantName} - watered ${hoursSinceWatered} hours ago');
          }
          // Si fue regada hoy pero la frecuencia es mayor a 1 día, también skip
          else if (daysSinceWatered == 0 && wateringDays > 1) {
            shouldSkipWatering = true;
            debugPrint(
                'Legacy: Skipping ${plantName} - watered today, frequency > 1 day');
          }
        }

        if (shouldSkipWatering) {
          continue;
        }

        DateTime nextWatering = lastWatered.add(Duration(days: wateringDays));

        // Usar fecha_siembra para ID estable
        final String wateringIdString =
            '${huertoId}_${plantName}_${planta['fecha_siembra']}_watering';
        final int wateringNotificationId = wateringIdString.hashCode;

        await scheduleWateringNotification(
          id: wateringNotificationId,
          huertoName: huertoName,
          plantName: plantName,
          scheduledTime: nextWatering,
        );

        // --- Lógica de Fertilizante ---
        int fertilizerDays = plantInfo['fertilizante_frecuencia_dias'] ?? 14;
        DateTime lastFertilized = planta['ultimo_fertilizante'] != null
            ? DateTime.parse(planta['ultimo_fertilizante'])
            : lastWatered;
        DateTime nextFertilizer =
            lastFertilized.add(Duration(days: fertilizerDays));

        final String fertilizerIdString =
            '${huertoId}_${plantName}_${planta['fecha_siembra']}_fertilizer';
        final int fertilizerNotificationId = fertilizerIdString.hashCode;

        await scheduleFertilizerNotification(
          id: fertilizerNotificationId,
          huertoName: huertoName,
          plantName: plantName,
          scheduledTime: nextFertilizer,
        );
      }
    }
  }
}
