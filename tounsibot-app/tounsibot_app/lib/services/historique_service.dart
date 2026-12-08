import '../models/conversation_models.dart';
import '../utils/format.dart';
import 'api_client.dart';

/// Historique des conversations (admin) : GET /api/admin/conversations[/{id}].
class HistoriqueService {
  static Future<List<ConvItem>> list({
    String? q,
    ConvStatus? statut,
    DateTime? du,
    DateTime? au,
    bool nonCompris = false,
  }) async {
    final params = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (statut != null) 'statut': statut.code,
      if (du != null) 'du': formatApiDate(du),
      if (au != null) 'au': formatApiDate(au),
      if (nonCompris) 'nonCompris': 'true',
    };
    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final data = await ApiClient.get('/admin/conversations$query') as List<dynamic>;
    return data.map((e) => ConvItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<ConvDetail> detail(int id) async {
    final data = await ApiClient.get('/admin/conversations/$id') as Map<String, dynamic>;
    return ConvDetail.fromJson(data);
  }
}
