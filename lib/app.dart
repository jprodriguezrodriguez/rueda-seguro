import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/checklist_screen.dart';
import 'ui/screens/report_screen.dart';
import 'ui/screens/recordatorios_screen.dart';
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

class RuedaSeguroApp extends StatelessWidget {
  const RuedaSeguroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rueda Seguro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // usa rutas nombradas
      routes: {
        '/login': (_) => const LoginScreen(),
        '/checklist': (_) => const ChecklistScreen(),
        '/reportar': (_) => const ReportScreen(),
        '/recordatorios': (_) => const RecordatoriosScreen(),
      },
      initialRoute: '/login',
      navigatorObservers: [routeObserver],
    );
  }
}
