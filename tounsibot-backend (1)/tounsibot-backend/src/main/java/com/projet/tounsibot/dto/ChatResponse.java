package com.projet.tounsibot.dto;

/**
 * reponse = null quand la conversation est gérée par un humain (le chatbot reste silencieux).
 * statut : statut de la conversation après ce message (voir StatutConversation).
 */
public record ChatResponse(Long conversationId, MessageDto reponse, String intention, boolean reconnu, String statut) {}
