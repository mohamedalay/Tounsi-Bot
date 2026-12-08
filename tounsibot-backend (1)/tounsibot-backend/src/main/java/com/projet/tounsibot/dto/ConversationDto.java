package com.projet.tounsibot.dto;

import com.projet.tounsibot.Entity.Conversation;
import com.projet.tounsibot.Entity.StatutConversation;
import java.time.LocalDateTime;

/** Vue « client » d'une de ses conversations. agentNom : renseigné seulement quand un agent l'a prise en charge. */
public record ConversationDto(Long id, String titre, LocalDateTime dateDebut, String statut, String agentNom) {
    public static ConversationDto of(Conversation c) {
        StatutConversation s = c.getStatutEffectif();
        String agent = (s == StatutConversation.TRANSFEREE && c.getAgent() != null) ? c.getAgent().getNom() : null;
        return new ConversationDto(c.getId(), c.getTitre(), c.getDateDebut(), s.name(), agent);
    }
}
