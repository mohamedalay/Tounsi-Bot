package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Conversation;
import com.projet.tounsibot.Entity.Emetteur;
import com.projet.tounsibot.Entity.Message;
import com.projet.tounsibot.Entity.Role;
import com.projet.tounsibot.Entity.StatutConversation;
import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.ConversationRepository;
import com.projet.tounsibot.Repository.MessageRepository;
import com.projet.tounsibot.Repository.UserRepository;
import com.projet.tounsibot.dto.AgentStatsDto;
import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import com.projet.tounsibot.dto.MessageDto;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

/**
 * Règles de l'espace agent :
 *  - un agent ne voit jamais les conversations EN_COURS (gérées par le chatbot) ;
 *  - EN_ATTENTE --prendre--> TRANSFEREE (agent assigné) --terminer--> TERMINEE --reprendre--> TRANSFEREE ;
 *  - TRANSFEREE --liberer--> EN_ATTENTE (l'agent rend la conversation) ;
 *  - seul l'agent assigné (ou un ADMIN) peut écrire dans / terminer / libérer une conversation TRANSFEREE ;
 *  - tant que la conversation est EN_ATTENTE ou TRANSFEREE, le chatbot ne répond plus (voir ChatServiceImpl).
 */
@Service
public class AgentServiceImpl implements AgentService {
    private final UserRepository users;
    private final ConversationRepository conversations;
    private final MessageRepository messages;
    private final ConversationMapper mapper;

    public AgentServiceImpl(UserRepository users, ConversationRepository conversations,
                            MessageRepository messages, ConversationMapper mapper) {
        this.users = users;
        this.conversations = conversations;
        this.messages = messages;
        this.mapper = mapper;
    }

    // ------------------------------------------------------------------ lecture

    @Override
    @Transactional(readOnly = true)
    public List<ConversationResumeDto> conversations(String email, String statut, String q, boolean miennes) {
        User me = agent(email);
        List<StatutConversation> statuts = statutsVisibles(statut);
        List<Conversation> list = conversations.findByStatutInOrderByDateMiseAJourDescIdDesc(statuts);
        if (miennes) {
            list = list.stream()
                    .filter(c -> c.getAgent() != null && c.getAgent().getId().equals(me.getId()))
                    .toList();
        }
        return mapper.filtrer(mapper.resumes(list, estAdmin(me)), q, null, null, false);
    }

