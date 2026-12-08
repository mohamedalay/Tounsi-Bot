package com.projet.tounsibot.dto;

/**
 * enAttente : conversations qui attendent un agent ; enCours : conversations prises en charge (tous agents) ;
 * terminees ; mesConversations : prises en charge par l'agent connecté ; nonLues : à lire (en attente + les miennes).
 */
public record AgentStatsDto(long enAttente, long enCours, long terminees, long mesConversations, long nonLues) {}
