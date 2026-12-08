import '../models/conversation_models.dart';
import 'api_client.dart';

/// Espace agent : /api/agent/** (rôles AGENT et ADMIN).
class AgentService {
  /// statut : 'A_TRAITER' (défaut), 'TOUS', 'EN_ATTENTE', 'TRANSFEREE' ou 'TERMINEE'.
  static Future<List<ConvItem>> list({
    String statut = 'A_TRAITER',
    String? q,
    bool miennes = false,
  }) async {
    final params = <String, String>{
      'statut': statut,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (miennes) 'miennes': 'true',
    };
    final data =
        await ApiClient.get('/agent/conversations?${Uri(queryParameters: params).query}') as List<dynamic>;
    return data.map((e) => ConvItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<ConvDetail> detail(int id) async {
    final data = await ApiClient.get('/agent/conversations/$id') as Map<String, dynamic>;
    return ConvDetail.fromJson(data);
  }

  static Future<ConvMessage> send(int id, String texte) async {
    final data = await ApiClient.post('/agent/conversations/$id/messages', {'texte': texte})
        as Map<String, dynamic>;
    return ConvMessage.fromJson(data);
  }

  static Future<ConvItem> prendre(int id) => _action(id, 'prendre');
  static Future<ConvItem> liberer(int id) => _action(id, 'liberer');
  static Future<ConvItem> terminer(int id) => _action(id, 'terminer');
  static Future<ConvItem> reprendre(int id) => _action(id, 'reprendre');

  static Future<ConvItem> _action(int id, String action) async {
    final data = await ApiClient.post('/agent/conversations/$id/$action', {}) as Map<String, dynamic>;
    return ConvItem.fromJson(data);
  }

  static Future<AgentStats> stats() async {
    final data = await ApiClient.get('/agent/stats') as Map<String, dynamic>;
    return AgentStats.fromJson(data);
  }
}
