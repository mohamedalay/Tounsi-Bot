/// Paramètres système (GET /api/parametres, PUT /api/admin/parametres).
class Parametres {
  static const modeAutomatique = 'AUTOMATIQUE';
  static const modeAgentHumain = 'AGENT_HUMAIN';

  /// AUTOMATIQUE : le chatbot répond seul. AGENT_HUMAIN : chaque nouvelle conversation est confiée à un agent.
  final String modeReponse;
  final bool notifications;

  const Parametres({this.modeReponse = modeAutomatique, this.notifications = true});

  factory Parametres.fromJson(Map<String, dynamic> j) => Parametres(
        modeReponse: (j['modeReponse'] as String?) ?? modeAutomatique,
        notifications: (j['notifications'] as bool?) ?? true,
      );

  Parametres copyWith({String? modeReponse, bool? notifications}) => Parametres(
        modeReponse: modeReponse ?? this.modeReponse,
        notifications: notifications ?? this.notifications,
      );
}
