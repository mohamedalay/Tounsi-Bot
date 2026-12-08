package com.projet.tounsibot.dto;

import jakarta.validation.constraints.NotBlank;

public record UpdateProfilRequest(@NotBlank String nom) {}
