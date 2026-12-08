package com.projet.tounsibot.Service;

import com.projet.tounsibot.Entity.Parametre;
import com.projet.tounsibot.Repository.ParametreRepository;
import com.projet.tounsibot.dto.ParametresDto;
import com.projet.tounsibot.dto.ParametresRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ParametreServiceImpl implements ParametreService {
    static final String MODE = "MODE_REPONSE";
    static final String NOTIFS = "NOTIFICATIONS";
    static final String AUTOMATIQUE = "AUTOMATIQUE";
    static final String AGENT_HUMAIN = "AGENT_HUMAIN";

    private final ParametreRepository repo;

    public ParametreServiceImpl(ParametreRepository repo) {
        this.repo = repo;
    }

    @Override
    @Transactional(readOnly = true)
    public ParametresDto get() {
        return new ParametresDto(valeur(MODE, AUTOMATIQUE), Boolean.parseBoolean(valeur(NOTIFS, "true")));
    }

    @Override
    @Transactional
    public ParametresDto update(ParametresRequest req) {
        String mode = req.modeReponse().trim().toUpperCase();
        if (!AUTOMATIQUE.equals(mode) && !AGENT_HUMAIN.equals(mode)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Mode de réponse invalide.");
        }
        repo.save(new Parametre(MODE, mode));
        if (req.notifications() != null) {
            repo.save(new Parametre(NOTIFS, String.valueOf(req.notifications())));
        }
        return get();
    }

    @Override
    @Transactional(readOnly = true)
    public boolean modeAgentHumain() {
        return AGENT_HUMAIN.equals(valeur(MODE, AUTOMATIQUE));
    }

    private String valeur(String cle, String defaut) {
        return repo.findById(cle).map(Parametre::getValeur).orElse(defaut);
    }
}
