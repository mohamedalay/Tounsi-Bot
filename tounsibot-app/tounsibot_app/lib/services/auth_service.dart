import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api_client.dart';

class AuthService {
  static AppUser? currentUser;
  static const _kToken = 'token';
  static const _kUser = 'user';

  /// Recharge la session enregistrée sur le téléphone. Retourne true si l'utilisateur est déjà connecté.
  static Future<bool> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    final userJson = prefs.getString(_kUser);
    if (token == null || userJson == null) return false;
    try {
      currentUser = AppUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    } catch (_) {
      return false;
    }
    ApiClient.token = token;
    return true;
  }

  static Future<void> login(String email, String motDePasse) async {
    final data = await ApiClient.post(
      '/auth/login',
      {'email': email.trim(), 'motDePasse': motDePasse},
      auth: false,
    );
    await _save(data as Map<String, dynamic>);
  }

  static Future<void> register(String nom, String email, String motDePasse) async {
    final data = await ApiClient.post(
      '/auth/register',
      {'nom': nom.trim(), 'email': email.trim(), 'motDePasse': motDePasse},
      auth: false,
    );
    await _save(data as Map<String, dynamic>);
  }

  static Future<void> updateNom(String nom) async {
    final data = await ApiClient.put('/profil', {'nom': nom.trim()});
    final user = AppUser.fromJson(data as Map<String, dynamic>);
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  static Future<void> logout() async {
    ApiClient.token = null;
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  static Future<void> _save(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    ApiClient.token = token;
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }
}
