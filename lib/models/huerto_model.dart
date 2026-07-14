class HuertoModel {
  final String? id;
  final String nombre;
  final String ubicacion;
  final String? descripcion;
  final String tipo;
  final String creadoPor;
  final DateTime fechaCreacion;
  final bool notificacionesActivadas;
  final String? fotoHuerto;
  final List<PlantaModel> plantas;
  final List<NotaModel> notas;
  final double? latitud;
  final double? longitud;

  HuertoModel({
    this.id,
    required this.nombre,
    required this.ubicacion,
    this.descripcion,
    this.tipo = 'interior',
    required this.creadoPor,
    required this.fechaCreacion,
    this.notificacionesActivadas = true,
    this.fotoHuerto,
    this.plantas = const [],
    this.notas = const [],
    this.latitud,
    this.longitud,
  });

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'ubicacion': ubicacion,
      'descripcion': descripcion,
      'tipo': tipo,
      'creado_por': creadoPor,
      'fecha_creacion': fechaCreacion.toIso8601String(),
      'notificaciones_activadas': notificacionesActivadas,
      'foto_huerto': fotoHuerto,
      'plantas': plantas.map((p) => p.toMap()).toList(),
      'notas': notas.map((n) => n.toMap()).toList(),
      'latitud': latitud,
      'longitud': longitud,
    };
  }

  factory HuertoModel.fromMap(Map<String, dynamic> map) {
    return HuertoModel(
      id: map['id'],
      nombre: map['nombre'] ?? '',
      ubicacion: map['ubicacion'] ?? '',
      descripcion: map['descripcion'],
      tipo: map['tipo'] ?? 'interior',
      creadoPor: map['creado_por'] ?? '',
      fechaCreacion: DateTime.parse(map['fecha_creacion']),
      notificacionesActivadas: map['notificaciones_activadas'] ?? true,
      fotoHuerto: map['foto_huerto'],
      plantas:
          (map['plantas'] as List<dynamic>?)
              ?.map((p) => PlantaModel.fromMap(p))
              .toList() ??
          [],
      notas:
          (map['notas'] as List<dynamic>?)
              ?.map((n) => NotaModel.fromMap(n))
              .toList() ??
          [],
      latitud: map['latitud']?.toDouble(),
      longitud: map['longitud']?.toDouble(),
    );
  }

  HuertoModel copyWith({
    String? id,
    String? nombre,
    String? ubicacion,
    String? descripcion,
    String? tipo,
    String? creadoPor,
    DateTime? fechaCreacion,
    bool? notificacionesActivadas,
    String? fotoHuerto,
    List<PlantaModel>? plantas,
    List<NotaModel>? notas,
    double? latitud,
    double? longitud,
  }) {
    return HuertoModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      ubicacion: ubicacion ?? this.ubicacion,
      descripcion: descripcion ?? this.descripcion,
      tipo: tipo ?? this.tipo,
      creadoPor: creadoPor ?? this.creadoPor,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      notificacionesActivadas:
          notificacionesActivadas ?? this.notificacionesActivadas,
      fotoHuerto: fotoHuerto ?? this.fotoHuerto,
      plantas: plantas ?? this.plantas,
      notas: notas ?? this.notas,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
    );
  }
}

class PlantaModel {
  final String nombre;
  final DateTime fechaSiembra;
  final String estado;
  final String? descripcion;
  final String? fotoPlanta;
  final DateTime? ultimoRiego;
  final DateTime? ultimoFertilizante;

  PlantaModel({
    required this.nombre,
    required this.fechaSiembra,
    this.estado = 'creciendo',
    this.descripcion,
    this.fotoPlanta,
    this.ultimoRiego,
    this.ultimoFertilizante,
  });

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'fecha_siembra': fechaSiembra.toIso8601String(),
      'estado': estado,
      'descripcion': descripcion,
      'foto_planta': fotoPlanta,
      'ultimo_riego': ultimoRiego?.toIso8601String(),
      'ultimo_fertilizante': ultimoFertilizante?.toIso8601String(),
    };
  }

  factory PlantaModel.fromMap(Map<String, dynamic> map) {
    return PlantaModel(
      nombre: map['nombre'] ?? '',
      fechaSiembra: DateTime.parse(map['fecha_siembra']),
      estado: map['estado'] ?? 'creciendo',
      descripcion: map['descripcion'],
      fotoPlanta: map['foto_planta'],
      ultimoRiego: map['ultimo_riego'] != null
          ? DateTime.parse(map['ultimo_riego'])
          : null,
      ultimoFertilizante: map['ultimo_fertilizante'] != null
          ? DateTime.parse(map['ultimo_fertilizante'])
          : null,
    );
  }

  PlantaModel copyWith({
    String? nombre,
    DateTime? fechaSiembra,
    String? estado,
    String? descripcion,
    String? fotoPlanta,
    DateTime? ultimoRiego,
    DateTime? ultimoFertilizante,
  }) {
    return PlantaModel(
      nombre: nombre ?? this.nombre,
      fechaSiembra: fechaSiembra ?? this.fechaSiembra,
      estado: estado ?? this.estado,
      descripcion: descripcion ?? this.descripcion,
      fotoPlanta: fotoPlanta ?? this.fotoPlanta,
      ultimoRiego: ultimoRiego ?? this.ultimoRiego,
      ultimoFertilizante: ultimoFertilizante ?? this.ultimoFertilizante,
    );
  }
}

class NotaModel {
  final String id;
  final String titulo;
  final String contenido;
  final DateTime fecha;
  final String? foto;

  NotaModel({
    required this.id,
    required this.titulo,
    required this.contenido,
    required this.fecha,
    this.foto,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'contenido': contenido,
      'fecha': fecha.toIso8601String(),
      'foto': foto,
    };
  }

  factory NotaModel.fromMap(Map<String, dynamic> map) {
    return NotaModel(
      id: map['id'] ?? '',
      titulo: map['titulo'] ?? '',
      contenido: map['contenido'] ?? '',
      fecha: DateTime.parse(map['fecha']),
      foto: map['foto'],
    );
  }
}
