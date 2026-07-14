import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/huerto_model.dart';
import 'weather_service.dart';
import 'database_service.dart';
import 'notification_service.dart';

class SmartNotificationService {
  final WeatherService _weatherService = WeatherService();
  final DatabaseService _databaseService = DatabaseService();
  final NotificationService _notificationService = NotificationService();

  // Algoritmo inteligente para calcular frecuencia de riego
  Future<Map<String, dynamic>> calculateSmartWateringSchedule({
    required HuertoModel huerto,
    required String plantType,
    required Map<String, dynamic> plantInfo,
    PlantaModel? planta, // NUEVO: Agregar planta para obtener ultimoRiego
  }) async {
    try {
      // Obtener datos del clima actual y pronóstico
      Map<String, dynamic>? weatherData;

      if (huerto.latitud != null && huerto.longitud != null) {
        weatherData = await _weatherService.getWeatherByCoordinates(
          huerto.latitud!,
          huerto.longitud!,
        );
      } else {
        // Usar ubicación por nombre si no hay coordenadas
        weatherData = await _weatherService.getWeatherByCity(huerto.ubicacion);
      }

      weatherData ??= _weatherService.getMockWeatherData();

      // Extraer variables del clima
      double temperature = weatherData['temperature'] ?? 25.0;
      int humidity = weatherData['humidity'] ?? 60;
      double precipitation = weatherData['precipitation'] ?? 0.0;

      // Obtener parámetros de la planta
      int baseWateringDays = plantInfo['riego_frecuencia_dias'] ?? 3;
      double tempMin = (plantInfo['temp_min'] ?? 15).toDouble();
      double tempMax = (plantInfo['temp_max'] ?? 30).toDouble();
      double tempOptima = (plantInfo['temp_optima'] ?? 22).toDouble();
      int humidityMin = plantInfo['humedad_min'] ?? 50;
      int humidityMax = plantInfo['humedad_max'] ?? 80;
      int humidityOptima = plantInfo['humedad_optima'] ?? 65;

      // ALGORITMO INTELIGENTE DE AJUSTE
      double adjustmentFactor = 1.0;
      String reason = '';
      List<String> tips = [];

      // 1. Ajuste por temperatura
      if (temperature > tempMax) {
        // Calor extremo: aumentar frecuencia de riego significativamente
        double tempExcess = temperature - tempMax;
        adjustmentFactor *= (0.5 - (tempExcess * 0.05)).clamp(0.3, 0.8);
        reason =
            'Temperatura alta detectada (${temperature.toStringAsFixed(1)}°C)';
        tips.add(
            '⚠️ Calor extremo: Riega temprano en la mañana o al atardecer');
        tips.add('💡 Considera proporcionar sombra parcial a tus plantas');
      } else if (temperature > tempOptima + 5) {
        // Calor moderado
        adjustmentFactor *= 0.7;
        reason = 'Temperatura por encima de lo óptimo';
        tips.add('☀️ Aumenta ligeramente la frecuencia de riego');
      } else if (temperature < tempMin) {
        // Frío: reducir frecuencia
        double tempDeficit = tempMin - temperature;
        adjustmentFactor *= (1.5 + (tempDeficit * 0.1)).clamp(1.2, 2.0);
        reason =
            'Temperatura baja detectada (${temperature.toStringAsFixed(1)}°C)';
        tips.add('❄️ Reduce el riego en clima frío');
        tips.add('💡 Protege las plantas de las heladas');
      } else if (temperature < tempOptima - 5) {
        // Frío moderado
        adjustmentFactor *= 1.3;
        tips.add('🌡️ Temperatura fresca, ajusta el riego moderadamente');
      }

      // 2. Ajuste por humedad ambiental
      if (humidity < humidityMin) {
        // Ambiente muy seco
        double humidityDeficit = (humidityMin - humidity).toDouble();
        adjustmentFactor *= (0.8 - (humidityDeficit * 0.01)).clamp(0.5, 0.9);
        if (reason.isEmpty) reason = 'Humedad baja ($humidity%)';
        tips.add('💨 Ambiente seco: considera rociar las hojas');
        tips.add('💧 Aumenta la frecuencia de riego');
      } else if (humidity > humidityMax) {
        // Ambiente muy húmedo
        double humidityExcess = (humidity - humidityMax).toDouble();
        adjustmentFactor *= (1.2 + (humidityExcess * 0.01)).clamp(1.1, 1.5);
        if (reason.isEmpty) reason = 'Humedad alta ($humidity%)';
      }
      // 3. Ajuste por precipitación
      if (precipitation > 10) {
        // Lluvia significativa
        adjustmentFactor *= 2.0; // Duplicar el tiempo entre riegos
        reason = 'Lluvia detectada (${precipitation.toStringAsFixed(1)}mm)';
        tips.add('🌧️ Omite el riego, ha llovido suficiente');
        tips.add('✅ Revisa el drenaje para evitar encharcamientos');
      } else if (precipitation > 5) {
        // Lluvia ligera
        adjustmentFactor *= 1.5;
        tips.add('🌦️ Lluvia ligera detectada, reduce el riego');
      }

      // 4. Ajuste por tipo de huerto
      if (huerto.tipo == 'interior') {
        adjustmentFactor *= 1.1; // Interior: menos evaporación
        tips.add('🏠 Huerto interior: menor evaporación');
      } else if (huerto.tipo == 'exterior') {
        adjustmentFactor *= 0.9; // Exterior: más evaporación
        tips.add('🌳 Huerto exterior: mayor exposición al sol');
      } else if (huerto.tipo == 'balcon') {
        adjustmentFactor *= 0.95; // Balcón: exposición media
        tips.add('🏢 Huerto en balcón: exposición moderada');
      }

      // 5. Ajuste estacional (basado en el mes)
      int currentMonth = DateTime.now().month;
      if (currentMonth >= 6 && currentMonth <= 8) {
        // Verano (hemisferio norte)
        adjustmentFactor *= 0.8;
        tips.add('☀️ Temporada de verano: mayor evaporación');
      } else if (currentMonth >= 12 || currentMonth <= 2) {
        // Invierno
        adjustmentFactor *= 1.3;
        tips.add('❄️ Temporada de invierno: menor evaporación');
      }

      // Calcular días ajustados
      int adjustedWateringDays = (baseWateringDays * adjustmentFactor).round();
      adjustedWateringDays =
          adjustedWateringDays.clamp(1, baseWateringDays * 2);

      // Determinar mejor hora para riego según temperatura
      String bestWateringTime;
      if (temperature > 30) {
        bestWateringTime = '06:00'; // Muy temprano si hace mucho calor
      } else if (temperature > 25) {
        bestWateringTime = '07:00'; // Temprano
      } else if (temperature < 15) {
        bestWateringTime = '10:00'; // Más tarde si hace frío
      } else {
        bestWateringTime = '08:00'; // Hora estándar
      }

      // Calcular cantidad de agua ajustada
      String baseAmount = plantInfo['riego_cantidad'] ?? '250-500 ml';
      String adjustedAmount = baseAmount;
      if (adjustmentFactor < 0.7) {
        adjustedAmount = '${(500 * 1.3).round()}-${(800 * 1.3).round()} ml';
        tips.add('💧 Aumenta la cantidad de agua por riego');
      } else if (adjustmentFactor > 1.3) {
        adjustedAmount = '${(200 * 0.8).round()}-${(400 * 0.8).round()} ml';
        tips.add('💧 Reduce la cantidad de agua por riego');
      }

      // CORRECCIÓN: Calcular próxima fecha de riego basada en ultimoRiego
      DateTime lastWatered;
      if (planta?.ultimoRiego != null) {
        lastWatered = planta!.ultimoRiego!;
      } else {
        // Si nunca se ha regado, usar fecha de siembra + algunos días
        lastWatered =
            DateTime.now().subtract(Duration(days: adjustedWateringDays - 1));
      }

      DateTime nextWatering =
          lastWatered.add(Duration(days: adjustedWateringDays));

      return {
        'frequency_days': adjustedWateringDays,
        'original_frequency': baseWateringDays,
        'adjustment_factor': adjustmentFactor,
        'best_time': bestWateringTime,
        'water_amount': adjustedAmount,
        'reason': reason,
        'tips': tips,
        'weather_data': weatherData,
        'next_watering': nextWatering,
        'confidence': _calculateConfidence(weatherData),
      };
    } catch (e) {
      debugPrint('Error calculating smart watering: $e');
      // Retornar valores por defecto en caso de error
      DateTime fallbackDate;
      if (planta?.ultimoRiego != null) {
        fallbackDate = planta!.ultimoRiego!;
      } else {
        fallbackDate = DateTime.now().subtract(
            Duration(days: (plantInfo['riego_frecuencia_dias'] ?? 3) - 1));
      }

      return {
        'frequency_days': plantInfo['riego_frecuencia_dias'] ?? 3,
        'original_frequency': plantInfo['riego_frecuencia_dias'] ?? 3,
        'adjustment_factor': 1.0,
        'best_time': '08:00',
        'water_amount': plantInfo['riego_cantidad'] ?? '250-500 ml',
        'reason': 'Usando valores estándar',
        'tips': ['Revisa tu conexión para obtener datos del clima'],
        'weather_data': null,
        'next_watering': fallbackDate
            .add(Duration(days: plantInfo['riego_frecuencia_dias'] ?? 3)),
        'confidence': 0.5,
      };
    }
  }

