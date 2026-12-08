import 'package:flutter/material.dart';

/// Modules de l'application accessibles depuis le menu du tableau de bord.
/// `available == false` : module pas encore développé -> écran « en cours de
/// développement » (aucune fausse fonctionnalité).
enum AppModule {
  dashboard(
    label: 'Accueil',
    icon: Icons.home_rounded,
    description: "Vue d'ensemble de l'activité de TounsiBot.",
    available: true,
  ),
  chatbot(
    label: 'Chat',
    icon: Icons.chat_bubble_outline_rounded,
    description: 'Discutez avec Tounsi Bot en dialecte tunisien.',
    available: true,
  ),
  historique(
    label: 'Historique',
    icon: Icons.history_rounded,
    description:
        'Consultez les échanges entre clients, chatbot et agents : recherche, filtres par statut et par date, messages non compris.',
    available: true,
  ),
  produits(
    label: 'Produits',
    icon: Icons.inventory_2_outlined,
    description: 'Gérez le catalogue de produits présenté par le chatbot.',
    available: true,
  ),
  intentions(
    label: 'Intentions',
    icon: Icons.psychology_alt_outlined,
    description:
        'Configurez les intentions reconnues par le chatbot et les réponses associées.',
    available: true,
  ),
  agent(
    label: 'Espace agent',
    icon: Icons.support_agent_rounded,
    description:
        'Prenez en charge les conversations transférées par le chatbot à un agent humain.',
    available: true,
  ),
  parametres(
    label: 'Paramètres',
    icon: Icons.settings_outlined,
    description:
        'Choisissez le mode de réponse, les notifications et la sécurité du compte.',
    available: true,
  );

  const AppModule({
    required this.label,
    required this.icon,
    required this.description,
    required this.available,
  });

  final String label;
  final IconData icon;
  final String description;
  final bool available;

  /// Modules proposés selon le rôle (USER | ADMIN | AGENT) :
  ///  - ADMIN : tout ;
  ///  - AGENT : tableau de bord + espace agent uniquement (jamais les modules d'administration) ;
  ///  - USER  : comme avant, sans les modules réservés au personnel (historique, espace agent, paramètres).
  static List<AppModule> forRole(String? role) {
    switch (role) {
      case 'ADMIN':
        return AppModule.values;
      case 'AGENT':
        return const [AppModule.dashboard, AppModule.agent];
      default:
        return AppModule.values
            .where((m) =>
                m != AppModule.historique &&
                m != AppModule.agent &&
                m != AppModule.parametres)
            .toList();
    }
  }

  /// Module affiché juste après la connexion.
  static AppModule startFor(String? role) =>
      role == 'AGENT' ? AppModule.agent : AppModule.dashboard;
}
