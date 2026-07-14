import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';
import '../../services/plant_api_service.dart';
import '../../widgets/plant_info_card.dart';

class PlantInfoView extends StatefulWidget {
  const PlantInfoView({super.key});

  @override
  State<PlantInfoView> createState() => _PlantInfoViewState();
}

class _PlantInfoViewState extends State<PlantInfoView> {
  final List<Map<String, dynamic>> _plants = [
    {
      'id': 'tomate',
      'name': 'Tomate',
      'emoji': '🍅',
      'scientific': 'Solanum lycopersicum',
      'difficulty': 'Fácil',
      'growTime': '60-80 días',
      'season': 'Primavera-Verano',
    },
    {
      'id': 'papa',
      'name': 'Papa',
      'emoji': '🥔',
      'scientific': 'Solanum tuberosum',
      'difficulty': 'Media',
      'growTime': '70-120 días',
      'season': 'Todo el año',
    },
    {
      'id': 'limon',
      'name': 'Limón',
      'emoji': '🍋',
      'scientific': 'Citrus limon',
      'difficulty': 'Media',
      'growTime': '3-5 años',
      'season': 'Todo el año',
    },
  ];

  Map<String, dynamic>? _selectedPlant;
  Map<String, dynamic>? _plantDetails;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedPlant = _plants[0];
    _loadPlantDetails(_plants[0]['id']);
  }

  Future<void> _loadPlantDetails(String plantId) async {
    setState(() => _isLoading = true);

    try {
      final plantApiService =
          Provider.of<PlantApiService>(context, listen: false);
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);

      // Obtener información de la API
      final apiData = await plantApiService.getPlantInfo(plantId);

      // Combinar con datos locales
      final localData = databaseService.getPlantsInfo()[plantId];

      setState(() {
        _plantDetails = {
          ...?localData,
          ...?apiData,
        };
      });
    } catch (e) {
      // Si falla la API, usar solo datos locales
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      setState(() {
        _plantDetails = databaseService.getPlantsInfo()[plantId];
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Guía de Plantas',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green.shade700,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Selector de plantas
          Container(
            height: 120,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _plants.length,
              itemBuilder: (context, index) {
                final plant = _plants[index];
                final isSelected = _selectedPlant?['id'] == plant['id'];

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedPlant = plant);
                    _loadPlantDetails(plant['id']);
                  },
                  child: Container(
                    width: 100,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.green.shade700
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? Colors.green.shade700
                            : Colors.green.shade200,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          plant['emoji'],
                          style: const TextStyle(fontSize: 32),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          plant['name'],
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Contenido principal
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _plantDetails == null
                    ? Center(
                        child: Text(
                          'Selecciona una planta para ver su información',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Información básica
                            PlantInfoCard(
                              title: 'Información General',
                              icon: Icons.info_outline,
                              color: Colors.blue,
                              children: [
                                _buildInfoRow(
                                  'Nombre científico',
                                  _selectedPlant?['scientific'] ?? 'N/A',
                                ),
                                _buildInfoRow(
                                  'Dificultad',
                                  _selectedPlant?['difficulty'] ?? 'N/A',
                                ),
                                _buildInfoRow(
                                  'Tiempo de crecimiento',
                                  _selectedPlant?['growTime'] ?? 'N/A',
                                ),
                                _buildInfoRow(
                                  'Temporada ideal',
                                  _selectedPlant?['season'] ?? 'N/A',
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Cuidados de riego
                            PlantInfoCard(
                              title: 'Riego',
                              icon: Icons.water_drop,
                              color: Colors.blue,
                              children: [
                                _buildInfoRow(
                                  'Frecuencia',
                                  'Cada ${_plantDetails?['riego_frecuencia_dias'] ?? 3} días',
                                ),
                                _buildInfoRow(
                                  'Cantidad',
                                  _plantDetails?['riego_cantidad'] ??
                                      '200-300 ml',
                                ),
                                _buildInfoRow(
                                  'Mejor hora',
                                  _plantDetails?['riego_hora'] ??
                                      'Mañana temprano',
                                ),
                                if (_plantDetails?['riego_tips'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '💡 ${_plantDetails!['riego_tips']}',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Fertilización
                            PlantInfoCard(
                              title: 'Fertilización',
                              icon: Icons.eco,
                              color: Colors.green,
                              children: [
                                _buildInfoRow(
                                  'Frecuencia',
                                  'Cada ${_plantDetails?['fertilizante_frecuencia_dias'] ?? 14} días',
                                ),
                                _buildInfoRow(
                                  'Tipo recomendado',
                                  _plantDetails?['fertilizante_tipo'] ??
                                      'NPK 10-10-10',
                                ),
                                _buildInfoRow(
                                  'Cantidad',
                                  _plantDetails?['fertilizante_cantidad'] ??
                                      'Según indicaciones',
                                ),
                                if (_plantDetails?['fertilizante_tips'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '💡 ${_plantDetails!['fertilizante_tips']}',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Condiciones ambientales
                            PlantInfoCard(
                              title: 'Condiciones Ideales',
                              icon: Icons.wb_sunny,
                              color: Colors.orange,
                              children: [
                                _buildInfoRow(
                                  'Temperatura',
                                  '${_plantDetails?['temp_min'] ?? 15}°C - ${_plantDetails?['temp_max'] ?? 30}°C',
                                ),
                                _buildInfoRow(
                                  'Humedad',
                                  '${_plantDetails?['humedad_min'] ?? 40}% - ${_plantDetails?['humedad_max'] ?? 70}%',
                                ),
                                _buildInfoRow(
                                  'Luz solar',
                                  _plantDetails?['luz_solar'] ??
                                      '6-8 horas diarias',
                                ),
                                _buildInfoRow(
                                  'Tipo de suelo',
                                  _plantDetails?['tipo_suelo'] ??
                                      'Franco arenoso',
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Plagas y enfermedades
                            PlantInfoCard(
                              title: 'Plagas y Enfermedades',
                              icon: Icons.bug_report,
                              color: Colors.red,
                              children: [
                                if (_plantDetails?['plagas_comunes'] != null)
                                  _buildListSection(
                                    'Plagas comunes',
                                    _plantDetails!['plagas_comunes'],
                                  ),
                                if (_plantDetails?['enfermedades_comunes'] !=
                                    null)
                                  _buildListSection(
                                    'Enfermedades',
                                    _plantDetails!['enfermedades_comunes'],
                                  ),
                                if (_plantDetails?['prevencion'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '🛡️ Prevención: ${_plantDetails!['prevencion']}',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Consejos adicionales
                            if (_plantDetails?['descripcion'] != null)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.amber.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.tips_and_updates,
                                          color: Colors.amber.shade700,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Consejos de Cultivo',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.amber.shade700,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _plantDetails!['descripcion'],
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 14,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(String title, List<dynamic> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(left: 16, top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: Colors.grey.shade600)),
                  Expanded(
                    child: Text(
                      item.toString(),
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                ],
              ),
            )),
        const SizedBox(height: 8),
      ],
    );
  }
}
