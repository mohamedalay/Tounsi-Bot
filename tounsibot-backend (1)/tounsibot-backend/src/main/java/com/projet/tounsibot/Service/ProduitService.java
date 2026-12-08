package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.ProduitDto;
import com.projet.tounsibot.dto.ProduitRequest;
import java.util.List;

public interface ProduitService {
    List<ProduitDto> lister();
    ProduitDto creer(ProduitRequest req);
    ProduitDto modifier(Long id, ProduitRequest req);
    void supprimer(Long id);
}
