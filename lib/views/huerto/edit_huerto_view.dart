import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../models/huerto_model.dart';
import '../../services/database_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../utils/validators.dart';

class EditHuertoView extends StatefulWidget {
  final HuertoModel huerto;

  const EditHuertoView({Key? key, required this.huerto}) : super(key: key);

  @override
  State<EditHuertoView> createState() => _EditHuertoViewState();
}

class _EditHuertoViewState extends State<EditHuertoView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreController;
  late TextEditingController _ubicacionController;
  late TextEditingController _descripcionController;

  File? _selectedImage;
  String? _currentImageUrl;
  late String _selectedType;
  late bool _notificacionesActivadas;
  bool _isLoading = false;

  final List<String> _huertoTypes = ['interior', 'exterior', 'balcon'];

  final Map<String, String> _typeDisplayNames = {
    'interior': 'Interior',
    'exterior': 'Exterior',
    'balcon': 'Balcón',
  };

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(text: widget.huerto.nombre);
    _ubicacionController = TextEditingController(text: widget.huerto.ubicacion);
    _descripcionController =
        TextEditingController(text: widget.huerto.descripcion ?? '');
    _selectedType = widget.huerto.tipo;
    _notificacionesActivadas = widget.huerto.notificacionesActivadas;
    _currentImageUrl = widget.huerto.fotoHuerto;
  }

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
    if (_selectedImage == null) return _currentImageUrl;

    try {
      // Eliminar imagen anterior si existe
      if (_currentImageUrl != null &&
          _currentImageUrl!.contains('firebasestorage')) {
        try {
          final oldRef = FirebaseStorage.instance.refFromURL(_currentImageUrl!);
          await oldRef.delete();
        } catch (e) {
          debugPrint('Error eliminando imagen anterior: $e');
        }
      }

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
      return _currentImageUrl;
    }
  }

  Future<void> _updateHuerto() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final String? imageUrl = await _uploadHuertoImage();
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);

      final updatedHuerto = widget.huerto.copyWith(
        nombre: _nombreController.text.trim(),
        ubicacion: _ubicacionController.text.trim(),
        descripcion: _descripcionController.text.trim().isEmpty
            ? null
            : _descripcionController.text.trim(),
        tipo: _selectedType,
        notificacionesActivadas: _notificacionesActivadas,
        fotoHuerto: imageUrl,
      );

      await databaseService.updateHuerto(updatedHuerto);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Huerto actualizado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, updatedHuerto);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar huerto: $e'),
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

  Future<void> _deleteHuerto() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Huerto'),
        content: Text(
            '¿Estás seguro de que quieres eliminar "${widget.huerto.nombre}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        final databaseService =
            Provider.of<DatabaseService>(context, listen: false);

        // Eliminar imagen si existe
        if (_currentImageUrl != null &&
            _currentImageUrl!.contains('firebasestorage')) {
          try {
            final ref = FirebaseStorage.instance.refFromURL(_currentImageUrl!);
            await ref.delete();
          } catch (e) {
            debugPrint('Error eliminando imagen: $e');
          }
        }

        await databaseService.deleteHuerto(widget.huerto.id!);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Huerto eliminado'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
          Navigator.pop(context); // Volver a la pantalla principal
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar: $e'),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Huerto'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.green.shade700,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _isLoading ? null : _deleteHuerto,
          ),
        ],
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
                        : _currentImageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  _currentImageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.camera_alt_outlined,
                                          size: 32,
                                          color: Colors.green.shade400,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Cambiar foto',
                                          style: TextStyle(
                                            color: Colors.green.shade600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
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

              CustomTextField(
                controller: _ubicacionController,
                labelText: 'Ubicación del huerto',
                prefixIcon: Icons.location_on_outlined,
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

              // Switch de notificaciones
              Card(
                child: SwitchListTile(
                  title: const Text('Notificaciones'),
                  subtitle:
                      const Text('Recibir recordatorios de riego y cuidados'),
                  value: _notificacionesActivadas,
                  onChanged: (value) {
                    setState(() => _notificacionesActivadas = value);
                  },
                  activeColor: Colors.green.shade700,
                  secondary: Icon(
                    Icons.notifications_outlined,
                    color: Colors.green.shade700,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Botón de guardar
              CustomButton(
                text: 'Guardar Cambios',
                onPressed: _isLoading ? null : _updateHuerto,
                isLoading: _isLoading,
                icon: Icons.save,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
