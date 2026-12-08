package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Conversation;
import com.projet.tounsibot.Entity.Emetteur;
import com.projet.tounsibot.Entity.Message;
import com.projet.tounsibot.Entity.StatutConversation;
import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.MessageRepository;
import com.projet.tounsibot.dto.ConversationResumeDto;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import org.springframework.stereotype.Component;

/** Construit et filtre les ConversationResumeDto (partagé par l'historique admin et l'espace agent). */
@Component
public class ConversationMapper {
    private final MessageRepository messages;

    public ConversationMapper(MessageRepository messages) {
        this.messages = messages;
    }

    /** Plusieurs conversations : 2 requêtes d'agrégat au total (pas de requête par conversation). */
    public List<ConversationResumeDto> resumes(List<Conversation> list, boolean inclureEmail) {
        Map<Long, long[]> stats = new HashMap<>();
        for (Object[] r : messages.statsParConversation()) {
            stats.put(num(r[0]), new long[]{num(r[1]), num(r[2])});
        }
        Map<Long, Object[]> derniers = new HashMap<>();
        for (Object[] r : messages.derniersMessages()) {
            derniers.put(num(r[0]), r);
        }
        return list.stream().map(c -> {
            long[] s = stats.getOrDefault(c.getId(), new long[]{0, 0});
            Object[] d = derniers.get(c.getId());
            return build(c, s[0], s[1],
                    d == null ? null : (String) d[1],
                    d == null ? null : ((Emetteur) d[2]).name(),
                    d == null ? null : (LocalDateTime) d[3],
                    inclureEmail);
        }).toList();
    }

    /** Une seule conversation dont on a déjà les messages. */
    public ConversationResumeDto resume(Conversation c, List<Message> msgs, boolean inclureEmail) {
        long nonCompris = msgs.stream().filter(m -> m.getEmetteur() == Emetteur.USER && !m.isReconnu()).count();
        Message last = msgs.isEmpty() ? null : msgs.get(msgs.size() - 1);
        return build(c, msgs.size(), nonCompris,
                last == null ? null : last.getTexte(),
                last == null ? null : last.getEmetteur().name(),
                last == null ? null : last.getDateEnvoi(),
                inclureEmail);
    }

    /** Recherche texte + période (sur la date du dernier message) + « non compris seulement ». */
    public List<ConversationResumeDto> filtrer(List<ConversationResumeDto> src, String q, LocalDate du, LocalDate au,
                                               boolean nonComprisSeulement) {
        String needle = q == null ? "" : q.trim().toLowerCase(Locale.ROOT);
        Set<Long> idsParTexte = needle.isEmpty() ? Set.of() : new HashSet<>(messages.conversationIdsContenant(needle));
        return src.stream().filter(c -> {
            if (nonComprisSeulement && c.nbNonCompris() == 0) return false;
            LocalDateTime d = c.dateDernierMessage();
            if (du != null && (d == null || d.toLocalDate().isBefore(du))) return false;
            if (au != null && (d == null || d.toLocalDate().isAfter(au))) return false;
            if (needle.isEmpty()) return true;
            return idsParTexte.contains(c.id())
                    || contient(c.clientNom(), needle)
                    || contient(c.clientEmail(), needle)
                    || contient(c.titre(), needle)
                    || contient(c.dernierMessage(), needle)
                    || String.valueOf(c.id()).equals(needle)
                    || ("#" + c.id()).equals(needle);
        }).toList();
    }

    private ConversationResumeDto build(Conversation c, long nb, long nonCompris, String dernierTexte,
                                        String dernierEmetteur, LocalDateTime dateDernier, boolean inclureEmail) {
        User u = c.getUser();
        User a = c.getAgent();
        StatutConversation s = c.getStatutEffectif();
        String nom = (u.getNom() == null || u.getNom().isBlank()) ? "Client #" + u.getId() : u.getNom();
        boolean humain = s == StatutConversation.EN_ATTENTE || s == StatutConversation.TRANSFEREE;
        LocalDateTime date = dateDernier != null ? dateDernier : (c.getDateMiseAJour() != null ? c.getDateMiseAJour() : c.getDateDebut());
        return new ConversationResumeDto(
                c.getId(), u.getId(), nom, inclureEmail ? u.getEmail() : null, c.getTitre(), s.name(),
                dernierTexte, dernierEmetteur, date, c.getDateDebut(),
                nb, nonCompris,
                s == StatutConversation.EN_ATTENTE,
                c.isNonLu() && humain,
                a == null ? null : a.getId(), a == null ? null : a.getNom());
    }

    private static boolean contient(String texte, String needle) {
        return texte != null && texte.toLowerCase(Locale.ROOT).contains(needle);
    }

    private static long num(Object o) {
        return o == null ? 0L : ((Number) o).longValue();
    }
}
