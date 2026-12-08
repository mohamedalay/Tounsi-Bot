package com.projet.tounsibot.dto;

import com.projet.tounsibot.Entity.Message;
import com.projet.tounsibot.Entity.User;
import java.time.LocalDateTime;

/** emetteur = USER (client), BOT (chatbot) ou AGENT (humain). reconnu=false : le bot n'a pas compris ce message. */
public record MessageDto(Long id, String emetteur, String texte, LocalDateTime dateEnvoi,
                         boolean reconnu, String intention, String agentNom) {
    public static MessageDto of(Message m) {
        User a = m.getAgent();
        return new MessageDto(m.getId(), m.getEmetteur().name(), m.getTexte(), m.getDateEnvoi(),
                m.isReconnu(), m.getIntention(), a == null ? null : a.getNom());
    }
}
