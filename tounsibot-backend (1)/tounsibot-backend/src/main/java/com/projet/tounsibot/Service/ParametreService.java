package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.ParametresDto;
import com.projet.tounsibot.dto.ParametresRequest;

public interface ParametreService {
    ParametresDto get();
    ParametresDto update(ParametresRequest req);
    /** Vrai si toute nouvelle conversation doit être confiée à un agent humain. */
    boolean modeAgentHumain();
}
