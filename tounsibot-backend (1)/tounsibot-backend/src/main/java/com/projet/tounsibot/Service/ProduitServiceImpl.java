package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Produit;
import com.projet.tounsibot.Repository.ProduitRepository;
import com.projet.tounsibot.dto.ProduitDto;
import com.projet.tounsibot.dto.ProduitRequest;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ProduitServiceImpl implements ProduitService {

    private static final int MAX_NOM = 120;
    private static final int MAX_DESCRIPTION = 1000;
    private static final int MAX_CATEGORIE = 60;
    private static final int MAX_IMAGE_URL = 500;
    private static final BigDecimal MAX_PRIX = new BigDecimal("1000000");
    private static final int MAX_STOCK = 1_000_000;

    private final ProduitRepository produits;

    public ProduitServiceImpl(ProduitRepository produits) {
        this.produits = produits;
    }

    @Override
    @Transactional(readOnly = true)
    public List<ProduitDto> lister() {
        return produits.findAllByOrderByIdDesc().stream().map(ProduitDto::of).toList();
    }

    @Override
    @Transactional
    public ProduitDto creer(ProduitRequest req) {
        Produit p = new Produit();
        appliquer(p, req, null);
        return ProduitDto.of(produits.save(p));
    }

    @Override
    @Transactional
    public ProduitDto modifier(Long id, ProduitRequest req) {
        Produit p = trouver(id);
        appliquer(p, req, id);
        return ProduitDto.of(produits.save(p));
    }

    @Override
    @Transactional
    public void supprimer(Long id) {
        produits.delete(trouver(id));
    }

    private Produit trouver(Long id) {
        return produits.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Produit introuvable."));
    }

    /** Valide la requête puis copie les champs (idCourant == null : création). */
    private void appliquer(Produit p, ProduitRequest req, Long idCourant) {
        String nom = req.nom() == null ? "" : req.nom().trim();
        if (nom.isEmpty()) throw invalide("Le nom du produit est obligatoire.");
        if (nom.length() > MAX_NOM) throw invalide("Le nom ne doit pas dépasser " + MAX_NOM + " caractères.");
        boolean doublon = idCourant == null
                ? produits.existsByNomIgnoreCase(nom)
                : produits.existsByNomIgnoreCaseAndIdNot(nom, idCourant);
        if (doublon) throw new ResponseStatusException(HttpStatus.CONFLICT, "Un produit porte déjà ce nom.");

        if (req.prix() == null) throw invalide("Le prix est obligatoire.");
        if (req.prix().signum() <= 0) throw invalide("Le prix doit être supérieur à 0.");
        if (req.prix().compareTo(MAX_PRIX) > 0) throw invalide("Le prix est trop élevé.");

        if (req.stock() == null) throw invalide("La quantité en stock est obligatoire.");
        if (req.stock() < 0) throw invalide("La quantité en stock ne peut pas être négative.");
        if (req.stock() > MAX_STOCK) throw invalide("La quantité en stock est trop élevée.");

        String description = vide(req.description());
        if (description != null && description.length() > MAX_DESCRIPTION) {
            throw invalide("La description ne doit pas dépasser " + MAX_DESCRIPTION + " caractères.");
        }
        String categorie = vide(req.categorie());
        if (categorie != null && categorie.length() > MAX_CATEGORIE) {
            throw invalide("La catégorie ne doit pas dépasser " + MAX_CATEGORIE + " caractères.");
        }
        String image = vide(req.imageUrl());
        if (image != null) {
            String low = image.toLowerCase();
            if (!(low.startsWith("http://") || low.startsWith("https://"))) {
                throw invalide("L'adresse de l'image doit commencer par http:// ou https://");
            }
            if (image.length() > MAX_IMAGE_URL) {
                throw invalide("L'adresse de l'image ne doit pas dépasser " + MAX_IMAGE_URL + " caractères.");
            }
        }

        p.setNom(nom);
        p.setDescription(description);
        p.setPrix(req.prix().setScale(3, RoundingMode.HALF_UP));
        p.setStock(req.stock());
        p.setCategorie(categorie);
        p.setImageUrl(image);
    }

    private static String vide(String s) {
        if (s == null) return null;
        String t = s.trim();
        return t.isEmpty() ? null : t;
    }

    private static ResponseStatusException invalide(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }
}
