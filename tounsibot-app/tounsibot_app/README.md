# TounsiBot - Application Flutter

## Lancer (VS Code)
1. Le backend Spring Boot doit tourner (MySQL démarré dans XAMPP) : http://localhost:8081/api
2. Une seule fois, dans ce dossier :
   `flutter create . --project-name tounsibot --org com.projet`
   (garde lib/, pubspec.yaml et assets/)
3. `flutter pub get`
4. **Android - autoriser le HTTP (sans HTTPS)** : ouvrir `android/app/src/main/AndroidManifest.xml`
   - juste avant `<application`, ajouter : `<uses-permission android:name="android.permission.INTERNET"/>`
   - dans la balise `<application`, ajouter : `android:usesCleartextTraffic="true"`
5. Lancer un émulateur Android (ou Chrome), puis `flutter run`

## Adresse de l'API (lib/config/api_config.dart)
- Émulateur Android : http://10.0.2.2:8081/api (automatique)
- Chrome / Windows : http://localhost:8081/api (automatique)
- Vrai téléphone (même Wi-Fi que le PC) : mettre l'IP du PC dans `override`,
  ex. 'http://192.168.1.20:8081/api' (commande `ipconfig` > Adresse IPv4),
  et autoriser le port 8081 dans le pare-feu Windows.

## Écrans
Accueil > Connexion / Inscription > Chat (historique dans le tiroir) > Profil
