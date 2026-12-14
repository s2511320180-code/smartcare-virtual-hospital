import 'package:flutter/material.dart';
import 'db.dart';
import 'theme.dart';
import 'widgets/shell.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/departments_screen.dart';
import 'screens/booking_screen.dart';
import 'screens/doctor_dashboard_screen.dart';
import 'screens/monitoring_screen.dart';
import 'screens/sync_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.init();
  runApp(const SmartCareApp());
}

class SmartCareApp extends StatelessWidget {
  const SmartCareApp({super.key});

  Widget _page(RouteSettings s) {
    final arg = s.arguments is String ? s.arguments as String : null;
    switch (s.name) {
      case '/departments':
        return const AppShell(route: '/departments', child: DepartmentsScreen());
      case '/register':
        return const AppShell(route: '/register', child: RegisterScreen());
      case '/login':
        return const AppShell(route: '/login', child: LoginScreen());
      case '/booking':
        return AppShell(
            route: '/booking',
            child: BookingScreen(initialDepartmentId: arg));
      case '/doctor':
        return const AppShell(
            route: '/doctor', child: DoctorDashboardScreen());
      case '/sync':
        return const AppShell(route: '/sync', child: SyncScreen());
      case '/monitoring':
        return AppShell(
            route: '/monitoring', child: MonitoringScreen(patientId: arg));
      default:
        return const AppShell(route: '/', child: HomeScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCare Virtual Hospital',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final page = _page(settings);
        return PageRouteBuilder<void>(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 150),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        );
      },
    );
  }
}
