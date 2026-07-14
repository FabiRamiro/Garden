import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart'; // Para debugPrint

class WeatherService {
  // La clave se recibe al compilar para evitar publicarla en el repositorio.
  // Ejemplo: flutter run --dart-define=OPENWEATHER_API_KEY=tu_clave
  static const String _apiKey =
      String.fromEnvironment('OPENWEATHER_API_KEY');
  static const String _baseUrl =
      'https://api.openweathermap.org/data/2.5/weather';

  // Obtener ubicación actual
  Future<Position?> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      debugPrint('Error obteniendo ubicación: $e');
      return null;
    }
  }

  // Obtener datos del clima por coordenadas
  Future<Map<String, dynamic>?> getWeatherByCoordinates(
      double latitude, double longitude) async {
    if (_apiKey.isEmpty) {
      debugPrint(
        'OPENWEATHER_API_KEY no está configurada. Consulta docs/CONFIGURACION.md.',
      );
      return null;
    }

    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'appid': _apiKey,
        'units': 'metric',
        'lang': 'es',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'temperature': data['main']['temp'].toDouble(),
          'humidity': data['main']['humidity'].toInt(),
          'precipitation': data['rain']?['1h'] ?? 0.0,
          'description': data['weather'][0]['description'],
          'city': data['name'],
          'country': data['sys']['country'],
        };
      }
    } catch (e) {
      debugPrint('Error obteniendo clima: $e');
    }
    return null;
  }

  // Obtener datos del clima por ciudad
  Future<Map<String, dynamic>?> getWeatherByCity(String cityName) async {
    if (_apiKey.isEmpty) {
      debugPrint(
        'OPENWEATHER_API_KEY no está configurada. Consulta docs/CONFIGURACION.md.',
      );
      return null;
    }

    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'q': cityName,
        'appid': _apiKey,
        'units': 'metric',
        'lang': 'es',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'temperature': data['main']['temp'].toDouble(),
          'humidity': data['main']['humidity'].toInt(),
          'precipitation': data['rain']?['1h'] ?? 0.0,
          'description': data['weather'][0]['description'],
          'city': data['name'],
          'country': data['sys']['country'],
        };
      }
    } catch (e) {
      debugPrint('Error obteniendo clima: $e');
    }
    return null;
  }

  // Calcular necesidad de riego basado en el clima y la planta
  bool shouldWater(Map<String, dynamic> weatherData,
      Map<String, dynamic> plantInfo, DateTime lastWatered) {
    double temperature = weatherData['temperature'] ?? 25.0;
    int humidity = weatherData['humidity'] ?? 60;
    double precipitation = weatherData['precipitation'] ?? 0.0;

    int baseDays = plantInfo['riego_frecuencia_dias'] ?? 3;

    // Ajustar frecuencia basado en el clima
    double adjustmentFactor = 1.0;

    // Si hay precipitación significativa, extender el tiempo
    if (precipitation > 5.0) {
      adjustmentFactor += 0.5;
    }

    // Si la temperatura es alta, reducir el tiempo
    if (temperature > plantInfo['temp_max']) {
      adjustmentFactor -= 0.3;
    } else if (temperature < plantInfo['temp_min']) {
      adjustmentFactor += 0.2;
    }

    // Si la humedad es baja, reducir el tiempo
    if (humidity < plantInfo['humedad_min']) {
      adjustmentFactor -= 0.2;
    } else if (humidity > plantInfo['humedad_max']) {
      adjustmentFactor += 0.3;
    }

    // Calcular días ajustados
    int adjustedDays = (baseDays * adjustmentFactor).round();
    adjustedDays = adjustedDays.clamp(1, baseDays * 2); // Límites razonables

    // Verificar si han pasado suficientes días
    DateTime now = DateTime.now();
    int daysSinceLastWatered = now.difference(lastWatered).inDays;

    return daysSinceLastWatered >= adjustedDays;
  }

  // Simular datos del clima (para desarrollo/testing)
  Map<String, dynamic> getMockWeatherData() {
    return {
      'temperature': 24.5,
      'humidity': 65,
      'precipitation': 0.0,
      'description': 'Parcialmente nublado',
      'city': 'Ciudad General Escobedo',
      'country': 'MX',
    };
  }
}
