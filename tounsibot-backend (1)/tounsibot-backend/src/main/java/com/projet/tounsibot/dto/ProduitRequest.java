package com.projet.tounsibot.dto;

import java.math.BigDecimal;

/** Corps de POST / PUT /admin/produits. La validation (messages en français) est faite dans ProduitServiceImpl. */
public record ProduitRequest(
        String nom,
        String description,
        BigDecimal prix,      // en DT
        Integer stock,
        String categorie,     // facultatif
        String imageUrl) {}   // facultatif, http(s)
