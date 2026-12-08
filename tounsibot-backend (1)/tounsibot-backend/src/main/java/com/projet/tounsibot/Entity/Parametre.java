package com.projet.tounsibot.Entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** Paramètre système (clé / valeur). Table créée automatiquement (ddl-auto=update) ; aucune donnée existante touchée. */
@Entity
@Table(name = "parametres")
@Getter @Setter @NoArgsConstructor
public class Parametre {
    @Id
    @Column(name = "cle", length = 50)
    private String cle;

    @Column(name = "valeur", nullable = false, length = 100)
    private String valeur;

    public Parametre(String cle, String valeur) {
        this.cle = cle;
        this.valeur = valeur;
    }
}
