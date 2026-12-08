/// Intention telle que renvoyée par GET /admin/intentions.
/// motsCles = « phrases exemples » (ce que le client peut écrire), reponses = réponses du bot.
class Intention {
  /// Code de l'intention de secours (utilisée quand le bot ne comprend pas) : non supprimable.
  static const fallbackCode = 'HORS_SUJET';

  final int id;
  final String code;
  final String nom;
  final String? description;
  final bool active;
  final List<String> motsCles;
  final List<String> reponses;

  const Intention({
    required this.id,
    required this.code,
    required this.nom,
    required this.description,
    required this.active,
    required this.motsCles,
    required this.reponses,
  });

  bool get isFallback => code == fallbackCode;

  factory Intention.fromJson(Map<String, dynamic> j) {
    final desc = (j['description'] as String?)?.trim();
    return Intention(
      id: (j['id'] as num).toInt(),
      code: (j['code'] as String?) ?? '',
      nom: (j['nom'] as String?) ?? '',
      description: (desc == null || desc.isEmpty) ? null : desc,
      active: (j['active'] as bool?) ?? true,
      motsCles: _strings(j['motsCles']),
      reponses: _strings(j['reponses']),
    );
  }

  static List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : <String>[];
}

/// Corps envoyé à POST / PUT /admin/intentions. Le code technique est généré par le serveur.
class IntentionInput {
  final String nom;
  final String description;
  final bool active;
  final List<String> motsCles;
  final List<String> reponses;

  const IntentionInput({
    required this.nom,
    required this.description,
    required this.active,
    required this.motsCles,
    required this.reponses,
  });

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'description': description,
        'active': active,
        'motsCles': motsCles,
        'reponses': reponses,
      };
}
