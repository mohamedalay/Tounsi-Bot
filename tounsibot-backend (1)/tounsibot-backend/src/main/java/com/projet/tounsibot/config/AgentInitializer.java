package com.projet.tounsibot.config;

import com.projet.tounsibot.Entity.Role;
import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * Crée un compte AGENT de démonstration au premier démarrage (comme DataInitializer le fait pour l'admin).
 * Valeurs modifiables dans application.properties (app.agent.nom / email / password) ; rien n'est recréé s'il existe.
 * Doit s'exécuter APRÈS SchemaMigration (@Order(1)) : la colonne role doit accepter « AGENT ».
 */
@Component
@Order(2)
public class AgentInitializer implements CommandLineRunner {
    private static final Logger log = LoggerFactory.getLogger(AgentInitializer.class);

    private final UserRepository users;
    private final PasswordEncoder encoder;
    private final String nom, email, password;

    public AgentInitializer(UserRepository users, PasswordEncoder encoder,
                            @Value("${app.agent.nom:Agent Support}") String nom,
                            @Value("${app.agent.email:agent@tounsibot.tn}") String email,
                            @Value("${app.agent.password:Agent123!}") String password) {
        this.users = users;
        this.encoder = encoder;
        this.nom = nom;
        this.email = email;
        this.password = password;
    }

    @Override
    public void run(String... args) {
        if (users.existsByEmailIgnoreCase(email)) return;
        User agent = new User();
        agent.setNom(nom);
        agent.setEmail(email.toLowerCase());
        agent.setMotDePasse(encoder.encode(password));
        agent.setRole(Role.AGENT);
        users.save(agent);
        log.info("Compte agent créé : {}", email);
    }
}
