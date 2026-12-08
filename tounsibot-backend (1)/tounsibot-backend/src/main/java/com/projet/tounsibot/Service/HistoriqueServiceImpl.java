package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Conversation;
import com.projet.tounsibot.Entity.StatutConversation;
import com.projet.tounsibot.Repository.ConversationRepository;
import com.projet.tounsibot.Repository.MessageRepository;
import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import com.projet.tounsibot.dto.MessageDto;
import java.time.LocalDate;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class HistoriqueServiceImpl implements HistoriqueService {
    private final ConversationRepository conversations;
    private final MessageRepository messages;
    private final ConversationMapper mapper;

    public HistoriqueServiceImpl(ConversationRepository conversations, MessageRepository messages,
                                 ConversationMapper mapper) {
        this.conversations = conversations;
        this.messages = messages;
        this.mapper = mapper;
    }

    @Override
    @Transactional(readOnly = true)
    public List<ConversationResumeDto> conversations(String q, String statut, LocalDate du, LocalDate au,
                                                     boolean nonCompris) {
        StatutConversation s = parseStatut(statut);
        List<Conversation> list = s == null
                ? conversations.findAllByOrderByDateMiseAJourDescIdDesc()
                : conversations.findByStatutInOrderByDateMiseAJourDescIdDesc(List.of(s));
        // L'administrateur voit l'email du client.
        return mapper.filtrer(mapper.resumes(list, true), q, du, au, nonCompris);
    }

    @Override
    @Transactional(readOnly = true)
    public ConversationDetailDto detail(Long id) {
        Conversation c = conversations.findWithUserAndAgentById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Conversation introuvable."));
        var msgs = messages.findByConversationIdOrderByDateEnvoiAsc(id);
        return new ConversationDetailDto(mapper.resume(c, msgs, true), msgs.stream().map(MessageDto::of).toList());
    }

    private static StatutConversation parseStatut(String statut) {
        if (statut == null || statut.isBlank() || statut.equalsIgnoreCase("TOUS")) return null;
        try {
            return StatutConversation.valueOf(statut.trim().toUpperCase());
        } catch (IllegalArgumentException e) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Statut inconnu : " + statut);
        }
    }
}
