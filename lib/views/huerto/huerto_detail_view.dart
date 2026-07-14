import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../models/huerto_model.dart';
import '../../services/database_service.dart';
import '../../services/weather_service.dart';
import '../../services/notification_service.dart';
import '../../services/smart_notification_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/photo_gallery.dart';
import '../../widgets/smart_watering_card.dart';
import 'add_plant_dialog.dart';
import 'add_note_dialog.dart';
import 'edit_huerto_view.dart';

class HuertoDetailView extends StatefulWidget {
  final HuertoModel huerto;

  const HuertoDetailView({Key? key, required this.huerto}) : super(key: key);

  @override
  State<HuertoDetailView> createState() => _HuertoDetailViewState();
}

class _HuertoDetailViewState extends State<HuertoDetailView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late HuertoModel _huerto;
  Map<String, dynamic>? _weatherData;
  bool _isLoadingWeather = false;
  List<String> _galleryImages = [];
  bool _isLoadingImages = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _huerto = widget.huerto;
    _loadWeatherData();
    _loadGalleryImages();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWeatherData() async {
    if (_huerto.latitud == null || _huerto.longitud == null) return;

    setState(() => _isLoadingWeather = true);

    try {
      final weatherService =
          Provider.of<WeatherService>(context, listen: false);
      final data = await weatherService.getWeatherByCoordinates(
        _huerto.latitud!,
        _huerto.longitud!,
      );
      setState(() => _weatherData = data);
    } catch (e) {
      debugPrint('Error cargando clima: $e');
    } finally {
      setState(() => _isLoadingWeather = false);
    }
  }

  Future<void> _loadGalleryImages() async {
    setState(() => _isLoadingImages = true);

    try {
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      final images = await databaseService.getHuertoGallery(_huerto.id!);
      setState(() => _galleryImages = images);
    } catch (e) {
      debugPrint('Error cargando galería: $e');
    } finally {
      setState(() => _isLoadingImages = false);
    }
  }

  Future<void> _addPhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() => _isLoadingImages = true);

        // Subir imagen a Firebase Storage
        final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final Reference storageRef = FirebaseStorage.instance
            .ref()
            .child('huertos-gallery/${_huerto.id}/$fileName');

        final File imageFile = File(image.path);
        final UploadTask uploadTask = storageRef.putFile(imageFile);
        final TaskSnapshot snapshot = await uploadTask;
        final String downloadUrl = await snapshot.ref.getDownloadURL();

        // Guardar referencia en base de datos
        final databaseService =
            Provider.of<DatabaseService>(context, listen: false);
        await databaseService.addPhotoToHuerto(_huerto.id!, downloadUrl);

        setState(() {
          _galleryImages.add(downloadUrl);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto agregada exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al agregar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoadingImages = false);
    }
  }

  Future<void> _deletePhoto(String photoUrl) async {
    try {
      // Confirmar eliminación
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminar foto'),
          content:
              const Text('¿Estás seguro de que quieres eliminar esta foto?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        setState(() => _isLoadingImages = true);

        // Eliminar de Firebase Storage
        if (photoUrl.contains('firebasestorage.googleapis.com')) {
          final storageRef = FirebaseStorage.instance.refFromURL(photoUrl);
          await storageRef.delete();
        }

        // Eliminar referencia de base de datos
        final databaseService =
            Provider.of<DatabaseService>(context, listen: false);
        await databaseService.removePhotoFromHuerto(_huerto.id!, photoUrl);

        setState(() {
          _galleryImages.remove(photoUrl);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto eliminada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoadingImages = false);
    }
  }

  void _showAddPlantDialog() {
    showDialog(
      context: context,
      builder: (context) => AddPlantDialog(
        huerto: _huerto,
        onPlantAdded: (PlantaModel planta) async {
          final databaseService =
              Provider.of<DatabaseService>(context, listen: false);

          setState(() {
            _huerto = _huerto.copyWith(
              plantas: [..._huerto.plantas, planta],
            );
          });

          await databaseService.updateHuerto(_huerto);

          // Actualizar notificaciones inteligentes
          final smartService = SmartNotificationService();
          await smartService.scheduleSmartNotifications(
            huerto: _huerto,
            forceUpdate: true,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Planta agregada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showAddNoteDialog() {
    showDialog(
      context: context,
      builder: (context) => AddNoteDialog(
        huertoId: _huerto.id!,
        onNoteAdded: (NotaModel nota) {
          setState(() {
            _huerto = _huerto.copyWith(
              notas: [..._huerto.notas, nota],
            );
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nota agregada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 250,
              floating: false,
              pinned: true,
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  _huerto.nombre,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 3,
                        color: Colors.black45,
                      ),
                    ],
                  ),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_huerto.fotoHuerto != null)
                      Image.network(
                        _huerto.fotoHuerto!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.green.shade300,
                            child: const Icon(
                              Icons.eco,
                              size: 80,
                              color: Colors.white30,
                            ),
                          );
                        },
                      )
                    else
                      Container(
                        color: Colors.green.shade300,
                        child: const Icon(
                          Icons.eco,
                          size: 80,
                          color: Colors.white30,
                        ),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final updatedHuerto = await Navigator.push<HuertoModel>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditHuertoView(huerto: _huerto),
                      ),
                    );

                    if (updatedHuerto != null) {
                      setState(() {
                        _huerto = updatedHuerto;
                      });
                    }
                  },
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  // Información básica y clima
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.white,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoChip(
                                Icons.location_on,
                                _huerto.ubicacion,
                                Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildInfoChip(
                              _getTypeIcon(_huerto.tipo),
                              _huerto.tipo.substring(0, 1).toUpperCase() +
                                  _huerto.tipo.substring(1),
                              Colors.green,
                            ),
                          ],
                        ),
                        if (_weatherData != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildWeatherInfo(
                                  Icons.thermostat,
                                  '${_weatherData!['temperature'].toStringAsFixed(1)}°C',
                                  'Temp',
                                ),
                                _buildWeatherInfo(
                                  Icons.water_drop,
                                  '${_weatherData!['humidity']}%',
                                  'Humedad',
                                ),
                                _buildWeatherInfo(
                                  Icons.cloud,
                                  _weatherData!['description'],
                                  'Estado',
                                ),
                              ],
                            ),
                          ),
                        ] else if (_isLoadingWeather)
                          const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                  // TabBar
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabController,
                      labelColor: Colors.green.shade700,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.green.shade700,
                      tabs: const [
                        Tab(icon: Icon(Icons.eco), text: 'Plantas'),
                        Tab(icon: Icon(Icons.photo_library), text: 'Galería'),
                        Tab(icon: Icon(Icons.note), text: 'Notas'),
                        Tab(icon: Icon(Icons.info), text: 'Info'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
        body: SafeArea(
          top: false,
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab Plantas
              _buildPlantasTab(),
              // Tab Galería
              _buildGalleryTab(),
              // Tab Notas
              _buildNotasTab(),
              // Tab Info
              _buildInfoTab(),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildPlantasTab() {
    if (_huerto.plantas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.eco_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No hay plantas en este huerto',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _showAddPlantDialog,
              icon: const Icon(Icons.add),
              label: const Text('Agregar planta'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _huerto.plantas.length + 1, // +1 para el SmartWateringCard
      itemBuilder: (context, index) {
        // Mostrar el SmartWateringCard primero
        if (index == 0 && _huerto.plantas.isNotEmpty) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SmartWateringCard(
              huerto: _huerto,
              planta:
                  _huerto.plantas[0], // Usar la primera planta como referencia
            ),
          );
        }

        final plantIndex = index - 1;
        final planta = _huerto.plantas[plantIndex];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Text(
                _getPlantEmoji(planta.nombre),
                style: const TextStyle(fontSize: 24),
              ),
            ),
            title: Text(
              planta.nombre,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estado: ${planta.estado}'),
                if (planta.descripcion != null &&
                    planta.descripcion!.isNotEmpty)
                  Text(
                    planta.descripcion!,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        fontStyle: FontStyle.italic),
                  ),
                Text(
                  'Sembrada: ${_formatDate(planta.fechaSiembra)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                if (planta.ultimoRiego != null)
                  Row(
                    children: [
                      Icon(Icons.water_drop,
                          size: 12, color: Colors.blue.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Último riego: ${_formatDate(planta.ultimoRiego!)}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.blue.shade600),
                      ),
                    ],
                  ),
                if (planta.ultimoFertilizante != null)
                  Row(
                    children: [
                      Icon(Icons.eco, size: 12, color: Colors.green.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Último fertilizante: ${_formatDate(planta.ultimoFertilizante!)}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.green.shade600),
                      ),
                    ],
                  ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'water') {
                  _updatePlantWatering(plantIndex);
                } else if (value == 'fertilize') {
                  _updatePlantFertilizer(plantIndex);
                } else if (value == 'delete') {
                  _deletePlant(plantIndex);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'water',
                  child: Row(
                    children: [
                      Icon(Icons.water_drop, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Regar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'fertilize',
                  child: Row(
                    children: [
                      Icon(Icons.eco, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Fertilizar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Eliminar'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGalleryTab() {
    final allImages = [
      if (_huerto.fotoHuerto != null) _huerto.fotoHuerto!,
      ..._galleryImages,
    ];

    if (allImages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No hay fotos en la galería',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addPhoto,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Agregar foto'),
            ),
          ],
        ),
      );
    }

    return _isLoadingImages
        ? const Center(child: CircularProgressIndicator())
        : PhotoGallery(
            images: allImages,
            onAddPhoto: _addPhoto,
            onDeletePhoto: (url) {
              if (url != _huerto.fotoHuerto) {
                _deletePhoto(url);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No puedes eliminar la foto principal'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
          );
  }

  Widget _buildNotasTab() {
    if (_huerto.notas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.note_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No hay notas en este huerto',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _showAddNoteDialog,
              icon: const Icon(Icons.add),
              label: const Text('Agregar nota'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _huerto.notas.length,
      itemBuilder: (context, index) {
        final nota = _huerto.notas[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.amber.shade100,
              child: Icon(
                Icons.note,
                color: Colors.amber.shade700,
              ),
            ),
            title: Text(
              nota.titulo,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nota.contenido),
                const SizedBox(height: 4),
                Text(
                  _formatDate(nota.fecha),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteNote(index),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoSection(
            'Información General',
            [
              _buildInfoRow('Tipo', _huerto.tipo),
              _buildInfoRow('Ubicación', _huerto.ubicacion),
              _buildInfoRow('Creado', _formatDate(_huerto.fechaCreacion)),
              if (_huerto.descripcion != null &&
                  _huerto.descripcion!.isNotEmpty)
                _buildInfoRow('Descripción', _huerto.descripcion!),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoSection(
            'Estadísticas',
            [
              _buildInfoRow('Total de plantas', '${_huerto.plantas.length}'),
              _buildInfoRow('Total de notas', '${_huerto.notas.length}'),
              _buildInfoRow('Fotos en galería', '${_galleryImages.length + 1}'),
              _buildInfoRow(
                'Notificaciones',
                _huerto.notificacionesActivadas ? 'Activadas' : 'Desactivadas',
              ),
            ],
          ),
          if (_huerto.latitud != null && _huerto.longitud != null) ...[
            const SizedBox(height: 16),
            _buildInfoSection(
              'Ubicación GPS',
              [
                _buildInfoRow('Latitud', _huerto.latitud!.toStringAsFixed(6)),
                _buildInfoRow('Longitud', _huerto.longitud!.toStringAsFixed(6)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget? _buildFAB() {
    switch (_tabController.index) {
      case 0: // Plantas
        return FloatingActionButton(
          onPressed: _showAddPlantDialog,
          backgroundColor: Colors.green.shade700,
          child: const Icon(Icons.add),
        );
      case 1: // Galería
        return FloatingActionButton(
          onPressed: _addPhoto,
          backgroundColor: Colors.green.shade700,
          child: const Icon(Icons.add_a_photo),
        );
      case 2: // Notas
        return FloatingActionButton(
          onPressed: _showAddNoteDialog,
          backgroundColor: Colors.green.shade700,
          child: const Icon(Icons.note_add),
        );
      default:
        return null;
    }
  }

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherInfo(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue.shade600, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade700,
            fontSize: 13,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.blue.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green.shade700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getTypeIcon(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'exterior':
        return Icons.park;
      case 'balcon':
        return Icons.balcony;
      default:
        return Icons.home;
    }
  }

  String _getPlantEmoji(String plantName) {
    switch (plantName.toLowerCase()) {
      case 'tomate':
        return '🍅';
      case 'papa':
        return '🥔';
      case 'limon':
        return '🍋';
      default:
        return '🌱';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hoy';
    } else if (difference.inDays == 1) {
      return 'Ayer';
    } else if (difference.inDays < 7) {
      return 'Hace ${difference.inDays} días';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> _updatePlantWatering(int index) async {
    try {
      final updatedPlant = _huerto.plantas[index].copyWith(
        ultimoRiego: DateTime.now(),
      );

      final updatedPlants = List<PlantaModel>.from(_huerto.plantas);
      updatedPlants[index] = updatedPlant;

      setState(() {
        _huerto = _huerto.copyWith(plantas: updatedPlants);
      });

      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      await databaseService.updateHuerto(_huerto);

      // Registrar actividad
      await databaseService.logPlantCareActivity(
        huertoId: _huerto.id!,
        plantName: updatedPlant.nombre,
        activityType: 'watering',
        details: {'date': DateTime.now().toIso8601String()},
      );

      // NUEVO: Reprogramar notificaciones después del riego
      final notificationService = NotificationService();
      final plantsInfo = databaseService.getPlantsInfo();
      final plantInfo = plantsInfo[updatedPlant.nombre.toLowerCase()];

      if (plantInfo != null) {
        await notificationService.rescheduleAfterWatering(
          huertoId: _huerto.id!,
          huertoName: _huerto.nombre,
          plantName: updatedPlant.nombre,
          plantSowingDate: updatedPlant.fechaSiembra,
          wateringDate: DateTime.now(),
          plantInfo: plantInfo,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Planta regada y notificaciones actualizadas'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updatePlantFertilizer(int index) async {
    try {
      final updatedPlant = _huerto.plantas[index].copyWith(
        ultimoFertilizante: DateTime.now(),
      );

      final updatedPlants = List<PlantaModel>.from(_huerto.plantas);
      updatedPlants[index] = updatedPlant;

      setState(() {
        _huerto = _huerto.copyWith(plantas: updatedPlants);
      });

      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      await databaseService.updateHuerto(_huerto);

      // Registrar actividad
      await databaseService.logPlantCareActivity(
        huertoId: _huerto.id!,
        plantName: updatedPlant.nombre,
        activityType: 'fertilizing',
        details: {'date': DateTime.now().toIso8601String()},
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fertilizante aplicado'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deletePlant(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar planta'),
        content: Text('¿Eliminar ${_huerto.plantas[index].nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final updatedPlants = List<PlantaModel>.from(_huerto.plantas);
        updatedPlants.removeAt(index);

        setState(() {
          _huerto = _huerto.copyWith(plantas: updatedPlants);
        });

        final databaseService =
            Provider.of<DatabaseService>(context, listen: false);
        await databaseService.updateHuerto(_huerto);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Planta eliminada'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteNote(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar nota'),
        content: const Text('¿Estás seguro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final updatedNotes = List<NotaModel>.from(_huerto.notas);
        updatedNotes.removeAt(index);

        setState(() {
          _huerto = _huerto.copyWith(notas: updatedNotes);
        });

        final databaseService =
            Provider.of<DatabaseService>(context, listen: false);
        await databaseService.updateHuerto(_huerto);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nota eliminada'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
