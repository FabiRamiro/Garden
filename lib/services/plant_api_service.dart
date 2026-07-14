import 'package:flutter/foundation.dart';

class PlantApiService {
  // Base de datos local expandida de plantas
  final Map<String, Map<String, dynamic>> _localPlantDatabase = {
    'tomate': {
      'nombre': 'Tomate',
      'nombre_cientifico': 'Solanum lycopersicum',
      'familia': 'Solanaceae',
      'origen': 'América del Sur',
      'descripcion':
          'Los tomates necesitan mucho sol (6-8 horas diarias), suelo bien drenado y riego regular. Son sensibles al frío y prosperan en temperaturas entre 18-30°C.',
      'riego_frecuencia_dias': 2,
      'riego_cantidad': '250-500 ml',
      'riego_hora': 'Temprano en la mañana (6-8 AM)',
      'riego_tips':
          'Evita mojar las hojas para prevenir enfermedades. Riega profundamente pero con menos frecuencia para promover raíces fuertes.',
      'fertilizante_frecuencia_dias': 14,
      'fertilizante_tipo': 'NPK 10-10-10 o compost orgánico',
      'fertilizante_cantidad': '50-100g por planta',
      'fertilizante_tips':
          'Reduce el nitrógeno cuando aparezcan las flores para promover la fructificación.',
      'temp_min': 18,
      'temp_max': 30,
      'temp_optima': 24,
      'humedad_min': 60,
      'humedad_max': 80,
      'humedad_optima': 70,
      'luz_solar': '6-8 horas de sol directo',
      'tipo_suelo': 'Franco arenoso, bien drenado, pH 6.0-6.8',
      'profundidad_siembra': '0.5-1 cm',
      'distancia_plantas': '45-60 cm',
      'tiempo_germinacion': '5-10 días',
      'tiempo_cosecha': '60-80 días desde trasplante',
      'plagas_comunes': [
        'Pulgones',
        'Mosca blanca',
        'Gusano del tomate',
        'Araña roja'
      ],
      'enfermedades_comunes': [
        'Tizón tardío',
        'Mildiu',
        'Podredumbre apical',
        'Virus del mosaico'
      ],
      'prevencion':
          'Rotación de cultivos, buena ventilación, eliminar hojas enfermas, usar mulch orgánico.',
      'companeros_buenos': ['Albahaca', 'Zanahoria', 'Perejil', 'Espinaca'],
      'companeros_malos': ['Brassicas', 'Hinojo', 'Maíz'],
      'señales_riego':
          'Hojas ligeramente marchitas en la tarde, suelo seco a 2-3 cm de profundidad.',
      'señales_exceso_agua':
          'Hojas amarillas en la base, tallos blandos, crecimiento de hongos.',
      'beneficios': 'Rico en licopeno, vitamina C y antioxidantes.',
    },
    'papa': {
      'nombre': 'Papa',
      'nombre_cientifico': 'Solanum tuberosum',
      'familia': 'Solanaceae',
      'origen': 'Cordillera de los Andes',
      'descripcion':
          'Las papas prefieren climas frescos con temperaturas entre 15-25°C. Necesitan suelo suelto y bien drenado para el desarrollo de tubérculos.',
      'riego_frecuencia_dias': 3,
      'riego_cantidad': '300-600 ml',
      'riego_hora': 'Mañana (7-9 AM) o tarde (5-7 PM)',
      'riego_tips':
          'Mantén el suelo uniformemente húmedo durante la formación de tubérculos. Reduce el riego antes de la cosecha.',
      'fertilizante_frecuencia_dias': 21,
      'fertilizante_tipo': 'NPK 10-20-20 o fertilizante rico en potasio',
      'fertilizante_cantidad': '80-120g por planta',
      'fertilizante_tips':
          'El potasio es crucial para el desarrollo de tubérculos. Evita exceso de nitrógeno.',
      'temp_min': 15,
      'temp_max': 25,
      'temp_optima': 20,
      'humedad_min': 70,
      'humedad_max': 85,
      'humedad_optima': 75,
      'luz_solar': '6 horas mínimo de sol directo',
      'tipo_suelo': 'Suelo suelto, rico en materia orgánica, pH 5.5-6.5',
      'profundidad_siembra': '10-15 cm',
      'distancia_plantas': '30-40 cm',
      'tiempo_germinacion': '14-21 días',
      'tiempo_cosecha': '70-120 días según variedad',
      'plagas_comunes': [
        'Escarabajo de la papa',
        'Polilla de la papa',
        'Gusanos cortadores',
        'Pulgones'
      ],
      'enfermedades_comunes': [
        'Tizón tardío',
        'Sarna común',
        'Rizoctonia',
        'Virus del enrollamiento'
      ],
      'prevencion':
          'Usar semilla certificada, aporque regular, rotación de cultivos cada 3-4 años.',
      'companeros_buenos': ['Frijoles', 'Maíz', 'Repollo', 'Caléndula'],
      'companeros_malos': ['Tomate', 'Girasol', 'Pepino', 'Calabaza'],
      'señales_riego':
          'Hojas que pierden turgencia, crecimiento lento, tubérculos pequeños.',
      'señales_exceso_agua':
          'Pudrición de tubérculos, hojas amarillentas, tallos débiles.',
      'beneficios': 'Fuente de carbohidratos, vitamina C, potasio y fibra.',
      'aporque': 'Realizar cada 15-20 días para proteger tubérculos de la luz.',
    },
    'limon': {
      'nombre': 'Limón',
      'nombre_cientifico': 'Citrus limon',
      'familia': 'Rutaceae',
      'origen': 'Asia (India y China)',
      'descripcion':
          'Los limoneros son árboles perennes que requieren clima cálido, mucho sol y protección contra heladas. Pueden cultivarse en macetas grandes.',
      'riego_frecuencia_dias': 4,
      'riego_cantidad': '500-2000 ml (según tamaño)',
      'riego_hora': 'Mañana temprano (6-8 AM)',
      'riego_tips':
          'Riega profundamente pero permite que el suelo se seque ligeramente entre riegos. Aumenta en época de floración y fructificación.',
      'fertilizante_frecuencia_dias': 30,
      'fertilizante_tipo':
          'Fertilizante cítrico especializado NPK 6-6-6 con micronutrientes',
      'fertilizante_cantidad': '100-200g por árbol joven',
      'fertilizante_tips':
          'Aplica hierro quelado si las hojas se tornan amarillas con venas verdes (clorosis).',
      'temp_min': 20,
      'temp_max': 35,
      'temp_optima': 28,
      'humedad_min': 50,
      'humedad_max': 70,
      'humedad_optima': 60,
      'luz_solar': '8 horas de sol directo',
      'tipo_suelo': 'Bien drenado, ligeramente ácido, pH 5.5-6.5',
      'profundidad_siembra': 'Trasplantar plántulas de 30-40 cm',
      'distancia_plantas': '3-4 metros (o maceta de 50+ litros)',
      'tiempo_germinacion': '15-20 días desde semilla',
      'tiempo_cosecha': '3-5 años para primera cosecha significativa',
      'plagas_comunes': [
        'Minador de hojas',
        'Cochinilla',
        'Pulgón negro',
        'Mosca de la fruta'
      ],
      'enfermedades_comunes': [
        'Gomosis',
        'Antracnosis',
        'Tristeza de los cítricos',
        'Mancha grasienta'
      ],
      'prevencion':
          'Poda sanitaria, control de hormigas (transportan pulgones), aplicación de aceite mineral en invierno.',
      'companeros_buenos': ['Lavanda', 'Romero', 'Tomillo', 'Orégano'],
      'companeros_malos': [
        'Plantas de raíces superficiales que compitan por agua'
      ],
      'señales_riego':
          'Hojas enrolladas, caída de frutos pequeños, crecimiento detenido.',
      'señales_exceso_agua':
          'Hojas amarillas, caída de hojas, pudrición de raíces.',
      'beneficios':
          'Alto contenido de vitamina C, ácido cítrico, limoneno con propiedades antibacterianas.',
      'poda':
          'Podar en primavera para mantener forma y eliminar ramas muertas o cruzadas.',
      'cosecha_indicadores':
          'Frutos completamente amarillos, ligeramente blandos al tacto, aromáticos.',
    }
  };

