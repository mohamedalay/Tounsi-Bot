package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.AgentStatsDto;
import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import com.projet.tounsibot.dto.MessageDto;
import java.util.List;

/** Espace agent humain : accessible aux rôles AGENT et ADMIN. */
public interface AgentService {
    /** statut : A_TRAITER (défaut) | TOUS | EN_ATTENTE | TRANSFEREE | TERMINEE. */
    List<ConversationResumeDto> conversations(String email, String statut, String q, boolean miennes);
    ConversationDetailDto detail(String email, Long id);
    MessageDto envoyer(String email, Long id, String texte);
    ConversationResumeDto prendre(String email, Long id);
    ConversationResumeDto liberer(String email, Long id);
    ConversationResumeDto terminer(String email, Long id);
    ConversationResumeDto reprendre(String email, Long id);
    AgentStatsDto stats(String email);
}
