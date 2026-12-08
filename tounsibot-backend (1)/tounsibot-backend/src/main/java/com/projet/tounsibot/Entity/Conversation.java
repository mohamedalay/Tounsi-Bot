package com.projet.tounsibot.Entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "conversations")
@Getter @Setter @NoArgsConstructor
public class Conversation {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Le client : l'utilisateur qui discute avec le chatbot. */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id")
    private User user;

    private String titre;

    private LocalDateTime dateDebut = LocalDateTime.now();

    // ---- Espace agent (colonnes ajoutées, nullables : les anciennes lignes restent valides) ----

    /** Colonne VARCHAR (et non ENUM MySQL) pour pouvoir ajouter des statuts plus tard sans migration. */
    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.VARCHAR)
    @Column(length = 20)
    private StatutConversation statut = StatutConversation.EN_COURS;

    /** Agent qui a pris en charge la conversation (null tant que personne ne l'a prise). */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "agent_id")
    private User agent;

    /** Date du dernier message / de la dernière action : sert au tri de l'historique. */
    private LocalDateTime dateMiseAJour = LocalDateTime.now();

    /** true = nouveau message du client que l'agent n'a pas encore ouvert. */
    private boolean nonLu = false;

    /** Les anciennes conversations (statut NULL en base) sont considérées « en cours ». */
    public StatutConversation getStatutEffectif() {
        return statut == null ? StatutConversation.EN_COURS : statut;
    }
}
