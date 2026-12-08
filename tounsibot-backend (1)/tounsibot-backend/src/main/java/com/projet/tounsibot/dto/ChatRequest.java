package com.projet.tounsibot.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** conversationId = null : une nouvelle conversation est créée. */
public record ChatRequest(Long conversationId, @NotBlank @Size(max = 1000) String texte) {}
