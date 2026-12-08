package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Intention;
import com.projet.tounsibot.Entity.Produit;
import com.projet.tounsibot.Repository.IntentionRepository;
import com.projet.tounsibot.Repository.ProduitRepository;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.springframework.stereotype.Component;

/**
 * Réponses du chatbot sur les produits, prix et disponibilité, construites UNIQUEMENT à partir
 * de la table « produits » (aucun prix ni quantité n'est écrit en dur).
 *
 * Quand intervient-il ? (appelé par ChatServiceImpl)
 *  - intention détectée PRIX ou DISPONIBILITE  -> toujours ;
 *  - aucune intention détectée                 -> seulement si le message contient un mot du
 *    vocabulaire « prix / stock / liste de produits » ci-dessous (ex : « Ch7al soumha ? »,
 *    « Fama menha ? », « Chnowa les produits disponibles ? ») ;
 *  - toute autre intention                     -> jamais (le comportement existant est conservé).
 */
@Component
public class ProduitChatResponder {

    /** code = code d'intention à enregistrer sur le message (PRIX ou DISPONIBILITE : codes existants). */
    public record Reponse(String code, String texte) {}

    static final String CODE_PRIX = "PRIX";
    static final String CODE_DISPONIBILITE = "DISPONIBILITE";

    private static final int MAX_LISTE = 8;
    private static final int MAX_CANDIDATS = 5;

    // Vocabulaire (forme normalisée par TextNormalizer : minuscules, sans accents ni ponctuation).
    private static final Set<String> MOTS_PRIX = Set.copyOf(List.of(
            "soum", "soumha", "soumou", "soumhom", "ch7al", "chhal", "cha7al", "9adech", "9addech",
            "kadech", "qadech", "prix", "combien", "tarif", "ثمن", "قداش", "شحال", "سعر", "بكم"));
    private static final Set<String> MOTS_STOCK = Set.copyOf(List.of(
            "stock", "fama", "famma", "fema", "menha", "mawjoud", "mawjouda", "mawjoudin",
            "disponible", "disponibles", "dispo", "موجود", "متوفر", "فما"));
    /** Pluriels uniquement : « produit » au singulier désigne un produit précis (« soum hadha produit »). */
    private static final Set<String> MOTS_LISTE = Set.copyOf(List.of(
            "produits", "articles", "catalogue", "منتوجات", "منتجات", "سلع"));
    /** Mots du nom d'un produit qui ne servent pas à l'identifier. */
    private static final Set<String> MOTS_VIDES = Set.copyOf(List.of(
            "les", "des", "pour", "avec", "une", "the", "and", "mte3", "produit", "article"));

    private final ProduitRepository produits;
    private final IntentionRepository intentions;
    private final TextNormalizer normalizer;

    public ProduitChatResponder(ProduitRepository produits, IntentionRepository intentions,
                                TextNormalizer normalizer) {
        this.produits = produits;
        this.intentions = intentions;
        this.normalizer = normalizer;
    }

    /**
     * @param codeIntention code de l'intention détectée par le chatbot (null si aucune)
     * @param normalise     message du client, déjà normalisé
     * @return la réponse produit, ou vide si ce message n'est pas une question sur les produits
     */
    public Optional<Reponse> repondre(String codeIntention, String normalise) {
        if (normalise == null || normalise.isBlank()) return Optional.empty();
        Set<String> mots = new LinkedHashSet<>(Arrays.asList(normalise.split(" ")));
        boolean veutListe = contient(mots, MOTS_LISTE);

        String code;
        if (codeIntention == null) {
            boolean prix = contient(mots, MOTS_PRIX);
            boolean stock = contient(mots, MOTS_STOCK);
            if (!prix && !stock && !veutListe) return Optional.empty();
            code = prix ? CODE_PRIX : CODE_DISPONIBILITE;
            // L'administrateur a désactivé l'intention correspondante : on la respecte.
            if (!actif(code)) return Optional.empty();
        } else if (CODE_PRIX.equals(codeIntention) || CODE_DISPONIBILITE.equals(codeIntention)) {
            code = codeIntention;
        } else {
            return Optional.empty();
        }

        List<Produit> catalogue = new ArrayList<>(produits.findAll());
        catalogue.sort(Comparator.comparing(p -> p.getNom().toLowerCase()));
        if (catalogue.isEmpty()) {
            return Optional.of(new Reponse(code, "Asif, ma famma 7atta produit fil catalogue 7alyan."));
        }

        List<Produit> trouves = identifier(mots, normalise, catalogue);
        if (trouves.isEmpty()) {
            return Optional.of(veutListe ? liste(code, catalogue) : precision(code, catalogue));
        }
        if (trouves.size() == 1) {
            return Optional.of(new Reponse(code, detail(trouves.get(0), CODE_PRIX.equals(code))));
        }
        return Optional.of(new Reponse(code, plusieurs(trouves)));
    }

    // ------------------------------------------------------------------
    // Identification du produit cité dans le message
    // ------------------------------------------------------------------

