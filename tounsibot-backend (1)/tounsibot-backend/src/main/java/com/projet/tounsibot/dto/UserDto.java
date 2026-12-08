package com.projet.tounsibot.dto;

import com.projet.tounsibot.Entity.User;
import java.time.LocalDateTime;

public record UserDto(Long id, String nom, String email, String role, LocalDateTime dateCreation) {
    public static UserDto of(User u) {
        return new UserDto(u.getId(), u.getNom(), u.getEmail(), u.getRole().name(), u.getDateCreation());
    }
}
