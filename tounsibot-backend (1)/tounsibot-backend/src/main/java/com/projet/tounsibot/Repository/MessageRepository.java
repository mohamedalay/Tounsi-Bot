package com.projet.tounsibot.Repository;

import com.projet.tounsibot.Entity.Emetteur;
import com.projet.tounsibot.Entity.Message;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface MessageRepository extends JpaRepository<Message, Long> {
    List<Message> findByConversationIdOrderByDateEnvoiAsc(Long conversationId);
    long countByEmetteurAndReconnuFalse(Emetteur emetteur);

    /** Les 2 derniers messages du client (sert à détecter « 2 messages non compris de suite »). */
    List<Message> findTop2ByConversationIdAndEmetteurOrderByDateEnvoiDescIdDesc(Long conversationId, Emetteur emetteur);

    /** [conversationId, nombre de messages, nombre de messages client non compris] pour chaque conversation. */
    @Query("select m.conversation.id, count(m), "
            + "sum(case when m.emetteur = com.projet.tounsibot.Entity.Emetteur.USER and m.reconnu = false then 1 else 0 end) "
            + "from Message m group by m.conversation.id")
    List<Object[]> statsParConversation();

    /** [conversationId, texte, emetteur, dateEnvoi] du dernier message de chaque conversation. */
    @Query("select m.conversation.id, m.texte, m.emetteur, m.dateEnvoi from Message m "
            + "where m.id in (select max(m2.id) from Message m2 group by m2.conversation.id)")
    List<Object[]> derniersMessages();

    /** Conversations dont au moins un message contient le texte cherché (sans tenir compte de la casse). */
    @Query("select distinct m.conversation.id from Message m where lower(m.texte) like lower(concat('%', :q, '%'))")
    List<Long> conversationIdsContenant(@Param("q") String q);
}
