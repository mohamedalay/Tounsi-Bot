package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Emetteur;
import com.projet.tounsibot.Entity.Intention;
import com.projet.tounsibot.Repository.*;
import com.projet.tounsibot.dto.IntentionDto;
import com.projet.tounsibot.dto.IntentionRequest;
import com.projet.tounsibot.dto.StatsDto;
import com.projet.tounsibot.dto.UserDto;
import java.text.Normalizer;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AdminServiceImpl implements AdminService {
    private final UserRepository users;
    private final ConversationRepository conversations;
    private final MessageRepository messages;
    private final IntentionRepository intentions;
    private final TextNormalizer normalizer;

    private static final int MAX_NOM = 80;
    private static final int MAX_DESCRIPTION = 500;
    private static final int MAX_MOT_CLE = 100;      // colonne intention_mots_cles.mot_cle
    private static final int MAX_REPONSE = 1000;     // colonne intention_reponses.reponse
    private static final int MAX_MOTS_CLES = 50;
    private static final int MAX_REPONSES = 20;

    public AdminServiceImpl(UserRepository users, ConversationRepository conversations,
                            MessageRepository messages, IntentionRepository intentions,
                            TextNormalizer normalizer) {
        this.users = users;
        this.conversations = conversations;
        this.messages = messages;
        this.intentions = intentions;
        this.normalizer = normalizer;
    }

    @Override
    public List<UserDto> utilisateurs() {
        return users.findAll().stream().map(UserDto::of).toList();
    }

    @Override
    @Transactional(readOnly = true)
    public List<IntentionDto> intentions() {
        return intentions.findAll().stream().map(IntentionDto::of).toList();
    }

    @Override
    public StatsDto stats() {
        return new StatsDto(users.count(), conversations.count(), messages.count(),
                messages.countByEmetteurAndReconnuFalse(Emetteur.USER));
    }

    // ------------------------------------------------------------------
    // Gestion des intentions (CRUD) : le chatbot relit les intentions à chaque message,
    // toute modification est donc prise en compte immédiatement.
    // ------------------------------------------------------------------

    @Override
    @Transactional
    public IntentionDto creerIntention(IntentionRequest req) {
        String nom = nettoyerNom(req);
        if (intentions.existsByNomIgnoreCase(nom)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Une intention porte déjà ce nom.");
        }
        Intention i = new Intention();
        i.setCode(genererCode(nom));
        i.setNom(nom);
        i.setActive(req.active() == null || req.active());
        appliquerContenu(i, req);
        return IntentionDto.of(intentions.save(i));
    }

    @Override
    @Transactional
    public IntentionDto modifierIntention(Long id, IntentionRequest req) {
        Intention i = trouver(id);
        String nom = nettoyerNom(req);
        if (intentions.existsByNomIgnoreCaseAndIdNot(nom, id)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Une intention porte déjà ce nom.");
        }
        i.setNom(nom);                       // le code ne change jamais (il est référencé par messages.intention)
        if (req.active() != null) i.setActive(req.active());
        appliquerContenu(i, req);
        return IntentionDto.of(intentions.save(i));
    }

    @Override
    @Transactional
    public void supprimerIntention(Long id) {
        Intention i = trouver(id);
        if (Intention.CODE_HORS_SUJET.equals(i.getCode())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "L'intention « Hors sujet » est la réponse par défaut du chatbot : elle ne peut pas être supprimée.");
        }
        intentions.delete(i);
    }

    private Intention trouver(Long id) {
        return intentions.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Intention introuvable."));
    }

    private String nettoyerNom(IntentionRequest req) {
        String nom = req.nom() == null ? "" : req.nom().trim();
        if (nom.isEmpty()) throw invalide("Le nom de l'intention est obligatoire.");
        if (nom.length() > MAX_NOM) throw invalide("Le nom ne doit pas dépasser " + MAX_NOM + " caractères.");
        return nom;
    }

    /** Description, phrases exemples et réponses (validées, sans doublons). */
    private void appliquerContenu(Intention i, IntentionRequest req) {
        String desc = req.description() == null ? "" : req.description().trim();
        if (desc.length() > MAX_DESCRIPTION) {
            throw invalide("La description ne doit pas dépasser " + MAX_DESCRIPTION + " caractères.");
        }
        i.setDescription(desc.isEmpty() ? null : desc);

        Set<String> mots = nettoyerMotsCles(req.motsCles());
        // L'intention de secours n'a pas besoin de phrases exemples : elle est utilisée quand rien ne correspond.
        boolean secours = Intention.CODE_HORS_SUJET.equals(i.getCode());
        if (mots.isEmpty() && !secours) throw invalide("Ajoutez au moins une phrase exemple.");

        Set<String> reps = nettoyerReponses(req.reponses());
        if (reps.isEmpty()) throw invalide("Ajoutez au moins une réponse.");

        i.getMotsCles().clear();
        i.getMotsCles().addAll(mots);
        i.getReponses().clear();
        i.getReponses().addAll(reps);
    }

    /** Dédoublonnage sur la forme normalisée (celle que le chatbot compare réellement). */
    private Set<String> nettoyerMotsCles(List<String> brut) {
        Map<String, String> parForme = new LinkedHashMap<>();
        if (brut != null) {
            for (String m : brut) {
                if (m == null || m.isBlank()) continue;
                String t = m.trim();
                if (t.length() > MAX_MOT_CLE) {
                    throw invalide("Une phrase exemple dépasse " + MAX_MOT_CLE + " caractères.");
                }
                String forme = normalizer.normalize(t);
                if (forme.isEmpty()) {
                    throw invalide("Phrase exemple inutilisable (aucune lettre ni chiffre) : « " + t + " ».");
                }
                parForme.putIfAbsent(forme, t);
            }
        }
        if (parForme.size() > MAX_MOTS_CLES) {
            throw invalide("Maximum " + MAX_MOTS_CLES + " phrases exemples par intention.");
        }
        return new LinkedHashSet<>(parForme.values());
    }

    private Set<String> nettoyerReponses(List<String> brut) {
        Set<String> reps = new LinkedHashSet<>();
        if (brut != null) {
            for (String r : brut) {
                if (r == null || r.isBlank()) continue;
                String t = r.trim();
                if (t.length() > MAX_REPONSE) {
                    throw invalide("Une réponse dépasse " + MAX_REPONSE + " caractères.");
                }
                reps.add(t);
            }
        }
        if (reps.size() > MAX_REPONSES) throw invalide("Maximum " + MAX_REPONSES + " réponses par intention.");
        return reps;
    }

    /** Code technique unique (ex. « Suivi de commande » -> SUIVI_DE_COMMANDE). */
    private String genererCode(String nom) {
        String base = Normalizer.normalize(nom, Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "")
                .toUpperCase(Locale.ROOT)
                .replaceAll("[^A-Z0-9]+", "_")
                .replaceAll("^_+|_+$", "");
        if (base.isEmpty()) base = "INTENTION";            // nom écrit uniquement en arabe, par exemple
        if (base.length() > 32) base = base.substring(0, 32).replaceAll("_+$", "");
        String code = base;
        int n = 2;
        while (intentions.findByCode(code).isPresent()) {
            code = base + "_" + n++;
        }
        return code;
    }

    private static ResponseStatusException invalide(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }
}
