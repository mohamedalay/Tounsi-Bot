package com.projet.tounsibot.Entity;

/**
 * Cycle de vie d'une conversation.
 *  EN_COURS   : le chatbot répond seul (état par défaut, y compris pour les conversations déjà enregistrées).
 *  EN_ATTENTE : un humain est nécessaire (client l'a demandé, ou le bot ne comprend pas) ; aucun agent n'a encore pris la main.
 *  TRANSFEREE : un agent humain a pris en charge la conversation : le chatbot ne répond plus.
 *  TERMINEE   : conversation clôturée (si le client réécrit, elle repasse à EN_COURS).
 */
public enum StatutConversation { EN_COURS, EN_ATTENTE, TRANSFEREE, TERMINEE }
