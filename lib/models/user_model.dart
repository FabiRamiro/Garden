import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String username;
  final String nombre;
  final String rol;
  final DateTime fechaRegistro;
  final String? fotoPerfil;
  final bool activo;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    required this.nombre,
    this.rol = 'usuario',
    required this.fechaRegistro,
    this.fotoPerfil,
    this.activo = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'nombre': nombre,
      'rol': rol,
      'fecha_registro': Timestamp.fromDate(fechaRegistro),
      'foto_perfil': fotoPerfil,
      'activo': activo,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      username: map['username'] ?? '',
      nombre: map['nombre'] ?? '',
      rol: map['rol'] ?? 'usuario',
      fechaRegistro: (map['fecha_registro'] as Timestamp).toDate(),
      fotoPerfil: map['foto_perfil'],
      activo: map['activo'] ?? true,
    );
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? username,
    String? nombre,
    String? rol,
    DateTime? fechaRegistro,
    String? fotoPerfil,
    bool? activo,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      username: username ?? this.username,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      activo: activo ?? this.activo,
    );
  }
}
