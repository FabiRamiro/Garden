import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';
import '../../services/notification_service.dart';
import '../../services/smart_notification_service.dart';
import '../../services/auth_service.dart';
import '../../models/huerto_model.dart';
import '../../widgets/custom_button.dart';

class NotificationSettingsView extends StatefulWidget {
  const NotificationSettingsView({Key? key}) : super(key: key);

  @override
  State<NotificationSettingsView> createState() =>
      _NotificationSettingsViewState();
}

class _NotificationSettingsViewState extends State<NotificationSettingsView>
    with TickerProviderStateMixin {
  bool _globalNotifications = true;
  String _notificationMode = 'smart'; // 'smart' o 'manual'
  Map<String, bool> _huertoNotifications = {};
  Map<String, String> _huertoModes = {}; // Modo por huerto
  Map<String, Map<String, dynamic>> _notificationSchedules = {};
  Map<String, Map<String, dynamic>> _manualSchedules = {};
  bool _isLoading = true;
  List<HuertoModel> _huertos = [];

  // Controladores de animación
  late AnimationController _modeAnimationController;
  late Animation<double> _modeAnimation;

  // Horarios predefinidos
  final List<String> _wateringTimes = [
    '06:00',
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00'
  ];

  final List<String> _fertilizerTimes = [
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '16:00',
    '17:00',
    '18:00'
  ];

  // Frecuencias manuales
  final List<int> _wateringFrequencies = [1, 2, 3, 4, 5, 6, 7, 10, 14];
  final List<int> _fertilizerFrequencies = [7, 10, 14, 21, 30, 45, 60];

  @override
  void initState() {
    super.initState();
    _modeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _modeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _modeAnimationController, curve: Curves.easeInOut),
    );
    _loadSettings();
  }

  @override
  void dispose() {
    _modeAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);

      final user = authService.currentUser;
      if (user == null) return;

      // Cargar configuración de notificaciones del usuario
      final userSettings =
          await databaseService.getUserNotificationSettings(user.uid);

      // Cargar huertos
      final huertosStream = databaseService.getUserHuertos();
      huertosStream.listen((huertos) {
        setState(() {
          _huertos = huertos;
          for (var huerto in huertos) {
            _huertoNotifications[huerto.id!] = huerto.notificacionesActivadas;
            _huertoModes[huerto.id!] =
                userSettings?['mode_${huerto.id}'] ?? 'smart';

            _notificationSchedules[huerto.id!] = {
              'wateringTime': userSettings?['wateringTime'] ?? '08:00',
              'fertilizerTime': userSettings?['fertilizerTime'] ?? '09:00',
              'weatherAlerts': userSettings?['weatherAlerts'] ?? true,
              'reminderDaysBefore': userSettings?['reminderDaysBefore'] ?? 1,
            };

            _manualSchedules[huerto.id!] = {
              'wateringFrequency':
                  userSettings?['manual_watering_${huerto.id}'] ?? 3,
              'fertilizerFrequency':
                  userSettings?['manual_fertilizer_${huerto.id}'] ?? 14,
              'wateringTime':
                  userSettings?['manual_watering_time_${huerto.id}'] ?? '08:00',
              'fertilizerTime':
                  userSettings?['manual_fertilizer_time_${huerto.id}'] ??
                      '09:00',
            };
          }
        });
      });

      setState(() {
        _globalNotifications = userSettings?['globalEnabled'] ?? true;
        _notificationMode = userSettings?['globalMode'] ?? 'smart';
        _isLoading = false;
      });

      // Iniciar animación
      _modeAnimationController.forward();
    } catch (e) {
      debugPrint('Error loading settings: $e');
      setState(() => _isLoading = false);
    }
  }

  // MÉTODO _saveSettings CORREGIDO
  Future<void> _saveSettings() async {
    // Mostramos un indicador de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final databaseService =
          Provider.of<DatabaseService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      final notificationService =
          Provider.of<NotificationService>(context, listen: false);
      final smartService = SmartNotificationService();

      final user = authService.currentUser;
      if (user == null) {
        Navigator.pop(context); // Ocultar el indicador de carga
        return;
      }

      // Preparar configuración para guardar en la BD
      Map<String, dynamic> settings = {
        'globalEnabled': _globalNotifications,
        'globalMode': _notificationMode,
      };
      for (var huerto in _huertos) {
        settings['mode_${huerto.id}'] = _huertoModes[huerto.id];
        settings['manual_watering_${huerto.id}'] =
            _manualSchedules[huerto.id]?['wateringFrequency'];
        settings['manual_fertilizer_${huerto.id}'] =
            _manualSchedules[huerto.id]?['fertilizerFrequency'];
        settings['manual_watering_time_${huerto.id}'] =
            _manualSchedules[huerto.id]?['wateringTime'];
        settings['manual_fertilizer_time_${huerto.id}'] =
            _manualSchedules[huerto.id]?['fertilizerTime'];
      }
      await databaseService.updateUserNotificationSettings(user.uid, settings);

      // NUEVA ESTRATEGIA: Cancelar todas las notificaciones primero
      await notificationService.cancelAllNotifications();
      debugPrint('All notifications cancelled');

      // Esperar un poco para que se procese la cancelación
      await Future.delayed(const Duration(milliseconds: 500));

      // Actualizar notificaciones de cada huerto
      for (var huerto in _huertos) {
        if (_huertoNotifications[huerto.id] != huerto.notificacionesActivadas) {
          final updatedHuerto = huerto.copyWith(
            notificacionesActivadas: _huertoNotifications[huerto.id] ?? true,
          );
          await databaseService.updateHuerto(updatedHuerto);
        }

        // Programar nuevas notificaciones solo si están activadas
        if (_huertoNotifications[huerto.id] == true) {
          debugPrint(
              'Programming notifications for ${huerto.nombre} in ${_huertoModes[huerto.id]} mode');

          if (_huertoModes[huerto.id] == 'smart') {
            await smartService.scheduleSmartNotifications(
              huerto: huerto,
              forceUpdate: false, // Ya cancelamos todas
            );
          } else {
            await _scheduleManualNotifications(huerto);
          }

          // Esperar un poco entre huertos para evitar solapamiento
          await Future.delayed(const Duration(milliseconds: 200));
        }
      }

      // Debug: Imprimir notificaciones programadas
      await notificationService.debugScheduledNotifications();
      final notificationCount =
          await notificationService.getPendingNotificationsCount();
      debugPrint('Total notifications programmed: $notificationCount');

      Navigator.pop(context); // Ocultar el indicador de carga

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Configuración guardada exitosamente ($notificationCount notificaciones programadas)'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Volver a la pantalla anterior
      }
    } catch (e) {
      Navigator.pop(context); // Ocultar el indicador de carga
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // MÉTODO _scheduleManualNotifications
  Future<void> _scheduleManualNotifications(HuertoModel huerto) async {
    try {
      final notificationService =
          Provider.of<NotificationService>(context, listen: false);
      final schedule = _manualSchedules[huerto.id];

      if (schedule == null) return;

      // CORRECCIÓN: Iteramos sobre la planta, no sobre el índice
      for (final planta in huerto.plantas) {
        // Verificar si la planta fue regada recientemente (lógica mejorada)
        bool shouldSkipWatering = false;
        if (planta.ultimoRiego != null) {
          final hoursSinceWatered =
              DateTime.now().difference(planta.ultimoRiego!).inHours;
          final daysSinceWatered =
              DateTime.now().difference(planta.ultimoRiego!).inDays;

          // Si fue regada hace menos de 8 horas, definitivamente skip
          if (hoursSinceWatered < 8) {
            shouldSkipWatering = true;
            debugPrint(
                'Manual: Skipping ${planta.nombre} - watered ${hoursSinceWatered} hours ago');
          }
          // Si fue regada hoy pero la frecuencia es mayor a 1 día, también skip
          else if (daysSinceWatered == 0 &&
              (schedule['wateringFrequency'] ?? 3) > 1) {
            shouldSkipWatering = true;
            debugPrint(
                'Manual: Skipping ${planta.nombre} - watered today, frequency > 1 day');
          }
        }

        if (!shouldSkipWatering) {
          // --- RIEGO MANUAL ---
          final wateringDays = schedule['wateringFrequency'] ?? 3;
          final wateringTime = schedule['wateringTime'] ?? '08:00';
          final wateringHour = int.parse(wateringTime.split(':')[0]);
          final wateringMinute = int.parse(wateringTime.split(':')[1]);

          // CORREGIR: Calcular la fecha base correctamente
          DateTime baseDate;
          if (planta.ultimoRiego != null) {
            baseDate = planta.ultimoRiego!;
          } else {
            // Si nunca se ha regado, usar ahora - (frecuencia - 1) días para que la próxima sea pronto
            baseDate =
                DateTime.now().subtract(Duration(days: wateringDays - 1));
          }

          DateTime nextWatering = baseDate.add(Duration(days: wateringDays));
          nextWatering = DateTime(
            nextWatering.year,
            nextWatering.month,
            nextWatering.day,
            wateringHour,
            wateringMinute,
          );

          // CORRECCIÓN: Usamos el mismo método de ID estable que en el servicio inteligente
          final String wateringIdString =
              '${huerto.id}_${planta.nombre}_${planta.fechaSiembra.toIso8601String()}_watering';
          final int wateringNotificationId = wateringIdString.hashCode;

          await notificationService.scheduleWateringNotification(
            id: wateringNotificationId,
            huertoName: huerto.nombre,
            plantName: '${planta.nombre} (Manual)',
            scheduledTime: nextWatering,
          );
        }

        // --- FERTILIZANTE MANUAL ---
        final fertilizerDays = schedule['fertilizerFrequency'] ?? 14;
        final fertilizerTime = schedule['fertilizerTime'] ?? '09:00';
        final fertilizerHour = int.parse(fertilizerTime.split(':')[0]);
        final fertilizerMinute = int.parse(fertilizerTime.split(':')[1]);

        // Usar ultimoFertilizante si existe, sino ultimoRiego, sino fecha_siembra
        DateTime baseFertilizerDate = planta.ultimoFertilizante ??
            planta.ultimoRiego ??
            planta.fechaSiembra;
        DateTime nextFertilizer =
            baseFertilizerDate.add(Duration(days: fertilizerDays));
        nextFertilizer = DateTime(
          nextFertilizer.year,
          nextFertilizer.month,
          nextFertilizer.day,
          fertilizerHour,
          fertilizerMinute,
        );

        // CORRECCIÓN: Usamos el mismo método de ID estable
        final String fertilizerIdString =
            '${huerto.id}_${planta.nombre}_${planta.fechaSiembra.toIso8601String()}_fertilizer';
        final int fertilizerNotificationId = fertilizerIdString.hashCode;

        await notificationService.scheduleFertilizerNotification(
          id: fertilizerNotificationId,
          huertoName: huerto.nombre,
          plantName: '${planta.nombre} (Manual)',
          scheduledTime: nextFertilizer,
        );
      }
    } catch (e) {
      debugPrint('Error scheduling manual notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurar Notificaciones'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.green.shade700,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner de donación
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.pink.shade100,
                            Colors.purple.shade100
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.pink.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.favorite_border,
                              color: Colors.pink.shade600),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '¿Te gusta la app?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple.shade700,
                                  ),
                                ),
                                Text(
                                  'Apóyanos en Patreon para seguir mejorando',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.purple.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _launchDonationUrl,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: Colors.pink.shade400,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text('Donar'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Switch principal
                    Card(
                      child: SwitchListTile(
                        title: const Text(
                          'Notificaciones Globales',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Activa o desactiva todas las notificaciones',
                        ),
                        value: _globalNotifications,
                        onChanged: (value) {
                          setState(() {
                            _globalNotifications = value;
                            if (!value) {
                              _huertoNotifications
                                  .updateAll((key, value) => false);
                            }
                          });
                        },
                        activeColor: Colors.green.shade700,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Configuración de horarios
                    if (_globalNotifications) ...[
                      Text(
                        'Modo de Notificaciones',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                      ),
                      const SizedBox(height: 16),

                      AnimatedBuilder(
                        animation: _modeAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 0.95 + (0.05 * _modeAnimation.value),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(
                                          () => _notificationMode = 'smart');
                                      _modeAnimationController.reset();
                                      _modeAnimationController.forward();
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: _notificationMode == 'smart'
                                            ? Colors.green.shade700
                                            : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _notificationMode == 'smart'
                                              ? Colors.green.shade700
                                              : Colors.grey.shade400,
                                          width: 2,
                                        ),
                                        boxShadow: _notificationMode == 'smart'
                                            ? [
                                                BoxShadow(
                                                  color: Colors.green.shade700
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                )
                                              ]
                                            : null,
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.auto_awesome,
                                            color: _notificationMode == 'smart'
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                            size: 32,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Inteligente',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  _notificationMode == 'smart'
                                                      ? Colors.white
                                                      : Colors.grey.shade700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Ajuste automático\nsegún clima',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color:
                                                  _notificationMode == 'smart'
                                                      ? Colors.white70
                                                      : Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(
                                          () => _notificationMode = 'manual');
                                      _modeAnimationController.reset();
                                      _modeAnimationController.forward();
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: _notificationMode == 'manual'
                                            ? Colors.blue.shade700
                                            : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _notificationMode == 'manual'
                                              ? Colors.blue.shade700
                                              : Colors.grey.shade400,
                                          width: 2,
                                        ),
                                        boxShadow: _notificationMode == 'manual'
                                            ? [
                                                BoxShadow(
                                                  color: Colors.blue.shade700
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                )
                                              ]
                                            : null,
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.settings,
                                            color: _notificationMode == 'manual'
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                            size: 32,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Manual',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  _notificationMode == 'manual'
                                                      ? Colors.white
                                                      : Colors.grey.shade700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Configura tú\nlos horarios',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color:
                                                  _notificationMode == 'manual'
                                                      ? Colors.white70
                                                      : Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // Configuración según el modo seleccionado
                      if (_notificationMode == 'manual') ...[
                        Text(
                          'Configuración Manual',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                        ),
                        const SizedBox(height: 16),

                        // Configuración manual de riego
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.water_drop, color: Colors.blue),
                                    SizedBox(width: 8),
                                    Text(
                                      'Frecuencia de Riego',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Cada cuántos días regar:',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _wateringFrequencies.map((days) {
                                    final isSelected =
                                        _manualSchedules.values.any(
                                      (s) => s['wateringFrequency'] == days,
                                    );
                                    return AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      child: ChoiceChip(
                                        label: Text('$days días'),
                                        selected: isSelected,
                                        onSelected: (selected) {
                                          if (selected) {
                                            setState(() {
                                              _manualSchedules
                                                  .forEach((key, value) {
                                                value['wateringFrequency'] =
                                                    days;
                                              });
                                            });
                                          }
                                        },
                                        selectedColor: Colors.blue.shade200,
                                        backgroundColor: Colors.grey.shade100,
                                        labelStyle: TextStyle(
                                          color: isSelected
                                              ? Colors.blue.shade800
                                              : Colors.grey.shade700,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Hora preferida para riego:',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _wateringTimes.map((time) {
                                    final isSelected =
                                        _manualSchedules.values.any(
                                      (s) => s['wateringTime'] == time,
                                    );
                                    return ChoiceChip(
                                      label: Text(time),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() {
                                            _manualSchedules
                                                .forEach((key, value) {
                                              value['wateringTime'] = time;
                                            });
                                          });
                                        }
                                      },
                                      selectedColor: Colors.blue.shade200,
                                      backgroundColor: Colors.grey.shade100,
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Configuración manual de fertilizante
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.eco, color: Colors.green),
                                    SizedBox(width: 8),
                                    Text(
                                      'Frecuencia de Fertilización',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Cada cuántos días fertilizar:',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _fertilizerFrequencies.map((days) {
                                    final isSelected =
                                        _manualSchedules.values.any(
                                      (s) => s['fertilizerFrequency'] == days,
                                    );
                                    return AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      child: ChoiceChip(
                                        label: Text('$days días'),
                                        selected: isSelected,
                                        onSelected: (selected) {
                                          if (selected) {
                                            setState(() {
                                              _manualSchedules
                                                  .forEach((key, value) {
                                                value['fertilizerFrequency'] =
                                                    days;
                                              });
                                            });
                                          }
                                        },
                                        selectedColor: Colors.green.shade200,
                                        backgroundColor: Colors.grey.shade100,
                                        labelStyle: TextStyle(
                                          color: isSelected
                                              ? Colors.green.shade800
                                              : Colors.grey.shade700,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Hora preferida para fertilizar:',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _fertilizerTimes.map((time) {
                                    final isSelected =
                                        _manualSchedules.values.any(
                                      (s) => s['fertilizerTime'] == time,
                                    );
                                    return ChoiceChip(
                                      label: Text(time),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() {
                                            _manualSchedules
                                                .forEach((key, value) {
                                              value['fertilizerTime'] = time;
                                            });
                                          });
                                        }
                                      },
                                      selectedColor: Colors.green.shade200,
                                      backgroundColor: Colors.grey.shade100,
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Notificaciones por huerto
                      Text(
                        'Configuración por Huerto',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                      ),
                      const SizedBox(height: 16),

                      if (_huertos.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 48,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No tienes huertos creados',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        ...List.generate(_huertos.length, (index) {
                          final huerto = _huertos[index];
                          return AnimatedContainer(
                            duration:
                                Duration(milliseconds: 300 + (index * 100)),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              elevation: 2,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade100,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            Icons.eco,
                                            color: Colors.green.shade700,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                huerto.nombre,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              Text(
                                                '${huerto.plantas.length} planta(s)',
                                                style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        AnimatedScale(
                                          scale:
                                              _huertoNotifications[huerto.id] ==
                                                      true
                                                  ? 1.1
                                                  : 1.0,
                                          duration:
                                              const Duration(milliseconds: 200),
                                          child: Switch(
                                            value: _huertoNotifications[
                                                    huerto.id] ??
                                                true,
                                            onChanged: _globalNotifications
                                                ? (value) {
                                                    setState(() {
                                                      _huertoNotifications[
                                                          huerto.id!] = value;
                                                    });
                                                  }
                                                : null,
                                            activeColor: Colors.green.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_huertoNotifications[huerto.id] ==
                                        true) ...[
                                      const SizedBox(height: 12),

                                      // Selector de modo por huerto
                                      Row(
                                        children: [
                                          Text(
                                            'Modo: ',
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                  milliseconds: 300),
                                              child: SegmentedButton<String>(
                                                segments: [
                                                  ButtonSegment(
                                                    value: 'smart',
                                                    icon: const Icon(
                                                        Icons.auto_awesome,
                                                        size: 18),
                                                    label: const Text(
                                                        'Inteligente'),
                                                  ),
                                                  ButtonSegment(
                                                    value: 'manual',
                                                    icon: const Icon(
                                                        Icons.settings,
                                                        size: 18),
                                                    label: const Text('Manual'),
                                                  ),
                                                ],
                                                selected: {
                                                  _huertoModes[huerto.id] ??
                                                      'smart'
                                                },
                                                onSelectionChanged:
                                                    (Set<String> selection) {
                                                  setState(() {
                                                    _huertoModes[huerto.id!] =
                                                        selection.first;
                                                  });
                                                },
                                                style:
                                                    SegmentedButton.styleFrom(
                                                  selectedForegroundColor:
                                                      _huertoModes[huerto.id] ==
                                                              'smart'
                                                          ? Colors
                                                              .green.shade700
                                                          : Colors
                                                              .blue.shade700,
                                                  selectedBackgroundColor:
                                                      _huertoModes[huerto.id] ==
                                                              'smart'
                                                          ? Colors
                                                              .green.shade100
                                                          : Colors
                                                              .blue.shade100,
                                                  foregroundColor:
                                                      Colors.grey.shade600,
                                                  backgroundColor:
                                                      Colors.grey.shade100,
                                                  side: BorderSide(
                                                    color: Colors.grey.shade300,
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      if (huerto.plantas.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 300),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _huertoModes[huerto.id] ==
                                                    'smart'
                                                ? Colors.green.shade50
                                                : Colors.blue.shade50,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: _huertoModes[huerto.id] ==
                                                      'smart'
                                                  ? Colors.green.shade200
                                                  : Colors.blue.shade200,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    _huertoModes[huerto.id] ==
                                                            'smart'
                                                        ? Icons.auto_awesome
                                                        : Icons.settings,
                                                    size: 16,
                                                    color: _huertoModes[
                                                                huerto.id] ==
                                                            'smart'
                                                        ? Colors.green.shade700
                                                        : Colors.blue.shade700,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'Plantas con recordatorios:',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: _huertoModes[
                                                                  huerto.id] ==
                                                              'smart'
                                                          ? Colors
                                                              .green.shade700
                                                          : Colors
                                                              .blue.shade700,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 4,
                                                children: huerto.plantas
                                                    .asMap()
                                                    .entries
                                                    .map((entry) {
                                                  int idx = entry.key;
                                                  var planta = entry.value;
                                                  return AnimatedContainer(
                                                    duration: Duration(
                                                        milliseconds:
                                                            300 + (idx * 50)),
                                                    child: Chip(
                                                      label: Text(
                                                        planta.nombre,
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                      ),
                                                      avatar: Text(
                                                          _getPlantEmoji(
                                                              planta.nombre)),
                                                      backgroundColor:
                                                          _huertoModes[huerto
                                                                      .id] ==
                                                                  'smart'
                                                              ? Colors.green
                                                                  .shade100
                                                              : Colors.blue
                                                                  .shade100,
                                                      side: BorderSide(
                                                        color: _huertoModes[
                                                                    huerto
                                                                        .id] ==
                                                                'smart'
                                                            ? Colors
                                                                .green.shade300
                                                            : Colors
                                                                .blue.shade300,
                                                        width: 1,
                                                      ),
                                                      labelStyle: TextStyle(
                                                        color: _huertoModes[
                                                                    huerto
                                                                        .id] ==
                                                                'smart'
                                                            ? Colors
                                                                .green.shade700
                                                            : Colors
                                                                .blue.shade700,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                              if (_huertoModes[huerto.id] ==
                                                  'smart') ...[
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        Colors.green.shade700,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.cloud,
                                                        size: 12,
                                                        color: Colors.white,
                                                      ),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Ajustado según el clima',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ] else ...[
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade700,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.schedule,
                                                        size: 12,
                                                        color: Colors.white,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Horario personalizado: ${_manualSchedules[huerto.id]?['wateringTime'] ?? '08:00'}',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],

                    const SizedBox(height: 32),

                    // Botones de acción
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: Colors.grey.shade400),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomButton(
                            text: 'Guardar',
                            onPressed: _saveSettings,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Información adicional
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Modos de notificación',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '• Inteligente: Se ajusta automáticamente según el clima y ubicación\n'
                                  '• Manual: Tú defines la frecuencia exacta de los recordatorios\n'
                                  '• Puedes configurar diferentes modos por cada huerto',
                                  style: TextStyle(
                                    color: Colors.amber.shade800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.favorite, color: Colors.pink.shade400, size: 16),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _launchDonationUrl,
                child: Text(
                  'Apoya el proyecto en Patreon',
                  style: TextStyle(
                    color: Colors.pink.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getPlantEmoji(String plantName) {
    switch (plantName.toLowerCase()) {
      case 'tomate':
        return '🍅';
      case 'papa':
      case 'patata':
        return '🥔';
      case 'limon':
      case 'limón':
        return '🍋';
      default:
        // Determinar por tipo general
        if (plantName.toLowerCase().contains('herb') ||
            plantName.toLowerCase().contains('hierba')) {
          return '🌿';
        } else if (plantName.toLowerCase().contains('fruit') ||
            plantName.toLowerCase().contains('frut')) {
          return '🍎';
        } else if (plantName.toLowerCase().contains('flower') ||
            plantName.toLowerCase().contains('flor')) {
          return '🌸';
        } else if (plantName.toLowerCase().contains('tree') ||
            plantName.toLowerCase().contains('árbol') ||
            plantName.toLowerCase().contains('arbol')) {
          return '🌳';
        }
        return '🌱'; // Default para cualquier planta
    }
  }
}
