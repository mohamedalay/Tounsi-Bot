import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Jeton expiré (401) : on déconnecte et on revient à l'accueil.
  ApiClient.onUnauthorized = () async {
    await AuthService.logout();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  };

  runApp(const TounsiBotApp());
}

class TounsiBotApp extends StatelessWidget {
  const TounsiBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tounsi Bot',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const _SessionGate(),
    );
  }
}

/// Au démarrage : si une session existe, on ouvre directement le tableau de bord.
class _SessionGate extends StatelessWidget {
  const _SessionGate();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.restore(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data == true ? const DashboardScreen() : const WelcomeScreen();
      },
    );
  }
}
