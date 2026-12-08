package com.projet.tounsibot.Service;

import com.projet.tounsibot.dto.ChangePasswordRequest;
import com.projet.tounsibot.dto.UpdateProfilRequest;
import com.projet.tounsibot.dto.UserDto;

public interface ProfilService {
    UserDto getProfil(String email);
    UserDto updateProfil(String email, UpdateProfilRequest req);
    void changerMotDePasse(String email, ChangePasswordRequest req);
}
