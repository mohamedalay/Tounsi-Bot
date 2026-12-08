package com.projet.tounsibot.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Petite migration automatique et SANS perte de données, exécutée avant tout le reste au démarrage.
 *
 * Pourquoi : avec Hibernate 6 + MySQL, les colonnes users.role et messages.emetteur ont pu être créées en
 * ENUM('USER','ADMIN') / ENUM('USER','BOT'). « ddl-auto=update » ne modifie jamais une colonne existante,
 * donc les nouvelles valeurs AGENT seraient refusées. On passe ces deux colonnes en VARCHAR (valeurs conservées).
 * Elle initialise aussi les nouvelles colonnes des conversations déjà enregistrées.
 * Chaque étape est idempotente : sans effet si déjà faite.
 */
@Component
@Order(1)
public class SchemaMigration implements CommandLineRunner {
    private static final Logger log = LoggerFactory.getLogger(SchemaMigration.class);
    private final JdbcTemplate jdbc;

    public SchemaMigration(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void run(String... args) {
        enumVersVarchar("messages", "emetteur", 10);
        enumVersVarchar("users", "role", 10);
        executer("UPDATE conversations SET statut = 'EN_COURS' WHERE statut IS NULL OR statut = ''");
        executer("UPDATE conversations c SET c.date_mise_a_jour = COALESCE("
                + "(SELECT MAX(m.date_envoi) FROM messages m WHERE m.conversation_id = c.id), c.date_debut) "
                + "WHERE c.date_mise_a_jour IS NULL");
    }

    private void enumVersVarchar(String table, String colonne, int taille) {
        try {
            String type = jdbc.queryForObject(
                    "SELECT data_type FROM information_schema.columns "
                            + "WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?",
                    String.class, table, colonne);
            if ("enum".equalsIgnoreCase(type)) {
                jdbc.execute("ALTER TABLE " + table + " MODIFY COLUMN " + colonne + " VARCHAR(" + taille + ") NOT NULL");
                log.info("Colonne {}.{} convertie de ENUM en VARCHAR({}).", table, colonne, taille);
            }
        } catch (Exception e) {
            log.warn("Migration {}.{} ignorée : {}", table, colonne, e.getMessage());
        }
    }

    private void executer(String sql) {
        try {
            jdbc.execute(sql);
        } catch (Exception e) {
            log.warn("Migration ignorée ({}) : {}", sql, e.getMessage());
        }
    }
}
