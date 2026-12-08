import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Vrai téléphone : mettez l'adresse IP de votre PC (même Wi-Fi), par exemple
  /// 'http://192.168.1.20:8081/api'. Laissez null pour l'émulateur / le web.
  // Pour un téléphone réel, lancez avec --dart-define=API_BASE_URL=http://IP_DU_PC:8081/api
  // Laissez vide pour conserver les adresses par défaut (émulateur / web).
  static const String override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (override.isNotEmpty) return override;
    if (kIsWeb) return 'http://localhost:8081/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8081/api'; // émulateur Android -> PC
    }
    return 'http://localhost:8081/api';
  }
}
