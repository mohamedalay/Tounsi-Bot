package com.projet.tounsibot.dto;

import java.time.LocalDateTime;

/** Une ligne de l'historique / de l'espace agent. clientEmail n'est renseigné que pour l'administrateur. */
public record ConversationResumeDto(
        Long id,
        Long clientId,
        String clientNom,
        String clientEmail,
        String titre,
        String statut,
        String dernierMessage,
        String dernierEmetteur,
        LocalDateTime dateDernierMessage,
        LocalDateTime dateDebut,
        long nbMessages,
        long nbNonCompris,
        boolean necessiteAgent,
        boolean nonLu,
        Long agentId,
        String agentNom) {}
