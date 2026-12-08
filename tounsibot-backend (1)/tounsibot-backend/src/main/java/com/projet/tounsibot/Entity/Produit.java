package com.projet.tounsibot.Entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** Un produit du catalogue du commerçant (table « produits », créée automatiquement par ddl-auto=update). */
@Entity
@Table(name = "produits")
@Getter @Setter @NoArgsConstructor
public class Produit {

    /** En dessous (ou égal) à ce seuil, le stock est considéré « faible ». */
    public static final int SEUIL_STOCK_FAIBLE = 5;

    public enum StatutStock { EN_STOCK, STOCK_FAIBLE, RUPTURE }

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 120)
    private String nom;

    @Column(length = 1000)
    private String description;

    /** Prix en dinars tunisiens (3 décimales = millimes). */
    @Column(nullable = false, precision = 10, scale = 3)
    private BigDecimal prix;

    @Column(nullable = false)
    private int stock;

    @Column(length = 60)
    private String categorie;

    /** URL http(s) de l'image (pas de téléversement de fichier pour l'instant). */
    @Column(length = 500)
    private String imageUrl;

    @Column(nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();

    public StatutStock statutStock() {
        if (stock <= 0) return StatutStock.RUPTURE;
        if (stock <= SEUIL_STOCK_FAIBLE) return StatutStock.STOCK_FAIBLE;
        return StatutStock.EN_STOCK;
    }
}
