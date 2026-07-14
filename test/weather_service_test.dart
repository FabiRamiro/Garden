import 'package:flutter_test/flutter_test.dart';
import 'package:huertos_urbanos/services/weather_service.dart';

void main() {
  final service = WeatherService();
  final plantInfo = <String, dynamic>{
    'riego_frecuencia_dias': 3,
    'temp_min': 18,
    'temp_max': 30,
    'humedad_min': 50,
    'humedad_max': 80,
  };

  test('recomienda regar cuando ya se cumplió la frecuencia', () {
    final weather = <String, dynamic>{
      'temperature': 25.0,
      'humidity': 60,
      'precipitation': 0.0,
    };

    final result = service.shouldWater(
      weather,
      plantInfo,
      DateTime.now().subtract(const Duration(days: 3)),
    );

    expect(result, isTrue);
  });

  test('no recomienda regar una planta recién regada', () {
    final weather = <String, dynamic>{
      'temperature': 25.0,
      'humidity': 60,
      'precipitation': 0.0,
    };

    final result = service.shouldWater(weather, plantInfo, DateTime.now());

    expect(result, isFalse);
  });

  test('la lluvia extiende el intervalo antes del siguiente riego', () {
    final rainyWeather = <String, dynamic>{
      'temperature': 25.0,
      'humidity': 60,
      'precipitation': 10.0,
    };

    final result = service.shouldWater(
      rainyWeather,
      plantInfo,
      DateTime.now().subtract(const Duration(days: 3)),
    );

    expect(result, isFalse);
  });
}
