import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/login_page.dart';
import 'screens/home_page.dart';
import 'services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
      child: const VTaxiApp(),
    ),
  );
}

class VTaxiApp extends StatefulWidget {
  const VTaxiApp({super.key});

  @override
  State<VTaxiApp> createState() => _VTaxiAppState();
}

class _VTaxiAppState extends State<VTaxiApp> {
  @override
  void initState() {
    super.initState();
    NotificationService().init();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kani Taxi Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFFBAE6FE),
        scaffoldBackgroundColor: const Color(0xFF0E172A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFBAE6FE),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return auth.isAuthenticated ? const HomePage() : const LoginPage();
        },
      ),
    );
  }
}
