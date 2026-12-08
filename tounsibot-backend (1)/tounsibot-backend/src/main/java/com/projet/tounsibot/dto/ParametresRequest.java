package com.projet.tounsibot.dto;

import jakarta.validation.constraints.NotBlank;

public record ParametresRequest(@NotBlank String modeReponse, Boolean notifications) {}