    /** Ouvrir une conversation = la lire : le point « non lu » disparaît (sauf si elle appartient à un autre agent). */
    @Override
    @Transactional
    public ConversationDetailDto detail(String email, Long id) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        StatutConversation s = c.getStatutEffectif();
        boolean lisible = s == StatutConversation.EN_ATTENTE
                || (s == StatutConversation.TRANSFEREE && estProprietaire(c, me));
        if (lisible && c.isNonLu()) {
            c.setNonLu(false);
            conversations.save(c);
        }
        List<Message> msgs = messages.findByConversationIdOrderByDateEnvoiAsc(id);
        return new ConversationDetailDto(mapper.resume(c, msgs, estAdmin(me)), msgs.stream().map(MessageDto::of).toList());
    }

    @Override
    @Transactional(readOnly = true)
    public AgentStatsDto stats(String email) {
        User me = agent(email);
        return new AgentStatsDto(
                conversations.countByStatut(StatutConversation.EN_ATTENTE),
                conversations.countByStatut(StatutConversation.TRANSFEREE),
                conversations.countByStatut(StatutConversation.TERMINEE),
                conversations.countByStatutAndAgentId(StatutConversation.TRANSFEREE, me.getId()),
                conversations.countByStatutAndNonLuTrue(StatutConversation.EN_ATTENTE)
                        + conversations.countByStatutAndAgentIdAndNonLuTrue(StatutConversation.TRANSFEREE, me.getId()));
    }

    // ------------------------------------------------------------------ actions

    @Override
    @Transactional
    public MessageDto envoyer(String email, Long id, String texte) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        StatutConversation s = c.getStatutEffectif();
        if (s == StatutConversation.EN_ATTENTE) {
            throw conflit("Prenez d'abord en charge la conversation pour répondre au client.");
        }
        if (s == StatutConversation.TERMINEE) {
            throw conflit("Cette conversation est terminée. Reprenez-la pour répondre.");
        }
        verifierProprietaire(c, me);

        Message m = new Message();
        m.setConversation(c);
        m.setEmetteur(Emetteur.AGENT);
        m.setAgent(me);
        m.setTexte(texte.trim());
        m.setReconnu(true);
        messages.save(m);

        c.setNonLu(false);
        c.setDateMiseAJour(LocalDateTime.now());
        conversations.save(c);
        return MessageDto.of(m);
    }

    @Override
    @Transactional
    public ConversationResumeDto prendre(String email, Long id) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        StatutConversation s = c.getStatutEffectif();
        if (s == StatutConversation.TRANSFEREE) {
            verifierProprietaire(c, me);               // déjà à moi : rien à faire ; à un autre : 409
            return resume(c, me);
        }
        if (s == StatutConversation.TERMINEE) {
            throw conflit("Cette conversation est terminée : utilisez « Reprendre ».");
        }
        changer(c, StatutConversation.TRANSFEREE, me);
        return resume(c, me);
    }

    @Override
    @Transactional
    public ConversationResumeDto liberer(String email, Long id) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        if (c.getStatutEffectif() != StatutConversation.TRANSFEREE) {
            throw conflit("Seule une conversation prise en charge peut être remise en attente.");
        }
        verifierProprietaire(c, me);
        changer(c, StatutConversation.EN_ATTENTE, null);
        c.setNonLu(true);                              // elle attend à nouveau un agent
        conversations.save(c);
        return resume(c, me);
    }

    @Override
    @Transactional
    public ConversationResumeDto terminer(String email, Long id) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        StatutConversation s = c.getStatutEffectif();
        if (s == StatutConversation.TERMINEE) return resume(c, me);   // idempotent
        if (s == StatutConversation.TRANSFEREE) verifierProprietaire(c, me);
        changer(c, StatutConversation.TERMINEE, c.getAgent() != null ? c.getAgent() : me);
        return resume(c, me);
    }

    @Override
    @Transactional
    public ConversationResumeDto reprendre(String email, Long id) {
        User me = agent(email);
        Conversation c = charger(id);
        verifierAcces(c);
        if (c.getStatutEffectif() != StatutConversation.TERMINEE) {
            throw conflit("Seule une conversation terminée peut être reprise.");
        }
        changer(c, StatutConversation.TRANSFEREE, me);
        return resume(c, me);
    }

    // ------------------------------------------------------------------ utilitaires

    private void changer(Conversation c, StatutConversation statut, User agent) {
        c.setStatut(statut);
        c.setAgent(agent);
        c.setNonLu(false);
        c.setDateMiseAJour(LocalDateTime.now());
        conversations.save(c);
    }

    private ConversationResumeDto resume(Conversation c, User me) {
        return mapper.resume(c, messages.findByConversationIdOrderByDateEnvoiAsc(c.getId()), estAdmin(me));
    }

    private List<StatutConversation> statutsVisibles(String statut) {
        String s = statut == null || statut.isBlank() ? "A_TRAITER" : statut.trim().toUpperCase();
        return switch (s) {
            case "A_TRAITER" -> List.of(StatutConversation.EN_ATTENTE, StatutConversation.TRANSFEREE);
            case "TOUS" -> List.of(StatutConversation.EN_ATTENTE, StatutConversation.TRANSFEREE, StatutConversation.TERMINEE);
            case "EN_ATTENTE" -> List.of(StatutConversation.EN_ATTENTE);
            case "TRANSFEREE" -> List.of(StatutConversation.TRANSFEREE);
            case "TERMINEE" -> List.of(StatutConversation.TERMINEE);
            default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Statut non accessible : " + statut);
        };
    }

    private User agent(String email) {
        User u = users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable."));
        // Contrôle refait en base (le jeton peut dater d'avant un changement de rôle).
        if (!u.isActif() || (u.getRole() != Role.AGENT && u.getRole() != Role.ADMIN)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès réservé aux agents.");
        }
        return u;
    }

    private Conversation charger(Long id) {
        return conversations.findWithUserAndAgentById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Conversation introuvable."));
    }

    private void verifierAcces(Conversation c) {
        if (c.getStatutEffectif() == StatutConversation.EN_COURS) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cette conversation est encore gérée par le chatbot.");
        }
    }

    private void verifierProprietaire(Conversation c, User me) {
        if (!estProprietaire(c, me)) {
            String nom = c.getAgent() == null ? "un autre agent" : c.getAgent().getNom();
            throw conflit("Cette conversation est prise en charge par " + nom + ".");
        }
    }

    private boolean estProprietaire(Conversation c, User me) {
        return estAdmin(me) || c.getAgent() == null || c.getAgent().getId().equals(me.getId());
    }

    private static boolean estAdmin(User u) {
        return u.getRole() == Role.ADMIN;
    }

    private static ResponseStatusException conflit(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }
}
