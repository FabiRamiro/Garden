import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import '../../services/weather_service.dart';
import '../../services/smart_notification_service.dart';
import '../../models/huerto_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../utils/validators.dart';

class AddHuertoView extends StatefulWidget {
  const AddHuertoView({super.key});

  @override
  State<AddHuertoView> createState() => _AddHuertoViewState();
}

class _AddHuertoViewState extends State<AddHuertoView> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _descripcionController = TextEditingController();

  File? _selectedImage;
  String? _selectedPlant;
  String _selectedType = 'interior';
  bool _isLoading = false;
  bool _useCurrentLocation = false;
  double? _latitude;
  double? _longitude;

  final List<String> _plantTypes = ['tomate', 'papa', 'limon'];
  final List<String> _huertoTypes = ['interior', 'exterior', 'balcon'];

  final Map<String, String> _plantDisplayNames = {
    'tomate': 'Tomate 🍅',
    'papa': 'Papa 🥔',
    'limon': 'Limón 🍋',
  };

  final Map<String, String> _typeDisplayNames = {
    'interior': 'Interior',
    'exterior': 'Exterior',
    'balcon': 'Balcón',
  };

  @override
  void dispose() {
    _nombreController.dispose();
    _ubicacionController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al seleccionar imagen: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _uploadHuertoImage() async {
    if (_selectedImage == null) return null;

    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference storageRef =
          FirebaseStorage.instance.ref().child('huertos-pictures/$fileName');

      final UploadTask uploadTask = storageRef.putFile(_selectedImage!);
      final TaskSnapshot snapshot = await uploadTask;

      final String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir la imagen: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);

    try {
      final weatherService =
          Provider.of<WeatherService>(context, listen: false);
      final position = await weatherService.getCurrentLocation();

      if (position != null) {
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _useCurrentLocation = true;
          _ubicacionController.text =
              'Ubicación actual (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ubicación obtenida exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No se pudo obtener la ubicación. Verifica los permisos.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al obtener ubicación: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createHuerto() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPlant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una planta para cultivar'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String? imageUrl = await _uploadHuertoImage();
      final authService = Provider.of<AuthService>(context, listen: false);
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      final weatherService =
          Provider.of<WeatherService>(context, listen: false);
      final smartService = SmartNotificationService();

      final currentUser = authService.currentUser;
      if (currentUser == null) throw Exception('Usuario no autenticado');

      // Crear planta inicial
      final planta = PlantaModel(
        nombre: _selectedPlant!,
        fechaSiembra: DateTime.now(),
        estado: 'creciendo',
        descripcion: 'Planta recién sembrada',
        ultimoRiego: DateTime.now(),
      );

      // Crear huerto
      final huerto = HuertoModel(
        nombre: _nombreController.text.trim(),
        ubicacion: _ubicacionController.text.trim(),
        descripcion: _descripcionController.text.trim(),
        tipo: _selectedType,
        creadoPor: currentUser.uid,
        fechaCreacion: DateTime.now(),
        plantas: [planta],
        latitud: _latitude,
        longitud: _longitude,
        fotoHuerto: imageUrl,
      );

      // Guardar en base de datos
      final huertoId = await databaseService.createHuerto(huerto);

      // Crear huerto completo con ID para las notificaciones
      final huertoCompleto = huerto.copyWith(id: huertoId);

      // Configurar notificaciones inteligentes automáticas
      await smartService.scheduleSmartNotifications(
        huerto: huertoCompleto,
        forceUpdate: false,
      );

      // Obtener datos del clima y guardar para referencia
      if (_useCurrentLocation && _latitude != null && _longitude != null) {
        try {
          final weatherData = await weatherService.getWeatherByCoordinates(
              _latitude!, _longitude!);
          if (weatherData != null) {
            // Guardar datos del clima
            await databaseService.saveClimateData(
                weatherData['city'], weatherData);

            // Mostrar información sobre el ajuste inteligente
            if (mounted) {
              final plantInfo = databaseService
                  .getPlantsInfo()[_selectedPlant!.toLowerCase()];
              if (plantInfo != null) {
                final smartSchedule =
                    await smartService.calculateSmartWateringSchedule(
                  huerto: huertoCompleto,
                  plantType: _selectedPlant!.toLowerCase(),
                  plantInfo: plantInfo,
                );

                _showSmartNotificationInfo(smartSchedule);
              }
            }
          }
        } catch (e) {
          debugPrint('Error obteniendo clima: $e');
        }
      } else {
        // Si no hay ubicación GPS, configurar notificaciones con valores estándar
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Notificaciones configuradas con valores estándar. '
                'Activa la ubicación para ajustes inteligentes basados en el clima.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Huerto creado exitosamente con notificaciones inteligentes'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al crear huerto: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSmartNotificationInfo(Map<String, dynamic> smartSchedule) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.amber.shade600),
            const SizedBox(width: 8),
            const Text('Notificaciones Inteligentes'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tu huerto ha sido configurado con notificaciones inteligentes basadas en:',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            _buildInfoItem(
              '🌡️ Clima actual',
              smartSchedule['reason'] ?? 'Condiciones normales',
            ),
            _buildInfoItem(
              '💧 Frecuencia de riego',
              'Cada ${smartSchedule["frequency_days"]} días (ajustado del estándar: ${smartSchedule["original_frequency"]} días)',
            ),
            _buildInfoItem(
              '⏰ Mejor hora',
              smartSchedule['best_time'] ?? '08:00',
            ),
            const SizedBox(height: 12),
            if (smartSchedule['tips'] != null &&
                (smartSchedule['tips'] as List).isNotEmpty) ...[
              Text(
                'Consejos:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(height: 4),
              ...(smartSchedule['tips'] as List).map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Text(
                    '• $tip',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Huerto'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.green.shade700,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sección de foto
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.green.shade200,
                          width: 2,
                        ),
                      ),
                      child: _selectedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                _selectedImage!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  size: 32,
                                  color: Colors.green.shade400,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Agregar foto',
                                  style: TextStyle(
                                    color: Colors.green.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Información básica
                Text(
                  'Información del huerto',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  controller: _nombreController,
                  labelText: 'Nombre del huerto',
                  prefixIcon: Icons.eco,
                  validator: Validators.required,
                ),
                const SizedBox(height: 16),

                // Tipo de huerto
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  decoration: InputDecoration(
                    labelText: 'Tipo de huerto',
                    prefixIcon: const Icon(Icons.home_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _huertoTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_typeDisplayNames[type] ?? type),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedType = value!);
                  },
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  controller: _descripcionController,
                  labelText: 'Descripción (opcional)',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 24),

                // Ubicación
                Text(
                  'Ubicación',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  controller: _ubicacionController,
                  labelText: 'Ubicación del huerto',
                  prefixIcon: Icons.location_on_outlined,
                  validator: Validators.required,
                  readOnly: _useCurrentLocation,
                ),
                const SizedBox(height: 12),

                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _getCurrentLocation,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Usar ubicación actual'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade100,
                    foregroundColor: Colors.green.shade700,
                    elevation: 0,
                  ),
                ),

                if (_useCurrentLocation) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Las notificaciones se ajustarán automáticamente según el clima de tu ubicación',
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Selección de planta
                Text(
                  'Planta a cultivar',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                ),
                const SizedBox(height: 16),

                Wrap(
                  spacing: 12,
                  children: _plantTypes.map((plant) {
                    final isSelected = _selectedPlant == plant;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedPlant = plant);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.green.shade700
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.green.shade700
                                : Colors.green.shade200,
                          ),
                        ),
                        child: Text(
                          _plantDisplayNames[plant] ?? plant,
                          style: TextStyle(
                            color:
                                isSelected ? Colors.white : Colors.green.shade700,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                if (_selectedPlant != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.auto_awesome,
                                color: Colors.amber.shade600, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Sistema Inteligente',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getPlantInfo(_selectedPlant!),
                          style: TextStyle(color: Colors.green.shade600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '✨ Las notificaciones de riego y fertilización se ajustarán automáticamente según el clima actual.',
                          style: TextStyle(
                            color: Colors.amber.shade700,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Botón de crear
                CustomButton(
                  text: 'Crear Huerto Inteligente',
                  onPressed: _isLoading ? null : _createHuerto,
                  isLoading: _isLoading,
                  icon: Icons.auto_awesome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getPlantInfo(String plant) {
    final plantsInfo =
        Provider.of<DatabaseService>(context, listen: false).getPlantsInfo();
    final info = plantsInfo[plant];
    if (info != null) {
      return info['descripcion'] ?? 'Sin información disponible';
    }
    return 'Sin información disponible';
  }
}