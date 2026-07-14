import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../utils/validators.dart';
import '../notification/notification_settings_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _imageController = TextEditingController();

  UserModel? _currentUser;
  File? _selectedImage;
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );

    final currentUser = authService.currentUser;
    if (currentUser != null) {
      final userProfile = await databaseService.getUserProfile(currentUser.uid);
      if (userProfile != null) {
        setState(() {
          _currentUser = userProfile;
          _nameController.text = userProfile.nombre;
          _usernameController.text = userProfile.username;
          _emailController.text = userProfile.email;
          _imageController.text = userProfile.fotoPerfil ?? '';
        });
      }
    }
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
      await _uploadImage();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al seleccionar imagen: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );

      if (_currentUser != null) {
        final updatedUser = _currentUser!.copyWith(
          nombre: _nameController.text.trim(),
          username: _usernameController.text.trim(),
          fotoPerfil: _imageController.text.trim(),
        );

        await databaseService.updateUserProfile(updatedUser);

        setState(() {
          _currentUser = updatedUser;
          _isEditing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al actualizar perfil: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadImage() async {
    if (_selectedImage == null) return;

    try {
      setState(() {
        _isLoading = true;
      });

      if (_currentUser?.fotoPerfil != null &&
          _currentUser!.fotoPerfil!.isNotEmpty) {
        await _deletePreviousImage(_currentUser!.fotoPerfil);
      }

      final storageRef = FirebaseStorage.instance.ref().child(
          'user-profile-picture/${DateTime.now().millisecondsSinceEpoch}.jpg');

      final uploadTask = storageRef.putFile(_selectedImage!);
      await uploadTask;

      String imageUrl = await storageRef.getDownloadURL();
      setState(() {
        _imageController.text = imageUrl;
        if (_currentUser != null) {
          _currentUser = _currentUser!.copyWith(fotoPerfil: imageUrl);
        }
      });

      await _updateProfile();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al subir imagen: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
        _selectedImage = null;
      });
    }
  }

  Future<void> _deletePreviousImage(String? imageUrl) async {
    if (imageUrl == null || imageUrl.isEmpty) return;

    try {
      // Verificar si la URL es de Firebase Storage
      if (imageUrl.contains('firebasestorage.googleapis.com')) {
        final storageRef = FirebaseStorage.instance.refFromURL(imageUrl);
        await storageRef.delete();
        print('Imagen previa eliminada exitosamente');
      }
    } catch (e) {
      print('Error al eliminar imagen previa: $e');
      // No mostramos error al usuario porque no es crítico
      // La nueva imagen se subirá correctamente de todos modos
    }
  }

  Future<void> _removeProfileImage() async {
    try {
      setState(() => _isLoading = true);

      // Eliminar la imagen de Firebase Storage
      if (_currentUser?.fotoPerfil != null &&
          _currentUser!.fotoPerfil!.isNotEmpty) {
        await _deletePreviousImage(_currentUser!.fotoPerfil);
      }

      // Actualizar el modelo del usuario para quitar la foto
      setState(() {
        _imageController.text = '';
        if (_currentUser != null) {
          _currentUser = _currentUser!.copyWith(fotoPerfil: '');
        }
        _selectedImage = null;
      });

      // Guardar los cambios en la base de datos
      await _updateProfile();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil eliminada exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showRemoveImageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar foto de perfil'),
        content: const Text(
            '¿Estás seguro de que quieres eliminar tu foto de perfil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _removeProfileImage();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final authService = Provider.of<AuthService>(
                context,
                listen: false,
              );
              await authService.signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            ),
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isEditing = false;
                  _selectedImage = null;
                  // Restaurar valores originales
                  if (_currentUser != null) {
                    _nameController.text = _currentUser!.nombre;
                    _usernameController.text = _currentUser!.username;
                    _imageController.text = _currentUser!.fotoPerfil ?? '';
                  }
                });
              },
            ),
        ],
      ),
      body: _currentUser == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Foto de perfil
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.green.shade100,
                          backgroundImage: _selectedImage != null
                              ? FileImage(_selectedImage!) as ImageProvider
                              : (_currentUser?.fotoPerfil != null &&
                                      _currentUser!.fotoPerfil!.isNotEmpty
                                  ? NetworkImage(_currentUser!.fotoPerfil!)
                                  : null),
                          child: (_selectedImage == null &&
                                  (_currentUser?.fotoPerfil == null ||
                                      _currentUser!.fotoPerfil!.isEmpty))
                              ? Icon(
                                  Icons.person,
                                  size: 60,
                                  color: Colors.green.shade400,
                                )
                              : null,
                        ),
                        if (_isEditing)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.green.shade700,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                ),
                                onPressed: _pickImage,
                              ),
                            ),
                          ),
                        if (_isEditing &&
                            _currentUser?.fotoPerfil != null &&
                            _currentUser!.fotoPerfil!.isNotEmpty)
                          Positioned(
                            bottom: 0,
                            left: 0,
                            child: Container(
                              decoration: BoxDecoration(
                                  color: Colors.red.shade700,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      width: 2, color: Colors.white)),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                onPressed: _showRemoveImageDialog,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Formulario de perfil
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        CustomTextField(
                          controller: _nameController,
                          labelText: 'Nombre completo',
                          prefixIcon: Icons.person,
                          readOnly: !_isEditing,
                          validator: _isEditing ? Validators.required : null,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: _usernameController,
                          labelText: 'Nombre de usuario',
                          prefixIcon: Icons.alternate_email,
                          readOnly: !_isEditing,
                          validator: _isEditing ? Validators.username : null,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: _emailController,
                          labelText: 'Correo electrónico',
                          prefixIcon: Icons.email,
                          readOnly: true, // El email no se puede cambiar
                        ),
                        const SizedBox(height: 32),
                        if (_isEditing) ...[
                          CustomButton(
                            text: 'Guardar cambios',
                            onPressed: _isLoading ? null : _updateProfile,
                            isLoading: _isLoading,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),

                  // Información adicional del perfil
                  if (!_isEditing) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Información de la cuenta',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildInfoRow('Rol', _currentUser!.rol),
                          _buildInfoRow(
                            'Fecha de registro',
                            _formatDate(_currentUser!.fechaRegistro),
                          ),
                          _buildInfoRow(
                            'Estado',
                            _currentUser!.activo ? 'Activo' : 'Inactivo',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Opciones adicionales (sin ayuda y soporte)
                    Column(
                      children: [
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.notifications,
                              color: Colors.blue.shade700,
                            ),
                          ),
                          title: const Text('Configurar notificaciones'),
                          subtitle: const Text(
                              'Administra tus recordatorios de riego y cuidados'),
                          trailing:
                              const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationSettingsView(),
                              ),
                            );
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.logout,
                              color: Colors.red.shade700,
                            ),
                          ),
                          title: Text(
                            'Cerrar sesión',
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                          subtitle: const Text('Salir de tu cuenta'),
                          trailing:
                              const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: _signOut,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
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
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.green.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.green.shade800)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
