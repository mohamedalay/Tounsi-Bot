package com.projet.tounsibot.Entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "messages")
@Getter @Setter @NoArgsConstructor
public class Message {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "conversation_id")
    private Conversation conversation;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private Emetteur emetteur;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String texte;

    private String intention;          // code de l'intention détectée (ex: PRIX)

    private boolean reconnu = true;    // false = message non compris par le bot

    private LocalDateTime dateEnvoi = LocalDateTime.now();

    /** Renseigné uniquement pour les messages envoyés par un agent humain (emetteur = AGENT). */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "agent_id")
    private User agent;
}