    private List<Produit> identifier(Set<String> mots, String normalise, List<Produit> catalogue) {
        String texte = " " + normalise + " ";
        List<Produit> forts = new ArrayList<>();
        List<Produit> faibles = new ArrayList<>();

        for (Produit p : catalogue) {
            String nom = normalizer.normalize(p.getNom());
            if (nom.isEmpty()) continue;
            if (texte.contains(" " + nom + " ")) {          // le nom complet est écrit tel quel
                forts.add(p);
                continue;
            }
            List<String> significatifs = Arrays.stream(nom.split(" "))
                    .filter(t -> t.length() >= 3 && !MOTS_VIDES.contains(t)
                            && !MOTS_PRIX.contains(t) && !MOTS_STOCK.contains(t) && !MOTS_LISTE.contains(t))
                    .toList();
            if (significatifs.isEmpty()) continue;
            long presents = significatifs.stream().filter(t -> present(t, mots)).count();
            if (presents == significatifs.size()) forts.add(p);
            else if (presents > 0) faibles.add(p);
        }

        if (!forts.isEmpty()) {
            // « casque » est écarté si « casque bluetooth » est aussi cité (le plus précis l'emporte).
            List<Produit> res = new ArrayList<>();
            for (Produit p : forts) {
                String np = " " + normalizer.normalize(p.getNom()) + " ";
                boolean inclus = false;
                for (Produit q : forts) {
                    String nq = " " + normalizer.normalize(q.getNom()) + " ";
                    if (q != p && nq.length() > np.length() && nq.contains(np)) {
                        inclus = true;
                        break;
                    }
                }
                if (!inclus) res.add(p);
            }
            return res.stream().limit(MAX_CANDIDATS).toList();
        }
        return faibles.stream().limit(MAX_CANDIDATS).toList();
    }

    /** Le mot du produit est dans le message (au pluriel / avec suffixe accepté si ≥ 4 lettres). */
    private static boolean present(String motProduit, Set<String> mots) {
        if (mots.contains(motProduit)) return true;
        return motProduit.length() >= 4 && mots.stream().anyMatch(m -> m.startsWith(motProduit));
    }

    // ------------------------------------------------------------------
    // Rédaction des réponses
    // ------------------------------------------------------------------

    private static String detail(Produit p, boolean questionPrix) {
        String prix = dt(p.getPrix());
        if (questionPrix) {
            String s = p.getNom() + " soumou " + prix + ".";
            if (p.getStock() <= 0) s += " Ama el produit indisponible 7alyan (rupture de stock).";
            return s;
        }
        if (p.getStock() <= 0) {
            return "Asif, " + p.getNom() + " est indisponible 7alyan (rupture de stock).";
        }
        String s = "Eyh, " + p.getNom() + " mawjoud : " + p.getStock() + " pièce"
                + (p.getStock() > 1 ? "s" : "") + " fi el stock. Soumou " + prix + ".";
        if (p.statutStock() == Produit.StatutStock.STOCK_FAIBLE) s += " Stock limité.";
        return s;
    }

    private static String plusieurs(List<Produit> ps) {
        StringBuilder sb = new StringBuilder("L9it barcha produits qrib li t9olou :");
        for (Produit p : ps) sb.append("\n• ").append(ligne(p));
        sb.append("\nAy wa7ed fihom yhemmek ?");
        return sb.toString();
    }

    private static Reponse liste(String code, List<Produit> catalogue) {
        List<Produit> dispo = catalogue.stream().filter(p -> p.getStock() > 0).toList();
        if (dispo.isEmpty()) {
            return new Reponse(code, "Asif, ma famma 7atta produit disponible 7alyan.");
        }
        StringBuilder sb = new StringBuilder("Hedhom les produits disponibles :");
        for (Produit p : dispo.stream().limit(MAX_LISTE).toList()) sb.append("\n• ").append(ligne(p));
        if (dispo.size() > MAX_LISTE) {
            sb.append("\n… w ").append(dispo.size() - MAX_LISTE).append(" produits okhra.");
        }
        return new Reponse(code, sb.toString());
    }

    private static Reponse precision(String code, List<Produit> catalogue) {
        String exemples = String.join(", ", catalogue.stream().limit(3).map(Produit::getNom).toList());
        return new Reponse(code, "Qolli esm el produit li yhemmek bech nraja3lek el soum wel disponibilité. "
                + "Par exemple : " + exemples + ".");
    }

    private static String ligne(Produit p) {
        String etat = switch (p.statutStock()) {
            case RUPTURE -> "indisponible";
            case STOCK_FAIBLE -> "stock limité : " + p.getStock();
            case EN_STOCK -> p.getStock() + " en stock";
        };
        return p.getNom() + " — " + dt(p.getPrix()) + " (" + etat + ")";
    }

    /** 35.000 -> « 35 DT » ; 12.500 -> « 12,5 DT » ; 9.990 -> « 9,99 DT ». */
    static String dt(BigDecimal prix) {
        BigDecimal v = prix.stripTrailingZeros();
        if (v.scale() < 0) v = v.setScale(0);
        return v.toPlainString().replace('.', ',') + " DT";
    }

    private static boolean contient(Set<String> mots, Set<String> vocabulaire) {
        for (String m : mots) if (vocabulaire.contains(m)) return true;
        return false;
    }

    private boolean actif(String code) {
        return intentions.findByCode(code).map(Intention::isActive).orElse(true);
    }
}
