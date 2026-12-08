package com.projet.tounsibot.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record AgentMessageRequest(@NotBlank @Size(max = 1000) String texte) {}
