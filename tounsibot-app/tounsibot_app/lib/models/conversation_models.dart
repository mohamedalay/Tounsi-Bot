import 'package:flutter/material.dart';

/// Statuts d'une conversation : mêmes codes que l'enum StatutConversation du backend.
enum ConvStatus {
  enCours('EN_COURS', 'En cours', Icons.smart_toy_outlined, Color(0xFF1E6FE8)),
  enAttente('EN_ATTENTE', 'En attente', Icons.hourglass_top_rounded, Color(0xFFD98A00)),
  transferee('TRANSFEREE', 'Transférée à un agent', Icons.support_agent_rounded, Color(0xFF7B4DD6)),
  terminee('TERMINEE', 'Terminée', Icons.check_circle_outline_rounded, Color(0xFF2E9B5B));

  const ConvStatus(this.code, this.label, this.icon, this.color);

  final String code;
  final String label;
  final IconData icon;
  final Color color;

  static ConvStatus parse(String? code) =>
      ConvStatus.values.firstWhere((s) => s.code == code, orElse: () => ConvStatus.enCours);
}

/// Qui a écrit le message.
enum Sender { client, bot, agent }

class ConvMessage {
  final int id;
  final Sender sender;
  final String texte;
  final DateTime time;
  final bool reconnu;
  final String? intention;
  final String? agentNom;

  const ConvMessage({
    required this.id,
    required this.sender,
    required this.texte,
    required this.time,
    required this.reconnu,
    this.intention,
    this.agentNom,
  });

  /// Message du client que le chatbot n'a pas compris.
  bool get unrecognized => sender == Sender.client && !reconnu;

  factory ConvMessage.fromJson(Map<String, dynamic> j) {
    final e = j['emetteur'] as String?;
    return ConvMessage(
      id: (j['id'] as num?)?.toInt() ?? 0,
      sender: e == 'BOT' ? Sender.bot : (e == 'AGENT' ? Sender.agent : Sender.client),
      texte: (j['texte'] as String?) ?? '',
      time: DateTime.tryParse((j['dateEnvoi'] as String?) ?? '') ?? DateTime.now(),
      reconnu: j['reconnu'] as bool? ?? true,
      intention: j['intention'] as String?,
      agentNom: j['agentNom'] as String?,
    );
  }
}

/// Une conversation dans une liste (historique admin ou espace agent).
class ConvItem {
  final int id;
  final int clientId;
  final String clientNom;
  final String? clientEmail;
  final String titre;
  final ConvStatus statut;
  final String? dernierMessage;
  final Sender? dernierEmetteur;
  final DateTime? dateDernierMessage;
  final int nbMessages;
  final int nbNonCompris;
  final bool necessiteAgent;
  final bool nonLu;
  final int? agentId;
  final String? agentNom;

  const ConvItem({
    required this.id,
    required this.clientId,
    required this.clientNom,
    this.clientEmail,
    required this.titre,
    required this.statut,
    this.dernierMessage,
    this.dernierEmetteur,
    this.dateDernierMessage,
    required this.nbMessages,
    required this.nbNonCompris,
    required this.necessiteAgent,
    required this.nonLu,
    this.agentId,
    this.agentNom,
  });

  factory ConvItem.fromJson(Map<String, dynamic> j) {
    final e = j['dernierEmetteur'] as String?;
    return ConvItem(
      id: (j['id'] as num).toInt(),
      clientId: (j['clientId'] as num?)?.toInt() ?? 0,
      clientNom: (j['clientNom'] as String?) ?? 'Client',
      clientEmail: j['clientEmail'] as String?,
      titre: (j['titre'] as String?) ?? 'Conversation',
      statut: ConvStatus.parse(j['statut'] as String?),
      dernierMessage: j['dernierMessage'] as String?,
      dernierEmetteur: e == null ? null : (e == 'BOT' ? Sender.bot : (e == 'AGENT' ? Sender.agent : Sender.client)),
      dateDernierMessage: DateTime.tryParse((j['dateDernierMessage'] as String?) ?? ''),
      nbMessages: (j['nbMessages'] as num?)?.toInt() ?? 0,
      nbNonCompris: (j['nbNonCompris'] as num?)?.toInt() ?? 0,
      necessiteAgent: j['necessiteAgent'] as bool? ?? false,
      nonLu: j['nonLu'] as bool? ?? false,
      agentId: (j['agentId'] as num?)?.toInt(),
      agentNom: j['agentNom'] as String?,
    );
  }
}

class ConvDetail {
  final ConvItem conversation;
  final List<ConvMessage> messages;

  const ConvDetail({required this.conversation, required this.messages});

  factory ConvDetail.fromJson(Map<String, dynamic> j) => ConvDetail(
        conversation: ConvItem.fromJson(j['conversation'] as Map<String, dynamic>),
        messages: (j['messages'] as List<dynamic>)
            .map((e) => ConvMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AgentStats {
  final int enAttente;
  final int enCours;
  final int terminees;
  final int mesConversations;
  final int nonLues;

  const AgentStats({
    this.enAttente = 0,
    this.enCours = 0,
    this.terminees = 0,
    this.mesConversations = 0,
    this.nonLues = 0,
  });

  factory AgentStats.fromJson(Map<String, dynamic> j) => AgentStats(
        enAttente: (j['enAttente'] as num?)?.toInt() ?? 0,
        enCours: (j['enCours'] as num?)?.toInt() ?? 0,
        terminees: (j['terminees'] as num?)?.toInt() ?? 0,
        mesConversations: (j['mesConversations'] as num?)?.toInt() ?? 0,
        nonLues: (j['nonLues'] as num?)?.toInt() ?? 0,
      );
}
