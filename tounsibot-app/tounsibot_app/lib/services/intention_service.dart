import '../models/intention.dart';
import 'api_client.dart';

/// API REST de gestion des intentions (réservée au rôle ADMIN côté Spring Boot).
class IntentionService {
  static Future<List<Intention>> list() async {
    final data = await ApiClient.get('/admin/intentions') as List<dynamic>;
    return data.map((e) => Intention.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Intention> create(IntentionInput input) async {
    final data = await ApiClient.post('/admin/intentions', input.toJson());
    return Intention.fromJson(data as Map<String, dynamic>);
  }

  static Future<Intention> update(int id, IntentionInput input) async {
    final data = await ApiClient.put('/admin/intentions/$id', input.toJson());
    return Intention.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> delete(int id) async {
    await ApiClient.delete('/admin/intentions/$id');
  }
}
