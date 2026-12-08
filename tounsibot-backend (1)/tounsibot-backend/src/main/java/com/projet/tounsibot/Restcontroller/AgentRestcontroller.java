package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.AgentService;
import com.projet.tounsibot.dto.AgentMessageRequest;
import com.projet.tounsibot.dto.AgentStatsDto;
import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import com.projet.tounsibot.dto.MessageDto;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** Espace agent : /api/agent/** (rôles AGENT et ADMIN, voir SecurityConfig). */
@RestController
@RequestMapping("/agent")
public class AgentRestcontroller {
    private final AgentService agent;

    public AgentRestcontroller(AgentService agent) {
        this.agent = agent;
    }

    @GetMapping("/conversations")
    public List<ConversationResumeDto> liste(Authentication auth,
                                             @RequestParam(required = false) String statut,
                                             @RequestParam(required = false) String q,
                                             @RequestParam(defaultValue = "false") boolean miennes) {
        return agent.conversations(auth.getName(), statut, q, miennes);
    }

    @GetMapping("/conversations/{id}")
    public ConversationDetailDto detail(Authentication auth, @PathVariable Long id) {
        return agent.detail(auth.getName(), id);
    }

    @PostMapping("/conversations/{id}/messages")
    @ResponseStatus(HttpStatus.CREATED)
    public MessageDto envoyer(Authentication auth, @PathVariable Long id, @Valid @RequestBody AgentMessageRequest req) {
        return agent.envoyer(auth.getName(), id, req.texte());
    }

    @PostMapping("/conversations/{id}/prendre")
    public ConversationResumeDto prendre(Authentication auth, @PathVariable Long id) {
        return agent.prendre(auth.getName(), id);
    }

    @PostMapping("/conversations/{id}/liberer")
    public ConversationResumeDto liberer(Authentication auth, @PathVariable Long id) {
        return agent.liberer(auth.getName(), id);
    }

    @PostMapping("/conversations/{id}/terminer")
    public ConversationResumeDto terminer(Authentication auth, @PathVariable Long id) {
        return agent.terminer(auth.getName(), id);
    }

    @PostMapping("/conversations/{id}/reprendre")
    public ConversationResumeDto reprendre(Authentication auth, @PathVariable Long id) {
        return agent.reprendre(auth.getName(), id);
    }

    @GetMapping("/stats")
    public AgentStatsDto stats(Authentication auth) {
        return agent.stats(auth.getName());
    }
}
