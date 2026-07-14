import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../models/huerto_model.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Crear perfil de usuario
  Future<void> createUserProfile(UserModel user) async {
    await _firestore.collection('usuarios').doc(user.uid).set(user.toMap());
  }

  // Obtener perfil de usuario
  Future<UserModel?> getUserProfile(String uid) async {
    DocumentSnapshot doc =
        await _firestore.collection('usuarios').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  // Actualizar perfil de usuario
  Future<void> updateUserProfile(UserModel user) async {
    await _firestore.collection('usuarios').doc(user.uid).update(user.toMap());
  }

  // Crear huerto
  Future<String> createHuerto(HuertoModel huerto) async {
    DocumentReference docRef =
        await _firestore.collection('huertos').add(huerto.toMap());
    return docRef.id;
  }

  // Obtener huertos del usuario actual
  Stream<List<HuertoModel>> getUserHuertos() {
    String? uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    return _firestore
        .collection('huertos')
        .where('creado_por', isEqualTo: uid)
        .orderBy('fecha_creacion', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id;
        return HuertoModel.fromMap(data);
      }).toList();
    });
  }

  // Obtener huerto por ID
  Future<HuertoModel?> getHuerto(String huertoId) async {
    DocumentSnapshot doc =
        await _firestore.collection('huertos').doc(huertoId).get();
    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;
      return HuertoModel.fromMap(data);
    }
    return null;
  }

  // Actualizar huerto
  Future<void> updateHuerto(HuertoModel huerto) async {
    await _firestore
        .collection('huertos')
        .doc(huerto.id)
        .update(huerto.toMap());
  }

  // Eliminar huerto
  Future<void> deleteHuerto(String huertoId) async {
    await _firestore.collection('huertos').doc(huertoId).delete();
  }

  // Agregar nota a huerto
  Future<void> addNotaToHuerto(
      String huertoId, Map<String, dynamic> nota) async {
    await _firestore.collection('huertos').doc(huertoId).update({
      'notas': FieldValue.arrayUnion([nota])
    });
  }

  // Guardar datos del clima
  Future<void> saveClimateData(
      String ciudad, Map<String, dynamic> climateData) async {
    await _firestore.collection('clima').add({
      'ciudad': ciudad,
      'temperatura': climateData['temperature'],
      'humedad': climateData['humidity'],
      'precipitacion': climateData['precipitation'],
      'fecha': FieldValue.serverTimestamp(),
    });
  }

  // Obtener datos del clima más recientes
  Future<Map<String, dynamic>?> getLatestClimateData(String ciudad) async {
    QuerySnapshot query = await _firestore
        .collection('clima')
        .where('ciudad', isEqualTo: ciudad)
        .orderBy('fecha', descending: true)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.data() as Map<String, dynamic>;
    }
    return null;
  }

  // NUEVAS FUNCIONES AGREGADAS

  // Obtener galería de fotos del huerto
  Future<List<String>> getHuertoGallery(String huertoId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('huertos')
          .doc(huertoId)
          .collection('gallery')
          .doc('photos')
          .get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return List<String>.from(data['urls'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error getting gallery: $e');
      return [];
    }
  }

  // Agregar foto a la galería del huerto
  Future<void> addPhotoToHuerto(String huertoId, String photoUrl) async {
    await _firestore
        .collection('huertos')
        .doc(huertoId)
        .collection('gallery')
        .doc('photos')
        .set({
      'urls': FieldValue.arrayUnion([photoUrl]),
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Eliminar foto de la galería del huerto
  Future<void> removePhotoFromHuerto(String huertoId, String photoUrl) async {
    await _firestore
        .collection('huertos')
        .doc(huertoId)
        .collection('gallery')
        .doc('photos')
        .update({
      'urls': FieldValue.arrayRemove([photoUrl]),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Obtener configuración de notificaciones del usuario
  Future<Map<String, dynamic>?> getUserNotificationSettings(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('usuarios')
          .doc(uid)
          .collection('settings')
          .doc('notifications')
          .get();

      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }

      // Retornar configuración por defecto
      return {
        'globalEnabled': true,
        'wateringTime': '08:00',
        'fertilizerTime': '09:00',
        'weatherAlerts': true,
        'reminderDaysBefore': 1,
      };
    } catch (e) {
      print('Error getting notification settings: $e');
      return null;
    }
  }

  // Actualizar configuración de notificaciones del usuario
  Future<void> updateUserNotificationSettings(
    String uid,
    Map<String, dynamic> settings,
  ) async {
    await _firestore
        .collection('usuarios')
        .doc(uid)
        .collection('settings')
        .doc('notifications')
        .set({
      ...settings,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Registrar actividad de cuidado (riego, fertilizante, etc.)
  Future<void> logPlantCareActivity({
    required String huertoId,
    required String plantName,
    required String activityType,
    Map<String, dynamic>? details,
  }) async {
    await _firestore
        .collection('huertos')
        .doc(huertoId)
        .collection('care_log')
        .add({
      'plant_name': plantName,
      'activity_type': activityType,
      'details': details ?? {},
      'timestamp': FieldValue.serverTimestamp(),
      'user_id': _auth.currentUser?.uid,
    });
  }

  // Obtener historial de cuidados
  Stream<List<Map<String, dynamic>>> getPlantCareHistory(
    String huertoId, {
    String? plantName,
    int limit = 50,
  }) {
    Query query = _firestore
        .collection('huertos')
        .doc(huertoId)
        .collection('care_log')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (plantName != null) {
      query = query.where('plant_name', isEqualTo: plantName);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  // Obtener estadísticas del huerto
  Future<Map<String, dynamic>> getHuertoStatistics(String huertoId) async {
    try {
      final huerto = await getHuerto(huertoId);
      if (huerto == null) return {};

      // Obtener logs de cuidado
      QuerySnapshot careSnapshot = await _firestore
          .collection('huertos')
          .doc(huertoId)
          .collection('care_log')
          .get();

      int totalWaterings = 0;
      int totalFertilizations = 0;
      Map<String, int> plantActivities = {};

      for (var doc in careSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final activityType = data['activity_type'];
        final plantName = data['plant_name'];

        if (activityType == 'watering') totalWaterings++;
        if (activityType == 'fertilizing') totalFertilizations++;

        plantActivities[plantName] = (plantActivities[plantName] ?? 0) + 1;
      }

      return {
        'total_plants': huerto.plantas.length,
        'total_notes': huerto.notas.length,
        'total_waterings': totalWaterings,
        'total_fertilizations': totalFertilizations,
        'plant_activities': plantActivities,
        'days_since_creation':
            DateTime.now().difference(huerto.fechaCreacion).inDays,
        'most_active_plant': plantActivities.isNotEmpty
            ? plantActivities.entries
                .reduce((a, b) => a.value > b.value ? a : b)
                .key
            : null,
      };
    } catch (e) {
      print('Error getting statistics: $e');
      return {};
    }
  }

  // Información de plantas mejorada con más detalles
  Map<String, Map<String, dynamic>> getPlantsInfo() {
    return {
      'tomate': {
        'nombre': 'Tomate',
        'riego_frecuencia_dias': 2,
        'riego_cantidad': '250-500 ml',
        'riego_hora': 'Temprano en la mañana',
        'riego_tips': 'Evita mojar las hojas para prevenir enfermedades',
        'temp_min': 18,
        'temp_max': 30,
        'humedad_min': 60,
        'humedad_max': 80,
        'luz_solar': '6-8 horas diarias',
        'tipo_suelo': 'Franco arenoso, bien drenado',
        'descripcion':
            'Los tomates necesitan riego regular y mucha luz solar. Son sensibles al frío y prosperan en climas cálidos.',
        'fertilizante_frecuencia_dias': 14,
        'fertilizante_tipo': 'NPK 10-10-10',
        'fertilizante_cantidad': '50-100g por planta',
        'fertilizante_tips': 'Reduce el nitrógeno cuando aparezcan flores',
        'plagas_comunes': ['Pulgones', 'Mosca blanca', 'Gusano del tomate'],
        'enfermedades_comunes': [
          'Tizón tardío',
          'Mildiu',
          'Podredumbre apical'
        ],
        'prevencion':
            'Rotación de cultivos, buena ventilación, eliminar hojas enfermas',
      },
      'papa': {
        'nombre': 'Papa',
        'riego_frecuencia_dias': 3,
        'riego_cantidad': '300-600 ml',
        'riego_hora': 'Mañana o tarde',
        'riego_tips':
            'Mantén el suelo uniformemente húmedo durante la formación de tubérculos',
        'temp_min': 15,
        'temp_max': 25,
        'humedad_min': 70,
        'humedad_max': 85,
        'luz_solar': '6 horas mínimo',
        'tipo_suelo': 'Suelo suelto, rico en materia orgánica',
        'descripcion':
            'Las papas prefieren climas frescos y suelo húmedo. Requieren aporque regular para proteger los tubérculos.',
        'fertilizante_frecuencia_dias': 21,
        'fertilizante_tipo': 'NPK 10-20-20',
        'fertilizante_cantidad': '80-120g por planta',
        'fertilizante_tips':
            'El potasio es crucial para el desarrollo de tubérculos',
        'plagas_comunes': [
          'Escarabajo de la papa',
          'Polilla de la papa',
          'Gusanos cortadores'
        ],
        'enfermedades_comunes': ['Tizón tardío', 'Sarna común', 'Rizoctonia'],
        'prevencion':
            'Usar semilla certificada, aporque regular, rotación de cultivos',
      },
      'limon': {
        'nombre': 'Limón',
        'riego_frecuencia_dias': 4,
        'riego_cantidad': '500-2000 ml según tamaño',
        'riego_hora': 'Mañana temprano',
        'riego_tips':
            'Riega profundamente pero permite que el suelo se seque entre riegos',
        'temp_min': 20,
        'temp_max': 35,
        'humedad_min': 50,
        'humedad_max': 70,
        'luz_solar': '8 horas de sol directo',
        'tipo_suelo': 'Bien drenado, ligeramente ácido',
        'descripcion':
            'Los limones necesitan mucho sol y riego moderado. Son sensibles a las heladas y requieren protección en invierno.',
        'fertilizante_frecuencia_dias': 30,
        'fertilizante_tipo': 'Fertilizante cítrico especializado',
        'fertilizante_cantidad': '100-200g por árbol joven',
        'fertilizante_tips':
            'Aplica hierro quelado si las hojas se tornan amarillas',
        'plagas_comunes': ['Minador de hojas', 'Cochinilla', 'Pulgón negro'],
        'enfermedades_comunes': [
          'Gomosis',
          'Antracnosis',
          'Tristeza de los cítricos'
        ],
        'prevencion':
            'Poda sanitaria, control de hormigas, aplicación de aceite mineral',
      },
    };
  }

  /// Actualizar fecha de último riego de una planta
Future<void> updatePlantWatering(String huertoId, int plantIndex) async {
  try {
    final huerto = await getHuerto(huertoId);
    if (huerto == null) return;
    
    // Crear copia de la planta con fecha de riego actualizada
    final updatedPlant = huerto.plantas[plantIndex].copyWith(
      ultimoRiego: DateTime.now(),
    );
    
    // Crear nueva lista de plantas
    final updatedPlants = List<PlantaModel>.from(huerto.plantas);
    updatedPlants[plantIndex] = updatedPlant;
    
    // Actualizar huerto
    final updatedHuerto = huerto.copyWith(plantas: updatedPlants);
    await updateHuerto(updatedHuerto);
    
    // Registrar actividad
    await logPlantCareActivity(
      huertoId: huertoId,
      plantName: updatedPlant.nombre,
      activityType: 'watering',
      details: {
        'timestamp': DateTime.now().toIso8601String(),
        'method': 'manual',
      },
    );
    
    print('✅ Riego registrado para ${updatedPlant.nombre}');
  } catch (e) {
    print('❌ Error registrando riego: $e');
  }
}

/// Actualizar fecha de último fertilizante de una planta
Future<void> updatePlantFertilizing(String huertoId, int plantIndex) async {
  try {
    final huerto = await getHuerto(huertoId);
    if (huerto == null) return;
    
    // Crear copia de la planta con fecha de fertilizante actualizada
    final updatedPlant = huerto.plantas[plantIndex].copyWith(
      ultimoFertilizante: DateTime.now(),
    );
    
    // Crear nueva lista de plantas
    final updatedPlants = List<PlantaModel>.from(huerto.plantas);
    updatedPlants[plantIndex] = updatedPlant;
    
    // Actualizar huerto
    final updatedHuerto = huerto.copyWith(plantas: updatedPlants);
    await updateHuerto(updatedHuerto);
    
    // Registrar actividad
    await logPlantCareActivity(
      huertoId: huertoId,
      plantName: updatedPlant.nombre,
      activityType: 'fertilizing',
      details: {
        'timestamp': DateTime.now().toIso8601String(),
        'method': 'manual',
      },
    );
    
    print('✅ Fertilización registrada para ${updatedPlant.nombre}');
  } catch (e) {
    print('❌ Error registrando fertilización: $e');
  }
}
}