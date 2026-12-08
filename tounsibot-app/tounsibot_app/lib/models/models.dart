class AppUser {
  final int id;
  final String nom;
  final String email;
  final String role;

  const AppUser({required this.id, required this.nom, required this.email, required this.role});

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: (j['id'] as num).toInt(),
        nom: j['nom'] as String,
        email: j['email'] as String,
        role: j['role'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'nom': nom, 'email': email, 'role': role};
}

class ChatMessage {
  final bool fromBot;
  final String texte;
  final DateTime time;

  /// true = message écrit par un agent humain (emetteur AGENT) ; fromBot reste false dans ce cas.
  final bool fromAgent;
  final String? agentNom;

  const ChatMessage({
    required this.fromBot,
    required this.texte,
    required this.time,
    this.fromAgent = false,
    this.agentNom,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        fromBot: j['emetteur'] == 'BOT',
        fromAgent: j['emetteur'] == 'AGENT',
        agentNom: j['agentNom'] as String?,
        texte: j['texte'] as String,
        time: DateTime.tryParse(j['dateEnvoi'] as String? ?? '') ?? DateTime.now(),
      );
}

class ConversationSummary {
  final int id;
  final String titre;

  /// EN_COURS | EN_ATTENTE | TRANSFEREE | TERMINEE (voir StatutConversation côté backend).
  final String statut;
  final String? agentNom;

  const ConversationSummary({
    required this.id,
    required this.titre,
    this.statut = 'EN_COURS',
    this.agentNom,
  });

  factory ConversationSummary.fromJson(Map<String, dynamic> j) => ConversationSummary(
        id: (j['id'] as num).toInt(),
        titre: (j['titre'] as String?) ?? 'Conversation',
        statut: (j['statut'] as String?) ?? 'EN_COURS',
        agentNom: j['agentNom'] as String?,
      );
}

class ChatReply {
  final int conversationId;

  /// null quand la conversation est gérée par un humain : le chatbot ne répond pas.
  final ChatMessage? message;
  final String statut;

  const ChatReply({required this.conversationId, this.message, this.statut = 'EN_COURS'});
}
