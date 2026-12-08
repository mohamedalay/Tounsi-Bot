package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.ProduitService;
import com.projet.tounsibot.dto.ProduitDto;
import com.projet.tounsibot.dto.ProduitRequest;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

/** Gestion du catalogue : /api/admin/produits (réservé au rôle ADMIN par SecurityConfig : /admin/**). */
@RestController
@RequestMapping("/admin/produits")
public class ProduitRestcontroller {

    private final ProduitService produits;

    public ProduitRestcontroller(ProduitService produits) {
        this.produits = produits;
    }

    @GetMapping
    public List<ProduitDto> lister() {
        return produits.lister();
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ProduitDto creer(@RequestBody ProduitRequest req) {
        return produits.creer(req);
    }

    @PutMapping("/{id}")
    public ProduitDto modifier(@PathVariable Long id, @RequestBody ProduitRequest req) {
        return produits.modifier(id, req);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void supprimer(@PathVariable Long id) {
        produits.supprimer(id);
    }
}
