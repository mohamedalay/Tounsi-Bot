package com.projet.tounsibot.Repository;

import com.projet.tounsibot.Entity.Produit;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProduitRepository extends JpaRepository<Produit, Long> {
    List<Produit> findAllByOrderByIdDesc();
    boolean existsByNomIgnoreCase(String nom);
    boolean existsByNomIgnoreCaseAndIdNot(String nom, Long id);
}
