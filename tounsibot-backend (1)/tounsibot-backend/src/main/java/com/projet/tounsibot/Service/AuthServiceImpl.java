package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Role;
import com.projet.tounsibot.Entity.User;
import com.projet.tounsibot.Repository.UserRepository;
import com.projet.tounsibot.config.JwtService;
import com.projet.tounsibot.dto.AuthResponse;
import com.projet.tounsibot.dto.LoginRequest;
import com.projet.tounsibot.dto.RegisterRequest;
import com.projet.tounsibot.dto.UserDto;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AuthServiceImpl implements AuthService {
    private final UserRepository users;
    private final PasswordEncoder encoder;
    private final JwtService jwt;

    public AuthServiceImpl(UserRepository users, PasswordEncoder encoder, JwtService jwt) {
        this.users = users;
        this.encoder = encoder;
        this.jwt = jwt;
    }

    @Override
    public AuthResponse register(RegisterRequest req) {
        String email = req.email().trim().toLowerCase();
        if (users.existsByEmailIgnoreCase(email)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Cet email est déjà utilisé.");
        }
        User u = new User();
        u.setNom(req.nom().trim());
        u.setEmail(email);
        u.setMotDePasse(encoder.encode(req.motDePasse()));
        u.setRole(Role.USER);
        return toResponse(users.save(u));
    }

    @Override
    public AuthResponse login(LoginRequest req) {
        User u = users.findByEmailIgnoreCase(req.email().trim())
                .filter(User::isActif)
                .orElseThrow(() -> new BadCredentialsException("Identifiants invalides"));
        if (!encoder.matches(req.motDePasse(), u.getMotDePasse())) {
            throw new BadCredentialsException("Identifiants invalides");
        }
        return toResponse(u);
    }

    private AuthResponse toResponse(User u) {
        return new AuthResponse(jwt.generate(u), UserDto.of(u));
    }
}
