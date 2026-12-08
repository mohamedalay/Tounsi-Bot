package com.projet.tounsibot.Service;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class TextNormalizerTest {
    private final TextNormalizer n = new TextNormalizer();

    @Test
    void garde_les_chiffres_de_l_arabizi() {
        assertEquals("9adech soum hadha produit", n.normalize("  9adech SOUM hadha produit ? "));
    }

    @Test
    void supprime_les_accents() {
        assertEquals("reduction", n.normalize("Réduction"));
    }

    @Test
    void texte_vide_ou_null() {
        assertEquals("", n.normalize(null));
        assertEquals("", n.normalize("  ?! "));
    }
}
