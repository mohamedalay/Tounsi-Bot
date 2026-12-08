package com.projet.tounsibot.config;

import com.projet.tounsibot.Entity.Intention;
import com.projet.tounsibot.Entity.Role;
import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.IntentionRepository;
import com.projet.tounsibot.Repository.UserRepository;
import java.util.LinkedHashSet;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * Au premier démarrage : crée le compte admin et les intentions du chatbot.
 * Rien n'est réinséré si les données existent déjà.
 */
@Component
public class DataInitializer implements CommandLineRunner {
    private static final Logger log = LoggerFactory.getLogger(DataInitializer.class);

    private final UserRepository users;
    private final IntentionRepository intentions;
    private final PasswordEncoder encoder;
    private final String adminNom, adminEmail, adminPassword;

    public DataInitializer(UserRepository users, IntentionRepository intentions, PasswordEncoder encoder,
                           @Value("${app.admin.nom}") String adminNom,
                           @Value("${app.admin.email}") String adminEmail,
                           @Value("${app.admin.password}") String adminPassword) {
        this.users = users;
        this.intentions = intentions;
        this.encoder = encoder;
        this.adminNom = adminNom;
        this.adminEmail = adminEmail;
        this.adminPassword = adminPassword;
    }

    @Override
    public void run(String... args) {
        if (!users.existsByEmailIgnoreCase(adminEmail)) {
            User admin = new User();
            admin.setNom(adminNom);
            admin.setEmail(adminEmail.toLowerCase());
            admin.setMotDePasse(encoder.encode(adminPassword));
            admin.setRole(Role.ADMIN);
            users.save(admin);
            log.info("Compte administrateur créé : {}", adminEmail);
        }
        if (intentions.count() == 0) {
            seedIntentions();
            log.info("Intentions du chatbot créées.");
        }
    }

    private void seedIntentions() {
        add("SALUTATION", "Salutation",
                "Ahla w sahla ! Kifech najem n3awnek ? 😊",
                "salam", "ahla", "aslema", "bonjour", "bonsoir", "salut", "مرحبا", "اهلا", "عسلامة");
        add("PRIX", "Prix",
                "Qolli esm el produit w na3tik soumou.",
                "soum", "9adech", "kadech", "prix", "combien", "قداش", "ثمن");
        add("DISPONIBILITE", "Disponibilité",
                "Qolli ay produit yhemmek w nchouf el stock.",
                "disponible", "mawjoud", "stock", "famma", "موجود");
        add("HORAIRES", "Horaires",
                "N5admou men el ithnin lel sebt, men 9h l 19h.",
                "horaire", "horaires", "ouvert", "ta7el", "tsakkar", "wakt el 5edma");
        add("ADRESSE", "Adresse",
                "Mahalna fi Mahdia. T7eb el localisation ?",
                "adresse", "localisation", "win el mahal", "عنوان");
        add("COMMANDE", "Commande",
                "Behi ! Ay produit t7eb tcommandi, w kadech men wa7da ?",
                "commander", "commande", "n7eb nchri", "nheb nchri", "نشري");
        add("LIVRAISON", "Livraison",
                "El livraison fi kol Tounes, men 2 l 4 ayem.",
                "livraison", "tawsil", "livrer", "توصيل");
        add("SUIVI", "Suivi de commande",
                "3tini numéro el commande mte3ek w nchoufelek win wsal.",
                "suivi", "win commande", "wsalet", "tracking");
        add("RETOUR", "Retour / échange",
                "Najem tarja3 wala tbaddel el produit fi 7 ayem, ken mazel ma testa3melouch.",
                "retour", "echange", "arja3", "rembourser");
        add("PAIEMENT", "Paiement",
                "Paiement 3end el livraison (cash) wala bil carte bancaire.",
                "paiement", "carte", "flouci", "cash", "espece");
        add("PROMOTION", "Promotion",
                "Chouf el promotions mte3na fi rubrique Produits.",
                "promo", "promotion", "solde", "remise", "tanzil", "reduction");
        add("RECLAMATION", "Réclamation",
                "Asif 3al mochkla. Conseiller y3ayetlek fi a9reb wa9t.",
                "reclamation", "probleme", "mochkla", "ghalta");
        add("HUMAIN", "Parler à un humain",
                "Behi, conseiller bech ykalmek fi a9reb wa9t.",
                "conseiller", "agent", "humain", "kalmni");
        add("REMERCIEMENT", "Remerciement",
                "Bil hna ! Ken 3andek ay so2el, ena hna 😊",
                "merci", "barakallah", "saha", "yaatik essaha", "يعطيك الصحة");
        add("HORS_SUJET", "Hors sujet",
                "Ma fhemtekch behi. Najem t3awed tekteb bil derja wala bil français ?");
    }

    private void add(String code, String nom, String reponse, String... motsCles) {
        Intention i = new Intention();
        i.setCode(code);
        i.setNom(nom);
        i.setMotsCles(new LinkedHashSet<>(List.of(motsCles)));
        i.setReponses(new LinkedHashSet<>(List.of(reponse)));
        intentions.save(i);
    }
}
