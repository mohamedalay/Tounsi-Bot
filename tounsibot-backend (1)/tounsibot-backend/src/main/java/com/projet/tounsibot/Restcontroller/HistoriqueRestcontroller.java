package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.HistoriqueService;
import com.projet.tounsibot.dto.ConversationDetailDto;
import com.projet.tounsibot.dto.ConversationResumeDto;
import java.time.LocalDate;
import java.util.List;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Historique des conversations : /api/admin/conversations (couvert par la règle /admin/** = ADMIN). */
@RestController
@RequestMapping("/admin/conversations")
public class HistoriqueRestcontroller {
    private final HistoriqueService historique;

    public HistoriqueRestcontroller(HistoriqueService historique) {
        this.historique = historique;
    }

    @GetMapping
    public List<ConversationResumeDto> liste(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) String statut,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate du,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate au,
            @RequestParam(defaultValue = "false") boolean nonCompris) {
        return historique.conversations(q, statut, du, au, nonCompris);
    }

    @GetMapping("/{id}")
    public ConversationDetailDto detail(@PathVariable Long id) {
        return historique.detail(id);
    }
}