  // Calcular programa de fertilización inteligente
  Future<Map<String, dynamic>> calculateSmartFertilizerSchedule({
    required HuertoModel huerto,
    required String plantType,
    required Map<String, dynamic> plantInfo,
    required PlantaModel planta,
  }) async {
    try {
      Map<String, dynamic>? weatherData;

      if (huerto.latitud != null && huerto.longitud != null) {
        weatherData = await _weatherService.getWeatherByCoordinates(
          huerto.latitud!,
          huerto.longitud!,
        );
      }

      int baseFertilizerDays = plantInfo['fertilizante_frecuencia_dias'] ?? 14;
      double adjustmentFactor = 1.0;
      List<String> tips = [];

      // Calcular edad de la planta
      int plantAgeInDays =
          DateTime.now().difference(planta.fechaSiembra).inDays;

      // Ajustar según edad de la planta
      if (plantAgeInDays < 30) {
        // Planta joven: menos fertilizante
        adjustmentFactor *= 1.5;
        tips.add('🌱 Planta joven: fertilización suave');
      } else if (plantAgeInDays > 60 && plantAgeInDays < 120) {
        // Etapa de crecimiento activo: más fertilizante
        adjustmentFactor *= 0.8;
        tips.add('🌿 Crecimiento activo: aumenta la fertilización');
      } else if (plantType == 'tomate' && plantAgeInDays > 45) {
        // Tomates en floración/fructificación
        adjustmentFactor *= 0.7;
        tips.add(
            '🍅 Etapa de floración: cambia a fertilizante bajo en nitrógeno');
      }

      // Ajustar según temperatura
      if (weatherData != null) {
        double temperature = weatherData['temperature'] ?? 20.0;
        if (temperature > 30) {
          adjustmentFactor *= 1.2;
          tips.add(
              '☀️ Alta temperatura: reduce fertilización para evitar quemar raíces');
        } else if (temperature < 15) {
          adjustmentFactor *= 1.3;
          tips.add(
              '❄️ Baja temperatura: las plantas absorben menos nutrientes');
        }
      }

      // Ajustar según estado de la planta
      if (planta.estado == 'floreciendo') {
        adjustmentFactor *= 0.8;
        tips.add('🌸 Floración: aumenta fósforo y potasio');
      } else if (planta.estado == 'fructificando') {
        adjustmentFactor *= 0.7;
        tips.add('🍎 Fructificación: fertilización frecuente con potasio');
      }

      int adjustedFertilizerDays =
          (baseFertilizerDays * adjustmentFactor).round();
      adjustedFertilizerDays = adjustedFertilizerDays.clamp(7, 30);

      // Mejor hora para fertilizar (evitar calor del mediodía)
      String bestFertilizerTime = '09:00';
      if (weatherData != null && weatherData['temperature'] > 28) {
        bestFertilizerTime = '07:00';
      }

      return {
        'frequency_days': adjustedFertilizerDays,
        'original_frequency': baseFertilizerDays,
        'adjustment_factor': adjustmentFactor,
        'best_time': bestFertilizerTime,
        'fertilizer_type': _getFertilizerType(plantType, plantAgeInDays),
        'amount': plantInfo['fertilizante_cantidad'] ?? '50-100g',
        'tips': tips,
        'next_fertilizing':
            DateTime.now().add(Duration(days: adjustedFertilizerDays)),
        'plant_age_days': plantAgeInDays,
      };
    } catch (e) {
      debugPrint('Error calculating smart fertilizer: $e');
      return {
        'frequency_days': plantInfo['fertilizante_frecuencia_dias'] ?? 14,
        'best_time': '09:00',
        'fertilizer_type': plantInfo['fertilizante_tipo'] ?? 'NPK 10-10-10',
        'amount': plantInfo['fertilizante_cantidad'] ?? '50-100g',
        'tips': ['Usando valores estándar'],
      };
    }
  }

