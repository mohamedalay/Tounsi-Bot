# TounsiBot - Backend (Spring Boot 3 / Java 21 / MySQL)

Structure identique au projet "stage" : Entity, Repository, Service (+Impl), Restcontroller.

## Lancer dans IntelliJ IDEA
1. **File > Open** puis choisir `pom.xml` > "Open as Project".
2. **File > Project Structure > Project** : SDK = JDK 21.
3. Si IntelliJ propose **Enable annotation processing** (Lombok), cliquer sur Enable.
4. Dans **XAMPP**, démarrer **MySQL** (inutile d'importer un SQL).
5. Ouvrir `TounsibotApplication` et cliquer sur **Run**.

Au démarrage, Spring Boot :
- crée la base `tounsibot` et toutes les tables (ddl-auto=update) ;
- crée le compte admin (admin@tounsibot.tn / Admin123!) ;
- crée les 15 intentions du chatbot (mots-clés + réponses).
Ces données ne sont créées qu'une seule fois.

API : http://localhost:8081/api   (Android émulateur : http://10.0.2.2:8081/api)

## Endpoints
| Méthode | URL | Accès |
|---|---|---|
| POST | /api/auth/register | public |
| POST | /api/auth/login | public |
| GET / PUT | /api/profil | connecté |
| PUT | /api/profil/mot-de-passe | connecté (`{ancien, nouveau}`, 204) |
| GET | /api/parametres | connecté |
| PUT | /api/admin/parametres | ADMIN (`{modeReponse: AUTOMATIQUE \| AGENT_HUMAIN, notifications}`) |
| POST | /api/chat/message | connecté |
| GET | /api/chat/conversations | connecté |
| GET | /api/chat/conversations/{id}/messages | connecté |
| GET | /api/admin/users, /intentions, /stats | ADMIN |
| POST | /api/admin/intentions | ADMIN (créer) |
| PUT / DELETE | /api/admin/intentions/{id} | ADMIN (modifier / supprimer) |
| GET / POST | /api/admin/produits | ADMIN (liste / créer un produit) |
| PUT / DELETE | /api/admin/produits/{id} | ADMIN (modifier / supprimer) |

Les requêtes protégées envoient l'en-tête `Authorization: Bearer <token>`.

## Test rapide
```
curl -X POST http://localhost:8081/api/auth/register -H "Content-Type: application/json" \
  -d '{"nom":"Test","email":"test@test.com","motDePasse":"123456"}'

curl -X POST http://localhost:8081/api/chat/message -H "Content-Type: application/json" \
  -H "Authorization: Bearer COLLER_LE_TOKEN" -d '{"texte":"9adech soum hadha produit ?"}'
```

## Remarque sur l'arabe
Si les mots arabes apparaissent en "???" dans phpMyAdmin, la base a été créée en latin1.
Dans phpMyAdmin : supprimer la base `tounsibot`, puis exécuter
`CREATE DATABASE tounsibot CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
avant de relancer l'application.
