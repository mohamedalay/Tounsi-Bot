package com.projet.tounsibot.dto;

import com.projet.tounsibot.Entity.Intention;
import java.util.Set;

public record IntentionDto(Long id, String code, String nom, String description, boolean active,
                           Set<String> motsCles, Set<String> reponses) {
    public static IntentionDto of(Intention i) {
        return new IntentionDto(i.getId(), i.getCode(), i.getNom(), i.getDescription(), i.isActive(),
                i.getMotsCles(), i.getReponses());
    }
}
