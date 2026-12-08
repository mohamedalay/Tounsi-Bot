package com.projet.tounsibot.Service;

import java.text.Normalizer;
import java.util.Locale;
import org.springframework.stereotype.Component;

/**
 * Normalisation du texte : minuscules, suppression des accents et des diacritiques arabes,
 * ponctuation remplacée par des espaces. Les chiffres sont conservés (arabizi : 9adech, n7eb...).
 */
@Component
public class TextNormalizer {

    public String normalize(String input) {
        if (input == null) return "";
        String s = Normalizer.normalize(input.toLowerCase(Locale.ROOT), Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "");
        s = s.replace('أ', 'ا').replace('إ', 'ا').replace('آ', 'ا')
             .replace('ى', 'ي').replace('ة', 'ه');
        s = s.replaceAll("[^\\p{L}\\p{N}]+", " ");
        return s.trim().replaceAll("\\s+", " ");
    }
}
