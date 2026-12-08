import '../models/dashboard_stats.dart';
import 'agent_service.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'chat_service.dart';

/// Source des statistiques du tableau de bord.
///
///  - ADMIN : valeurs réelles de GET /admin/stats (conversations, messages, messages non compris)
///    et de GET /agent/stats (conversations en attente d'un agent humain).
///  - AGENT : conversations en attente (réel) ; les autres valeurs restent « À connecter ».
///  - USER  : nombre de ses propres conversations (GET /chat/conversations).
/// Une valeur absente reste null : « — / À connecter », jamais de faux chiffre.
class DashboardService {
  static Future<DashboardStats> fetchStats() async {
    final role = AuthService.currentUser?.role;

    if (role == 'ADMIN') {
      try {
        final s = await ApiClient.get('/admin/stats') as Map<String, dynamic>;
        int? attente;
        try {
          attente = (await AgentService.stats()).enAttente;
        } catch (_) {}
        return DashboardStats(
          totalConversations: (s['conversations'] as num?)?.toInt(),
          totalMessages: (s['messages'] as num?)?.toInt(),
          unknownQuestions: (s['messagesNonCompris'] as num?)?.toInt(),
          humanAgentConversations: attente,
        );
      } on ApiException {
        // Repli : on affiche au moins ce qui est disponible plus bas.
      }
    }

    if (role == 'AGENT') {
      final st = await AgentService.stats();
      return DashboardStats(humanAgentConversations: st.enAttente);
    }

    final conversations = await ChatService.conversations();
    return DashboardStats(totalConversations: conversations.length);
  }
}
