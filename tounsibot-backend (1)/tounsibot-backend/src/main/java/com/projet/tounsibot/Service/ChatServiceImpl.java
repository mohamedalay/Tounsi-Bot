package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.*;
import com.projet.tounsibot.Repository.*;
import com.projet.tounsibot.dto.*;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ChatServiceImpl implements ChatService {

    private static final String FALLBACK_CODE = "HORS_SUJET";
    private static final String FALLBACK_TEXT =
            "Ma fhemtekch behi. Najem t3awed tekteb bil derja wala bil français ?";
    /** Intentions qui demandent un humain (codes créés par DataInitializer) : la conversation passe « en attente d'agent ». */
    private static final Set<String> CODES_TRANSFERT = Set.of("HUMAIN", "RECLAMATION");
    private static final String TEXTE_TRANSFERT =
            "Ma fhemtekch behi. Bech nwasslek bi conseiller ykalmek fi a9reb wa9t 🙏";
    /** Mode « Avec agent humain » (Paramètres) : toute nouvelle conversation est confiée à un agent. */
    private static final String TEXTE_MODE_AGENT =
            "Merci ! Bech nwasslek bi conseiller ykalmek fi a9reb wa9t 🙏";

    private final UserRepository users;
    private final ConversationRepository conversations;
    private final MessageRepository messages;
    private final IntentionRepository intentions;
    private final TextNormalizer normalizer;
    private final ProduitChatResponder produitChat;
    private final ParametreService parametres;

    public ChatServiceImpl(UserRepository users, ConversationRepository conversations,
                           MessageRepository messages, IntentionRepository intentions,
                           TextNormalizer normalizer, ProduitChatResponder produitChat,
                           ParametreService parametres) {
        this.users = users;
        this.conversations = conversations;
        this.messages = messages;
        this.intentions = intentions;
        this.normalizer = normalizer;
        this.produitChat = produitChat;
        this.parametres = parametres;
    }

    @Override
    @Transactional
    public ChatResponse envoyerMessage(String email, ChatRequest req) {
        User user = findUser(email);

        Conversation conv;
        if (req.conversationId() == null) {
            conv = new Conversation();
            conv.setUser(user);
            String t = req.texte().trim();
            conv.setTitre(t.length() > 40 ? t.substring(0, 40) + "…" : t);
            conv = conversations.save(conv);
        } else {
            conv = findConversation(user, req.conversationId());
        }

        // Conversation terminée : si le client réécrit, le chatbot reprend la main.
        if (conv.getStatutEffectif() == StatutConversation.TERMINEE) {
            conv.setStatut(StatutConversation.EN_COURS);
            conv.setAgent(null);
            conv.setNonLu(false);
        }

        // Conversation confiée à un humain : on enregistre le message du client mais le chatbot reste silencieux
        // (sinon bot et agent répondraient en même temps).
        StatutConversation statut = conv.getStatutEffectif();
        if (statut == StatutConversation.EN_ATTENTE || statut == StatutConversation.TRANSFEREE) {
            Message pourAgent = new Message();
            pourAgent.setConversation(conv);
            pourAgent.setEmetteur(Emetteur.USER);
            pourAgent.setTexte(req.texte().trim());
            pourAgent.setReconnu(true);
            messages.save(pourAgent);
            conv.setNonLu(true);
            conv.setDateMiseAJour(LocalDateTime.now());
            conversations.save(conv);
            return new ChatResponse(conv.getId(), null, null, true, statut.name());
        }

        String normalise = normalizer.normalize(req.texte());
        Intention intention = detect(normalise);
        // Questions sur les produits / prix / stock : réponse construite à partir des données réelles (MySQL).
        Optional<ProduitChatResponder.Reponse> produit =
                produitChat.repondre(intention == null ? null : intention.getCode(), normalise);
        boolean reconnu = intention != null || produit.isPresent();
        String code = produit.map(ProduitChatResponder.Reponse::code)
                .orElse(intention != null ? intention.getCode() : null);

        Message in = new Message();
        in.setConversation(conv);
        in.setEmetteur(Emetteur.USER);
        in.setTexte(req.texte().trim());
        in.setIntention(reconnu ? code : null);
        in.setReconnu(reconnu);
        messages.save(in);

        // Faut-il passer la main à un humain ? (demande explicite, ou 2 messages non compris de suite)
        boolean demandeHumain = reconnu && code != null && CODES_TRANSFERT.contains(code);
        boolean nonComprisRepete = !reconnu && deuxDerniersNonCompris(conv.getId());
        boolean modeAgent = parametres.modeAgentHumain();
        boolean transfert = demandeHumain || nonComprisRepete || modeAgent;

        String texte = modeAgent
                ? TEXTE_MODE_AGENT
                : nonComprisRepete
                ? TEXTE_TRANSFERT
                : produit.map(ProduitChatResponder.Reponse::texte)
                        .orElseGet(() -> reconnu ? pickResponse(intention) : fallbackText());
        Message out = new Message();
        out.setConversation(conv);
        out.setEmetteur(Emetteur.BOT);
        out.setTexte(texte);
        out.setIntention(reconnu ? code : FALLBACK_CODE);
        out.setReconnu(reconnu);
        messages.save(out);

        if (transfert) {
            conv.setStatut(StatutConversation.EN_ATTENTE);
            conv.setAgent(null);
            conv.setNonLu(true);
        }
        conv.setDateMiseAJour(LocalDateTime.now());
        conversations.save(conv);

        return new ChatResponse(conv.getId(), MessageDto.of(out), out.getIntention(), reconnu,
                conv.getStatutEffectif().name());
    }

    private boolean deuxDerniersNonCompris(Long conversationId) {
        List<Message> derniers = messages
                .findTop2ByConversationIdAndEmetteurOrderByDateEnvoiDescIdDesc(conversationId, Emetteur.USER);
        return derniers.size() == 2 && derniers.stream().noneMatch(Message::isReconnu);
    }

    @Override
    @Transactional(readOnly = true)
    public List<ConversationDto> mesConversations(String email) {
        return conversations.findByUserIdOrderByDateDebutDesc(findUser(email).getId())
                .stream().map(ConversationDto::of).toList();
    }

    @Override
    @Transactional(readOnly = true)
    public ConversationDto maConversation(String email, Long conversationId) {
        return ConversationDto.of(findConversation(findUser(email), conversationId));
    }

    @Override
    @Transactional(readOnly = true)
    public List<MessageDto> messagesDeConversation(String email, Long conversationId) {
        Conversation conv = findConversation(findUser(email), conversationId);
        return messages.findByConversationIdOrderByDateEnvoiAsc(conv.getId())
                .stream().map(MessageDto::of).toList();
    }

    /** Détection par mots-clés : le mot-clé le plus long trouvé dans le message l'emporte. */
    Intention detect(String normalise) {
        if (normalise.isBlank()) return null;
        String texte = " " + normalise + " ";
        Intention best = null;
        int bestScore = 0;
        for (Intention i : intentions.findAll()) {
            if (!i.isActive() || FALLBACK_CODE.equals(i.getCode())) continue;
            for (String mot : i.getMotsCles()) {
                String kw = normalizer.normalize(mot);
                if (!kw.isEmpty() && texte.contains(" " + kw + " ") && kw.length() > bestScore) {
                    bestScore = kw.length();
                    best = i;
                }
            }
        }
        return best;
    }

    private String pickResponse(Intention intention) {
        List<String> list = new ArrayList<>(intention.getReponses());
        if (list.isEmpty()) return fallbackText();
        return list.get(ThreadLocalRandom.current().nextInt(list.size()));
    }

    private String fallbackText() {
        return intentions.findByCode(FALLBACK_CODE)
                .map(i -> new ArrayList<>(i.getReponses()))
                .filter(l -> !l.isEmpty())
                .map(l -> l.get(0))
                .orElse(FALLBACK_TEXT);
    }

    private User findUser(String email) {
        return users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable."));
    }

    private Conversation findConversation(User user, Long id) {
        Conversation c = conversations.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Conversation introuvable."));
        if (!c.getUser().getId().equals(user.getId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé.");
        }
        return c;
    }
}
