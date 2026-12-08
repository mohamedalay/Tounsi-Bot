package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.ParametreService;
import com.projet.tounsibot.dto.ParametresDto;
import com.projet.tounsibot.dto.ParametresRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** Lecture : tout utilisateur connecté. Modification : ADMIN uniquement (/admin/** déjà protégé dans SecurityConfig). */
@RestController
public class ParametresRestcontroller {
    private final ParametreService parametres;

    public ParametresRestcontroller(ParametreService parametres) {
        this.parametres = parametres;
    }

    @GetMapping("/parametres")
    public ParametresDto get() {
        return parametres.get();
    }

    @PutMapping("/admin/parametres")
    public ParametresDto update(@Valid @RequestBody ParametresRequest req) {
        return parametres.update(req);
    }
}
