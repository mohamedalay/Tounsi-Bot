package com.projet.tounsibot.dto;

/** modeReponse : AUTOMATIQUE (le chatbot répond seul) ou AGENT_HUMAIN (chaque nouvelle conversation est confiée à un agent). */
public record ParametresDto(String modeReponse, boolean notifications) {}
