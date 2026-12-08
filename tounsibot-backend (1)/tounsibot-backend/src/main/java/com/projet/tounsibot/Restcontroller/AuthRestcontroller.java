package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.AuthService;
import com.projet.tounsibot.dto.AuthResponse;
import com.projet.tounsibot.dto.LoginRequest;
import com.projet.tounsibot.dto.RegisterRequest;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/auth")
public class AuthRestcontroller {
    private final AuthService auth;

    public AuthRestcontroller(AuthService auth) {
        this.auth = auth;
    }

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse register(@Valid @RequestBody RegisterRequest req) {
        return auth.register(req);
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest req) {
        return auth.login(req);
    }
}
