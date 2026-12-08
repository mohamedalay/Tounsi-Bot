package com.projet.tounsibot.Restcontroller;

import com.projet.tounsibot.Service.AdminService;
import com.projet.tounsibot.dto.IntentionDto;
import com.projet.tounsibot.dto.IntentionRequest;
import com.projet.tounsibot.dto.StatsDto;
import com.projet.tounsibot.dto.UserDto;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/admin")
public class AdminRestcontroller {
    private final AdminService admin;

    public AdminRestcontroller(AdminService admin) {
        this.admin = admin;
    }

    @GetMapping("/users")
    public List<UserDto> users() {
        return admin.utilisateurs();
    }

    @GetMapping("/intentions")
    public List<IntentionDto> intentions() {
        return admin.intentions();
    }

    @PostMapping("/intentions")
    @ResponseStatus(HttpStatus.CREATED)
    public IntentionDto creerIntention(@RequestBody IntentionRequest req) {
        return admin.creerIntention(req);
    }

    @PutMapping("/intentions/{id}")
    public IntentionDto modifierIntention(@PathVariable Long id, @RequestBody IntentionRequest req) {
        return admin.modifierIntention(id, req);
    }

    @DeleteMapping("/intentions/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void supprimerIntention(@PathVariable Long id) {
        admin.supprimerIntention(id);
    }

    @GetMapping("/stats")
    public StatsDto stats() {
        return admin.stats();
    }
}
