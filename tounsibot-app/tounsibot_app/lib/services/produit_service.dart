import '../models/produit.dart';
import 'api_client.dart';

/// API REST du catalogue (réservée au rôle ADMIN côté Spring Boot : /api/admin/produits).
class ProduitService {
  static Future<List<Produit>> list() async {
    final data = await ApiClient.get('/admin/produits') as List<dynamic>;
    return data.map((e) => Produit.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Produit> create(ProduitInput input) async {
    final data = await ApiClient.post('/admin/produits', input.toJson());
    return Produit.fromJson(data as Map<String, dynamic>);
  }

  static Future<Produit> update(int id, ProduitInput input) async {
    final data = await ApiClient.put('/admin/produits/$id', input.toJson());
    return Produit.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> delete(int id) async {
    await ApiClient.delete('/admin/produits/$id');
  }
}
