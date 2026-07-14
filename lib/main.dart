import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'services/weather_service.dart';
import 'services/plant_api_service.dart';
import 'services/smart_notification_service.dart';
import 'views/auth/login_view.dart';
import 'views/home/home_view.dart';
import 'views/notification/notification_settings_view.dart';
import 'utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService().initialize();

  // Inicializar actualización automática de notificaciones inteligentes
  _initSmartNotifications();

  runApp(const MyApp());
}

// Función para actualizar notificaciones automáticamente cada 6 horas
void _initSmartNotifications() {
  final smartService = SmartNotificationService();

  // Actualizar inmediatamente al iniciar
  smartService.updateAllSmartNotifications();

  // Programar actualizaciones cada 6 horas
  Timer.periodic(const Duration(hours: 6), (timer) {
    smartService.updateAllSmartNotifications();
    debugPrint('Notificaciones inteligentes actualizadas automáticamente');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<DatabaseService>(create: (_) => DatabaseService()),
        Provider<WeatherService>(create: (_) => WeatherService()),
        Provider<NotificationService>(create: (_) => NotificationService()),
        Provider<PlantApiService>(create: (_) => PlantApiService()),
        Provider<SmartNotificationService>(
            create: (_) => SmartNotificationService()),
      ],
      child: MaterialApp(
        title: 'Huertos Urbanos',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
        routes: {
          '/notification-settings': (context) =>
              const NotificationSettingsView(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Colors.green.shade700,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cargando...',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          return const HomeView();
        }

        return const LoginView();
      },
    );
  }
}
