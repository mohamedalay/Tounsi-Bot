package com.projet.tounsibot.dto;

import java.util.List;

public record ConversationDetailDto(ConversationResumeDto conversation, List<MessageDto> messages) {}
