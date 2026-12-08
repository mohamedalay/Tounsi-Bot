package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.ChatRequest;
import com.projet.tounsibot.dto.ChatResponse;
import com.projet.tounsibot.dto.ConversationDto;
import com.projet.tounsibot.dto.MessageDto;
import java.util.List;

public interface ChatService {
    ChatResponse envoyerMessage(String email, ChatRequest req);
    List<ConversationDto> mesConversations(String email);
    ConversationDto maConversation(String email, Long conversationId);
    List<MessageDto> messagesDeConversation(String email, Long conversationId);
}
