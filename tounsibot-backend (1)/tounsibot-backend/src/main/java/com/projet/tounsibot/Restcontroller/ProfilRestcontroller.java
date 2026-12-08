package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.ProfilService;
import com.projet.tounsibot.dto.ChangePasswordRequest;
import com.projet.tounsibot.dto.UpdateProfilRequest;
import com.projet.tounsibot.dto.UserDto;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/profil")
public class ProfilRestcontroller {
    private final ProfilService profil;

    public ProfilRestcontroller(ProfilService profil) {
        this.profil = profil;
    }

    @GetMapping
    public UserDto get(Authentication auth) {
        return profil.getProfil(auth.getName());
    }

    @PutMapping
    public UserDto update(Authentication auth, @Valid @RequestBody UpdateProfilRequest req) {
        return profil.updateProfil(auth.getName(), req);
    }

    @PutMapping("/mot-de-passe")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void changerMotDePasse(Authentication auth, @Valid @RequestBody ChangePasswordRequest req) {
        profil.changerMotDePasse(auth.getName(), req);
    }
}
