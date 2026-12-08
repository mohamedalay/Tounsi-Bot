package com.projet.tounsibot.Entity;

import jakarta.persistence.*;
import java.util.LinkedHashSet;
import java.util.Set;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** Une intention = un thème que le bot sait reconnaître, avec ses mots-clés et ses réponses. */
@Entity
@Table(name = "intentions")
@Getter @Setter @NoArgsConstructor
public class Intention {
    /** Code de l'intention de secours : utilisée quand le bot ne comprend pas (voir ChatServiceImpl). */
    public static final String CODE_HORS_SUJET = "HORS_SUJET";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 40)
    private String code;

    @Column(nullable = false, length = 80)
    private String nom;

    @Column(length = 500)
    private String description;

    private boolean active = true;

    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "intention_mots_cles", joinColumns = @JoinColumn(name = "intention_id"))
    @Column(name = "mot_cle", length = 100)
    private Set<String> motsCles = new LinkedHashSet<>();

    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "intention_reponses", joinColumns = @JoinColumn(name = "intention_id"))
    @Column(name = "reponse", length = 1000)
    private Set<String> reponses = new LinkedHashSet<>();
}
