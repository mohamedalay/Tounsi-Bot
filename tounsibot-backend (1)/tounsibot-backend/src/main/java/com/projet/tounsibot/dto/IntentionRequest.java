package com.projet.tounsibot.dto;

import java.util.List;

/**
 * Corps des requêtes POST / PUT /admin/intentions.
 * motsCles = les phrases exemples en derja (le bot reconnaît l'intention quand le message en contient une).
 * La validation (messages en français) est faite dans AdminServiceImpl.
 * Le code technique de l'intention est généré par le serveur et ne change jamais.
 */
public record IntentionRequest(
        String nom,
        String description,
        Boolean active,          // null : true à la création, inchangé à la modification
        List<String> motsCles,
        List<String> reponses) {}
