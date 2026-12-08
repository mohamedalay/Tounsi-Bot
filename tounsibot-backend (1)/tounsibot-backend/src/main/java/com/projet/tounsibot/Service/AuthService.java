package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.AuthResponse;
import com.projet.tounsibot.dto.LoginRequest;
import com.projet.tounsibot.dto.RegisterRequest;

public interface AuthService {
    AuthResponse register(RegisterRequest req);
    AuthResponse login(LoginRequest req);
}
