import '../models/models.dart';
import 'api_client.dart';

class ChatService {
  static Future<ChatReply> send(String texte, int? conversationId) async {
    final data = await ApiClient.post('/chat/message', {
      'conversationId': conversationId,
      'texte': texte,
    }) as Map<String, dynamic>;
    final reponse = data['reponse'];
    return ChatReply(
      conversationId: (data['conversationId'] as num).toInt(),
      message: reponse is Map<String, dynamic> ? ChatMessage.fromJson(reponse) : null,
      statut: (data['statut'] as String?) ?? 'EN_COURS',
    );
  }

  /// Statut (et agent éventuel) d'une de mes conversations.
  static Future<ConversationSummary> conversation(int id) async {
    final data = await ApiClient.get('/chat/conversations/$id') as Map<String, dynamic>;
    return ConversationSummary.fromJson(data);
  }

  static Future<List<ConversationSummary>> conversations() async {
    final data = await ApiClient.get('/chat/conversations') as List<dynamic>;
    return data.map((e) => ConversationSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<ChatMessage>> messages(int conversationId) async {
    final data = await ApiClient.get('/chat/conversations/$conversationId/messages') as List<dynamic>;
    return data.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
  }
}
