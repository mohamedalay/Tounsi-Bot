package com.projet.tounsibot.Repository;

import com.projet.tounsibot.Entity.Conversation;
import com.projet.tounsibot.Entity.StatutConversation;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ConversationRepository extends JpaRepository<Conversation, Long> {
    List<Conversation> findByUserIdOrderByDateDebutDesc(Long userId);

    // ---- Historique (admin) et espace agent : client + agent chargés en une seule requête ----

    @EntityGraph(attributePaths = {"user", "agent"})
    List<Conversation> findAllByOrderByDateMiseAJourDescIdDesc();

    @EntityGraph(attributePaths = {"user", "agent"})
    List<Conversation> findByStatutInOrderByDateMiseAJourDescIdDesc(Collection<StatutConversation> statuts);

    @EntityGraph(attributePaths = {"user", "agent"})
    Optional<Conversation> findWithUserAndAgentById(Long id);

    long countByStatut(StatutConversation statut);

    long countByStatutAndAgentId(StatutConversation statut, Long agentId);

    long countByStatutAndNonLuTrue(StatutConversation statut);

    long countByStatutAndAgentIdAndNonLuTrue(StatutConversation statut, Long agentId);
}
