package com.projet.tounsibot.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ChangePasswordRequest(
        @NotBlank(message = "Mot de passe actuel obligatoire") String ancien,
        @NotBlank @Size(min = 6, message = "6 caractères minimum") String nouveau) {}
