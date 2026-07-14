import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/huerto_model.dart';
import '../services/smart_notification_service.dart';
import '../services/database_service.dart';

class SmartWateringCard extends StatefulWidget {
  final HuertoModel huerto;
  final PlantaModel planta;

  const SmartWateringCard({
    Key? key,
    required this.huerto,
    required this.planta,
  }) : super(key: key);

  @override
  State<SmartWateringCard> createState() => _SmartWateringCardState();
}

class _SmartWateringCardState extends State<SmartWateringCard> {
  final SmartNotificationService _smartService = SmartNotificationService();
  Map<String, dynamic>? _wateringSchedule;
  Map<String, dynamic>? _fertilizerSchedule;
  List<String> _recommendations = [];
  bool _isLoading = true;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadSmartSchedule();
  }

  Future<void> _loadSmartSchedule() async {
  try {
    final databaseService =
        Provider.of<DatabaseService>(context, listen: false);
    final plantInfo =
        databaseService.getPlantsInfo()[widget.planta.nombre.toLowerCase()];

    if (plantInfo != null) {
      // Calcular programa inteligente
      final wateringSchedule =
          await _smartService.calculateSmartWateringSchedule(
        huerto: widget.huerto,
        plantType: widget.planta.nombre.toLowerCase(),
        plantInfo: plantInfo,
      );

      final fertilizerSchedule =
          await _smartService.calculateSmartFertilizerSchedule(
        huerto: widget.huerto,
        plantType: widget.planta.nombre.toLowerCase(),
        plantInfo: plantInfo,
        planta: widget.planta,
      );

      // Obtener recomendaciones en tiempo real
      final recommendations =
          await _smartService.getRealTimeRecommendations(widget.huerto);

      if (mounted) {  // Verifica si el widget sigue montado
        setState(() {
          _wateringSchedule = wateringSchedule;
          _fertilizerSchedule = fertilizerSchedule;
          _recommendations = recommendations;
          _isLoading = false;
        });
      }
    }
  } catch (e) {
    debugPrint('Error loading smart schedule: $e');
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}


  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_wateringSchedule == null) {
      return const SizedBox.shrink();
    }

    final adjustmentFactor = _wateringSchedule!['adjustment_factor'] ?? 1.0;
    final isAdjusted = adjustmentFactor != 1.0;
    final weatherData = _wateringSchedule!['weather_data'];
    final confidence = (_wateringSchedule!['confidence'] ?? 0.5) * 100;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isAdjusted ? Colors.blue.shade200 : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header con información principal
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.blue.shade50,
                    Colors.green.shade50,
                  ],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.auto_awesome,
                          color: Colors.amber.shade600,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Riego Inteligente - ${widget.planta.nombre}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              _wateringSchedule!['reason'] ??
                                  'Basado en clima actual',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.grey.shade600,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Indicadores principales
                  Row(
                    children: [
                      _buildIndicator(
                        icon: Icons.water_drop,
                        label: 'Próximo riego',
                        value:
                            'En ${_wateringSchedule!["frequency_days"]} días',
                        color: Colors.blue,
                        isHighlighted: isAdjusted,
                      ),
                      const SizedBox(width: 12),
                      _buildIndicator(
                        icon: Icons.access_time,
                        label: 'Mejor hora',
                        value: _wateringSchedule!['best_time'] ?? '08:00',
                        color: Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Contenido expandible
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Datos del clima actual
                        if (weatherData != null) ...[
                          _buildSectionTitle(
                              '📍 Condiciones Actuales', Icons.cloud),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildWeatherStat(
                                  '🌡️',
                                  '${weatherData["temperature"]?.toStringAsFixed(1)}°C',
                                  'Temp',
                                ),
                                _buildWeatherStat(
                                  '💧',
                                  '${weatherData["humidity"]}%',
                                  'Humedad',
                                ),
                                _buildWeatherStat(
                                  '🌧️',
                                  '${weatherData["precipitation"]?.toStringAsFixed(1)}mm',
                                  'Lluvia',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Programa de riego
                        _buildSectionTitle('💧 Programa de Riego Inteligente',
                            Icons.water_drop),
                        const SizedBox(height: 8),
                        _buildInfoRow('Frecuencia ajustada',
                            'Cada ${_wateringSchedule!["frequency_days"]} días'),
                        _buildInfoRow('Cantidad recomendada',
                            _wateringSchedule!['water_amount'] ?? '250-500 ml'),
                        _buildInfoRow(
                            'Próximo riego',
                            _formatNextDate(
                                _wateringSchedule!['next_watering'])),
                        const SizedBox(height: 16),

                        // Programa de fertilización
                        if (_fertilizerSchedule != null) ...[
                          _buildSectionTitle(
                              '🌱 Programa de Fertilización', Icons.eco),
                          const SizedBox(height: 8),
                          _buildInfoRow('Frecuencia',
                              'Cada ${_fertilizerSchedule!["frequency_days"]} días'),
                          _buildInfoRow(
                              'Tipo recomendado',
                              _fertilizerSchedule!['fertilizer_type'] ??
                                  'NPK 10-10-10'),
                          _buildInfoRow('Cantidad',
                              _fertilizerSchedule!['amount'] ?? '50-100g'),
                          _buildInfoRow(
                              'Próxima aplicación',
                              _formatNextDate(
                                  _fertilizerSchedule!['next_fertilizing'])),
                          const SizedBox(height: 16),
                        ],

                        // Tips inteligentes (solo si hay tips relevantes)
                        if (_wateringSchedule!['tips'] != null &&
                            (_wateringSchedule!['tips'] as List)
                                .isNotEmpty) ...[
                          _buildSectionTitle(
                              '💡 Tips Actuales', Icons.tips_and_updates),
                          const SizedBox(height: 8),
                          ...(_wateringSchedule!['tips'] as List).take(3).map(
                                (tip) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          tip,
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          const SizedBox(height: 16),
                        ],

                        // Recomendaciones en tiempo real (solo si hay alertas importantes)
                        if (_recommendations.isNotEmpty &&
                            _recommendations.first !=
                                '✅ Condiciones normales. Sigue el programa regular.') ...[
                          _buildSectionTitle(
                              '⚡ Alertas Importantes', Icons.warning_amber),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: _recommendations
                                  .take(2)
                                  .map(
                                    (rec) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        rec,
                                        style: TextStyle(
                                          color: Colors.amber.shade800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Nivel de confianza
                        Row(
                          children: [
                            Icon(Icons.analytics,
                                size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Text(
                              'Precisión del análisis: ',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: confidence / 100,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  confidence > 70
                                      ? Colors.green
                                      : confidence > 40
                                          ? Colors.orange
                                          : Colors.red,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${confidence.toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Solo botón de ajustar
                        Center(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(
                                  context, '/notification-settings');
                            },
                            icon: const Icon(Icons.tune, size: 18),
                            label: const Text('Ajustar Configuración'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicator({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool isHighlighted = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isHighlighted ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHighlighted ? color : Colors.grey.shade200,
            width: isHighlighted ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherStat(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade700),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNextDate(DateTime? date) {
    if (date == null) return 'No programado';

    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.inDays == 0) {
      return 'Hoy a las ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Mañana a las ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day}/${date.month} a las ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
  }
}
