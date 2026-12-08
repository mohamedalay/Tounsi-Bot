package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.ChatService;
import com.projet.tounsibot.dto.ChatRequest;
import com.projet.tounsibot.dto.ChatResponse;
import com.projet.tounsibot.dto.ConversationDto;
import com.projet.tounsibot.dto.MessageDto;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/chat")
public class ChatRestcontroller {
    private final ChatService chat;

    public ChatRestcontroller(ChatService chat) {
        this.chat = chat;
    }

    @PostMapping("/message")
    public ChatResponse message(Authentication auth, @Valid @RequestBody ChatRequest req) {
        return chat.envoyerMessage(auth.getName(), req);
    }

    @GetMapping("/conversations")
    public List<ConversationDto> conversations(Authentication auth) {
        return chat.mesConversations(auth.getName());
    }

    /** Statut (et agent éventuel) d'une de MES conversations : sert au client à savoir qu'un agent est arrivé. */
    @GetMapping("/conversations/{id}")
    public ConversationDto conversation(Authentication auth, @PathVariable Long id) {
        return chat.maConversation(auth.getName(), id);
    }

    @GetMapping("/conversations/{id}/messages")
    public List<MessageDto> messages(Authentication auth, @PathVariable Long id) {
        return chat.messagesDeConversation(auth.getName(), id);
    }
}
