package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.UserRepository;
import com.projet.tounsibot.dto.ChangePasswordRequest;
import com.projet.tounsibot.dto.UpdateProfilRequest;
import com.projet.tounsibot.dto.UserDto;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ProfilServiceImpl implements ProfilService {
    private final UserRepository users;
    private final PasswordEncoder encoder;

    public ProfilServiceImpl(UserRepository users, PasswordEncoder encoder) {
        this.users = users;
        this.encoder = encoder;
    }

    @Override
    public UserDto getProfil(String email) {
        return UserDto.of(find(email));
    }

    @Override
    public UserDto updateProfil(String email, UpdateProfilRequest req) {
        User u = find(email);
        u.setNom(req.nom().trim());
        return UserDto.of(users.save(u));
    }

    @Override
    public void changerMotDePasse(String email, ChangePasswordRequest req) {
        User u = find(email);
        if (!encoder.matches(req.ancien(), u.getMotDePasse())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Mot de passe actuel incorrect.");
        }
        u.setMotDePasse(encoder.encode(req.nouveau()));
        users.save(u);
    }

    private User find(String email) {
        return users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Utilisateur introuvable."));
    }
}
