package com.projet.tounsibot.Repository;

import com.projet.tounsibot.Entity.Intention;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface IntentionRepository extends JpaRepository<Intention, Long> {
    Optional<Intention> findByCode(String code);
    boolean existsByNomIgnoreCase(String nom);
    boolean existsByNomIgnoreCaseAndIdNot(String nom, Long id);
}
