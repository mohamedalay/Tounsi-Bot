package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import java.time.LocalDate;
import java.util.List;

/** Historique des conversations (lecture seule, réservé à l'administrateur). */
public interface HistoriqueService {
    /** statut : null / « TOUS » = tous ; sinon un nom de StatutConversation. */
    List<ConversationResumeDto> conversations(String q, String statut, LocalDate du, LocalDate au, boolean nonCompris);
    ConversationDetailDto detail(Long id);
}
