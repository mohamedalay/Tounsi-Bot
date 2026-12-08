package com.projet.tounsibot.Service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.projet.tounsibot.Entity.Intention;
import com.projet.tounsibot.Entity.Produit;
import com.projet.tounsibot.Repository.IntentionRepository;
import com.projet.tounsibot.Repository.ProduitRepository;
import java.lang.reflect.Proxy;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** Le chatbot ne répond sur les produits qu'avec les données de la table « produits ». */
class ProduitChatResponderTest {

    private final TextNormalizer normalizer = new TextNormalizer();
    private final List<Produit> catalogue = new ArrayList<>();
    private final List<Intention> intentions = new ArrayList<>();
    private ProduitChatResponder responder;

    @BeforeEach
    void init() {
        ProduitRepository produits = (ProduitRepository) Proxy.newProxyInstance(
                getClass().getClassLoader(), new Class<?>[]{ProduitRepository.class},
                (p, m, a) -> m.getName().equals("findAll") ? new ArrayList<>(catalogue) : unsupported(m.getName()));
        IntentionRepository repo = (IntentionRepository) Proxy.newProxyInstance(
                getClass().getClassLoader(), new Class<?>[]{IntentionRepository.class},
                (p, m, a) -> m.getName().equals("findByCode")
                        ? intentions.stream().filter(i -> i.getCode().equals(a[0])).findFirst()
                        : unsupported(m.getName()));
        responder = new ProduitChatResponder(produits, repo, normalizer);

        produit("T-shirt coton", "35", 12);
        produit("Casque Bluetooth", "45", 3);
        produit("Chaussures sport", "89", 0);
    }

    private static Object unsupported(String name) {
        throw new UnsupportedOperationException(name);
    }

    private void produit(String nom, String prix, int stock) {
        Produit p = new Produit();
        p.setNom(nom);
        p.setPrix(new BigDecimal(prix));
        p.setStock(stock);
        catalogue.add(p);
    }

    private Optional<ProduitChatResponder.Reponse> ask(String code, String message) {
        return responder.repondre(code, normalizer.normalize(message));
    }

    @Test
    void prix_d_un_produit_vient_de_la_base() {
        assertEquals("Casque Bluetooth soumou 45 DT.", ask("PRIX", "9adech soumha el casque ?").orElseThrow().texte());
    }

    @Test
    void ch7al_est_compris_meme_sans_mot_cle_d_intention() {
        var r = ask(null, "Ch7al soum t-shirt").orElseThrow();
        assertEquals("T-shirt coton soumou 35 DT.", r.texte());
        assertEquals("PRIX", r.code());
    }

    @Test
    void stock_zero_est_indisponible() {
        String t = ask("DISPONIBILITE", "Fama stock chaussures sport ?").orElseThrow().texte();
        assertTrue(t.contains("indisponible"));
        assertFalse(t.contains("mawjoud"));
    }

    @Test
    void stock_faible_donne_la_quantite_reelle() {
        String t = ask(null, "Fama menha casque").orElseThrow().texte();
        assertTrue(t.contains("3 pièces"));
        assertTrue(t.contains("Stock limité"));
    }

    @Test
    void produit_non_identifie_demande_une_precision() {
        String t = ask("PRIX", "9adech soumha ?").orElseThrow().texte();
        assertTrue(t.startsWith("Qolli esm el produit"));
        assertTrue(t.contains("Casque Bluetooth"));
    }

    @Test
    void liste_des_produits_disponibles_exclut_les_ruptures() {
        String t = ask(null, "Chnowa les produits disponibles ?").orElseThrow().texte();
        assertTrue(t.contains("T-shirt coton — 35 DT (12 en stock)"));
        assertTrue(t.contains("Casque Bluetooth — 45 DT (stock limité : 3)"));
        assertFalse(t.contains("Chaussures"));
    }

    @Test
    void catalogue_vide_n_invente_rien() {
        catalogue.clear();
        String t = ask("PRIX", "9adech soumha el casque").orElseThrow().texte();
        assertTrue(t.contains("catalogue"));
        assertFalse(t.contains("DT"));
    }

    @Test
    void les_autres_intentions_ne_sont_pas_touchees() {
        assertTrue(ask("LIVRAISON", "Fama livraison ?").isEmpty());
        assertTrue(ask(null, "blabla xyz").isEmpty());
    }

    @Test
    void intention_desactivee_par_l_admin_est_respectee() {
        Intention prix = new Intention();
        prix.setCode("PRIX");
        prix.setActive(false);
        intentions.add(prix);
        assertTrue(ask(null, "Ch7al soum t-shirt").isEmpty());
    }

    @Test
    void le_nom_le_plus_precis_l_emporte() {
        produit("Casque", "20", 5);
        assertEquals("Casque Bluetooth soumou 45 DT.", ask("PRIX", "9adech casque bluetooth").orElseThrow().texte());
        assertEquals("Casque soumou 20 DT.", ask("PRIX", "9adech casque").orElseThrow().texte());
    }

    @Test
    void format_des_prix() {
        assertEquals("12,5 DT", ProduitChatResponder.dt(new BigDecimal("12.500")));
        assertEquals("1250 DT", ProduitChatResponder.dt(new BigDecimal("1250.000")));
    }
}
