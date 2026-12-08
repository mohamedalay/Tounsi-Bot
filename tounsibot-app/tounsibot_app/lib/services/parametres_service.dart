import '../models/parametres.dart';
import 'api_client.dart';

/// Paramètres système + changement de mot de passe.
class ParametresService {
  /// Lecture : tout utilisateur connecté.
  static Future<Parametres> get() async {
    final data = await ApiClient.get('/parametres') as Map<String, dynamic>;
    return Parametres.fromJson(data);
  }

  /// Modification : ADMIN uniquement.
  static Future<Parametres> update(Parametres p) async {
    final data = await ApiClient.put('/admin/parametres', {
      'modeReponse': p.modeReponse,
      'notifications': p.notifications,
    }) as Map<String, dynamic>;
    return Parametres.fromJson(data);
  }

  static Future<void> changerMotDePasse(String ancien, String nouveau) async {
    await ApiClient.put('/profil/mot-de-passe', {'ancien': ancien, 'nouveau': nouveau});
  }
}
