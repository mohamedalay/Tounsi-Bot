package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.IntentionDto;
import com.projet.tounsibot.dto.IntentionRequest;
import com.projet.tounsibot.dto.StatsDto;
import com.projet.tounsibot.dto.UserDto;
import java.util.List;

public interface AdminService {
    List<UserDto> utilisateurs();
    List<IntentionDto> intentions();
    IntentionDto creerIntention(IntentionRequest req);
    IntentionDto modifierIntention(Long id, IntentionRequest req);
    void supprimerIntention(Long id);
    StatsDto stats();
}