  // Simular llamada a API
  Future<Map<String, dynamic>?> getPlantInfo(String plantId) async {
    try {
      // Simular delay de red
      await Future.delayed(const Duration(milliseconds: 500));

      // La información está disponible localmente y no requiere conexión.
      return _localPlantDatabase[plantId];
    } catch (e) {
      debugPrint('Error fetching plant info: $e');
      // En caso de error, devolver datos locales como fallback
      return _localPlantDatabase[plantId];
    }
  }

  // Obtener consejos basados en el clima actual
  Future<Map<String, dynamic>> getPlantCareAdvice(
    String plantId,
    Map<String, dynamic> weatherData,
  ) async {
    try {
      final plantInfo = await getPlantInfo(plantId);
      if (plantInfo == null) return {};

      final advice = <String, dynamic>{};
      final temp = weatherData['temperature'] ?? 20.0;
      final humidity = weatherData['humidity'] ?? 60;

      // Ajustar riego según clima
      if (temp > plantInfo['temp_max']) {
        advice['watering'] = 'Aumenta la frecuencia de riego debido al calor';
        advice['wateringAdjustment'] = -1; // Reducir días entre riegos
      } else if (temp < plantInfo['temp_min']) {
        advice['watering'] = 'Reduce el riego debido a las bajas temperaturas';
        advice['wateringAdjustment'] = 1; // Aumentar días entre riegos
      }

      // Ajustar según humedad
      if (humidity < plantInfo['humedad_min']) {
        advice['humidity'] =
            'Considera rociar las hojas o usar un humidificador';
      } else if (humidity > plantInfo['humedad_max']) {
        advice['humidity'] = 'Mejora la ventilación para prevenir hongos';
      }

      // Alertas específicas
      if (weatherData['precipitation'] > 10) {
        advice['rain'] = 'Lluvia prevista: omite el riego programado';
      }

      return advice;
    } catch (e) {
      debugPrint('Error getting plant care advice: $e');
      return {};
    }
  }

  // Diagnosticar problemas comunes
  Future<List<Map<String, dynamic>>> diagnosePlantProblems(
    String plantId,
    List<String> symptoms,
  ) async {
    try {
      final problems = <Map<String, dynamic>>[];

      // Lógica simple de diagnóstico basada en síntomas
      if (symptoms.contains('hojas_amarillas')) {
        problems.add({
          'problem': 'Deficiencia de nitrógeno o exceso de riego',
          'solution': 'Verifica el drenaje y aplica fertilizante balanceado',
          'severity': 'medium',
        });
      }

      if (symptoms.contains('hojas_marrones')) {
        problems.add({
          'problem': 'Quemadura por sol o falta de agua',
          'solution': 'Proporciona sombra parcial y ajusta el riego',
          'severity': 'low',
        });
      }

      if (symptoms.contains('manchas_hojas')) {
        problems.add({
          'problem': 'Posible infección fúngica',
          'solution': 'Elimina hojas afectadas y aplica fungicida orgánico',
          'severity': 'high',
        });
      }

      return problems;
    } catch (e) {
      debugPrint('Error diagnosing plant problems: $e');
      return [];
    }
  }
}
