package com.projet.tounsibot.dto;

import com.projet.tounsibot.Entity.Produit;
import java.math.BigDecimal;

/** statutStock : EN_STOCK, STOCK_FAIBLE ou RUPTURE (calculé côté serveur, source unique de vérité). */
public record ProduitDto(Long id, String nom, String description, BigDecimal prix, int stock,
                         String categorie, String imageUrl, String statutStock) {
    public static ProduitDto of(Produit p) {
        return new ProduitDto(p.getId(), p.getNom(), p.getDescription(), p.getPrix(), p.getStock(),
                p.getCategorie(), p.getImageUrl(), p.statutStock().name());
    }
}