  // Programar notificaciones automáticas inteligentes
  Future<void> scheduleSmartNotifications({
    required HuertoModel huerto,
    bool forceUpdate = false,
  }) async {
    try {
      final plantsInfo = _databaseService.getPlantsInfo();

      // --- PASO 1: Cancelar notificaciones existentes si se fuerza la actualización ---
      if (forceUpdate) {
        for (final planta in huerto.plantas) {
          // CORREGIDO: Usamos el método actualizado con la nueva "firma" de la planta
          await _notificationService.cancelHuertoPlantNotifications(
            huertoId:
                huerto.id!, // Asumiendo que huerto.id es un String no nulo
            plantName: planta.nombre,
            plantSowingDate: planta.fechaSiembra,
          );
        }
      }

      // --- PASO 2: Iterar sobre cada planta y programar sus notificaciones ---
      for (final planta in huerto.plantas) {
        final plantInfo = plantsInfo[planta.nombre.toLowerCase()];
        if (plantInfo == null) continue;

        // Verificar si la planta fue regada recientemente
        bool shouldSkipWatering = false;
        if (planta.ultimoRiego != null) {
          final hoursSinceWatered =
              DateTime.now().difference(planta.ultimoRiego!).inHours;
          final daysSinceWatered =
              DateTime.now().difference(planta.ultimoRiego!).inDays;

          // Si fue regada hace menos de 8 horas, definitivamente skip
          if (hoursSinceWatered < 8) {
            shouldSkipWatering = true;
            debugPrint(
                'Skipping ${planta.nombre} - watered ${hoursSinceWatered} hours ago');
          }
          // Si fue regada hoy pero la frecuencia es mayor a 1 día, también skip
          else if (daysSinceWatered == 0 &&
              (plantInfo['riego_frecuencia_dias'] ?? 3) > 1) {
            shouldSkipWatering = true;
            debugPrint(
                'Skipping ${planta.nombre} - watered today, frequency > 1 day');
          }
        }

        if (shouldSkipWatering) {
          continue;
        }

        // --- CÁLCULOS INTELIGENTES ---
        final wateringSchedule = await calculateSmartWateringSchedule(
          huerto: huerto,
          plantType: planta.nombre.toLowerCase(),
          plantInfo: plantInfo,
          planta: planta, // CORREGIDO: Pasar la planta
        );
        final fertilizerSchedule = await calculateSmartFertilizerSchedule(
          huerto: huerto,
          plantType: planta.nombre.toLowerCase(),
          plantInfo: plantInfo,
          planta: planta,
        );

        // --- PROGRAMACIÓN DE NOTIFICACIÓN DE RIEGO ---
        DateTime scheduledWateringTime = _getScheduledDateTime(
          wateringSchedule['next_watering'],
          wateringSchedule['best_time'],
        );

        // CORREGIDO: Generación de ID único y consistente
        final String wateringIdString =
            '${huerto.id}_${planta.nombre}_${planta.fechaSiembra.toIso8601String()}_watering';
        final int wateringNotificationId = wateringIdString.hashCode;

        await _notificationService.scheduleWateringNotification(
          id: wateringNotificationId,
          huertoName: huerto.nombre,
          plantName: planta.nombre,
          scheduledTime: scheduledWateringTime,
        );

        // --- PROGRAMACIÓN DE NOTIFICACIÓN DE FERTILIZANTE ---
        DateTime scheduledFertilizerTime = _getScheduledDateTime(
          fertilizerSchedule['next_fertilizing'],
          fertilizerSchedule['best_time'],
        );

        // CORREGIDO: Generación de ID único y consistente
        final String fertilizerIdString =
            '${huerto.id}_${planta.nombre}_${planta.fechaSiembra.toIso8601String()}_fertilizer';
        final int fertilizerNotificationId = fertilizerIdString.hashCode;

        await _notificationService.scheduleFertilizerNotification(
          id: fertilizerNotificationId,
          huertoName: huerto.nombre,
          plantName: planta.nombre,
          scheduledTime: scheduledFertilizerTime,
        );

        // --- GUARDAR Y NOTIFICAR ALERTAS ---
        await _saveSmartSchedule(
          huertoId: huerto.id!,
          plantName: planta.nombre,
          wateringSchedule: wateringSchedule,
          fertilizerSchedule: fertilizerSchedule,
        );

        if (wateringSchedule['adjustment_factor'] < 0.6 ||
            wateringSchedule['adjustment_factor'] > 1.5) {
          final int instantId =
              DateTime.now().millisecondsSinceEpoch.remainder(100000);
          await _notificationService.showInstantNotification(
            id: instantId,
            title: '🌡️ Alerta climática para ${huerto.nombre}',
            body: (wateringSchedule['tips'] as List<String>).join('. '),
          );
        }
      }

      debugPrint(
          'Smart notifications scheduled correctly for ${huerto.nombre}');
    } catch (e, stackTrace) {
      debugPrint('Error scheduling smart notifications: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  // Pequeña función de ayuda para no repetir código
  DateTime _getScheduledDateTime(DateTime date, String time) {
    List<String> timeParts = time.split(':');
    DateTime scheduledTime = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(timeParts[0]),
      int.parse(timeParts[1]),
    );

    if (scheduledTime.isBefore(DateTime.now())) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }
    return scheduledTime;
  }

  // Actualizar automáticamente todas las notificaciones basándose en el clima
  Future<void> updateAllSmartNotifications() async {
    try {
      // Obtener todos los huertos del usuario
      final huertosStream = _databaseService.getUserHuertos();

      huertosStream.listen((huertos) async {
        for (final huerto in huertos) {
          if (huerto.notificacionesActivadas) {
            await scheduleSmartNotifications(
              huerto: huerto,
              forceUpdate: true,
            );
          }
        }
      });
    } catch (e) {
      debugPrint('Error updating all smart notifications: $e');
    }
  }

  // Guardar programa inteligente en la base de datos
  Future<void> _saveSmartSchedule({
    required String huertoId,
    required String plantName,
    required Map<String, dynamic> wateringSchedule,
    required Map<String, dynamic> fertilizerSchedule,
  }) async {
    try {
      await _databaseService.logPlantCareActivity(
        huertoId: huertoId,
        plantName: plantName,
        activityType: 'smart_schedule',
        details: {
          'watering': wateringSchedule,
          'fertilizer': fertilizerSchedule,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      debugPrint('Error saving smart schedule: $e');
    }
  }

  // Obtener tipo de fertilizante según etapa de la planta
  String _getFertilizerType(String plantType, int plantAgeInDays) {
    if (plantType == 'tomate') {
      if (plantAgeInDays < 30) {
        return 'NPK 10-10-10 (balanceado)';
      } else if (plantAgeInDays < 60) {
        return 'NPK 20-10-10 (alto en nitrógeno)';
      } else {
        return 'NPK 10-20-20 (bajo en nitrógeno, alto en P-K)';
      }
    } else if (plantType == 'papa') {
      if (plantAgeInDays < 40) {
        return 'NPK 10-10-10 (balanceado)';
      } else {
        return 'NPK 10-20-20 (alto en potasio)';
      }
    } else if (plantType == 'limon') {
      return 'Fertilizante cítrico especializado';
    }
    return 'NPK 10-10-10 (balanceado)';
  }

  // Calcular confianza en la predicción
  double _calculateConfidence(Map<String, dynamic>? weatherData) {
    if (weatherData == null) return 0.3;

    double confidence = 0.5;

    // Aumentar confianza si tenemos datos completos
    if (weatherData['temperature'] != null) confidence += 0.2;
    if (weatherData['humidity'] != null) confidence += 0.2;
    if (weatherData['precipitation'] != null) confidence += 0.1;

    return confidence.clamp(0.0, 1.0);
  }

  // Obtener recomendaciones en tiempo real
  Future<List<String>> getRealTimeRecommendations(HuertoModel huerto) async {
    List<String> recommendations = [];

    try {
      if (huerto.latitud != null && huerto.longitud != null) {
        final weatherData = await _weatherService.getWeatherByCoordinates(
          huerto.latitud!,
          huerto.longitud!,
        );

        if (weatherData != null) {
          double temp = weatherData['temperature'] ?? 20.0;
          int humidity = weatherData['humidity'] ?? 60;
          double precipitation = weatherData['precipitation'] ?? 0.0;

          // Generar recomendaciones basadas en condiciones actuales
          if (temp > 35) {
            recommendations.add(
                '🔥 ALERTA: Temperatura extrema. Riega inmediatamente y proporciona sombra.');
          } else if (temp > 30) {
            recommendations.add(
                '☀️ Hace calor: Aumenta la frecuencia de riego y riega temprano.');
          }

          if (humidity < 30) {
            recommendations.add('💨 Aire muy seco: Rocía las hojas con agua.');
          }

          if (precipitation > 20) {
            recommendations.add(
                '🌧️ Lluvia intensa: Verifica el drenaje y omite el riego.');
          }

          if (temp < 10) {
            recommendations.add(
                '❄️ Frío: Protege las plantas sensibles y reduce el riego.');
          }

          // Recomendación por hora del día
          int hour = DateTime.now().hour;
          if (hour >= 11 && hour <= 15 && temp > 25) {
            recommendations
                .add('🕐 Evita regar ahora, espera a que baje el sol.');
          }
        }
      }

      if (recommendations.isEmpty) {
        recommendations
            .add('✅ Condiciones normales. Sigue el programa regular.');
      }
    } catch (e) {
      debugPrint('Error getting real-time recommendations: $e');
    }

    return recommendations;
  }
}