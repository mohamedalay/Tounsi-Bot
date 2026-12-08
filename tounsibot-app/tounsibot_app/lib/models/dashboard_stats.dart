/// Statistiques affichées sur le tableau de bord.
///
/// Chaque valeur est nullable : `null` signifie « donnée pas encore fournie
/// par le backend ». L'interface affiche alors « — » avec le badge « À connecter »
/// au lieu d'inventer un chiffre.
class DashboardStats {
  final int? totalConversations;
  final int? totalMessages;
  final int? unknownQuestions;
  final int? humanAgentConversations;

  const DashboardStats({
    this.totalConversations,
    this.totalMessages,
    this.unknownQuestions,
    this.humanAgentConversations,
  });

  static const empty = DashboardStats();

  /// Contrat JSON prévu pour le futur endpoint `GET /api/dashboard/stats` :
  /// {
  ///   "totalConversations": 12,
  ///   "totalMessages": 134,
  ///   "unknownQuestions": 7,
  ///   "humanAgentConversations": 3
  /// }
  /// Les clés absentes restent `null` (donnée « À connecter »).
  factory DashboardStats.fromJson(Map<String, dynamic> j) => DashboardStats(
        totalConversations: _asInt(j['totalConversations']),
        totalMessages: _asInt(j['totalMessages']),
        unknownQuestions: _asInt(j['unknownQuestions']),
        humanAgentConversations: _asInt(j['humanAgentConversations']),
      );

  static int? _asInt(dynamic v) => v is num ? v.toInt() : null;
}
