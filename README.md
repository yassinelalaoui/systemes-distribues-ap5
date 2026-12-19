# AP5 — Microservices Spring/Angular sécurisés par Keycloak 19

Auteur du compte rendu : Mohammed Yassine Lamhamdi El Alaoui.

Ce dépôt local de travail suit les trois étapes de l’AP5 : serveur Keycloak et essais de jetons, `inventory-service` et application Angular (partie 1), puis `order-service` et propagation du JWT entre les services (partie 2). Les scripts et collections sont des outils de laboratoire; les comptes et secrets ne doivent jamais être réutilisés en production.

## Prérequis et versions

- Java 21 et Maven 3.9+
- Node.js/npm compatibles avec Angular 20
- Distribution Keycloak 19.0.3 extraite dans `../keycloak-distribution/keycloak-19.0.3/`
- Pas de Docker requis

L’application Spring reste en Spring Boot **3.2.2** et Spring Cloud **2023.0.0**, valeurs du tutoriel. Keycloak est en 19.0.3 comme demandé par le sujet. Angular 20 est compilé avec le gestionnaire de modules Angular; l’adaptateur JavaScript Keycloak 19.0.3 est utilisé.

## Lancer dans l’ordre

1. Télécharger et extraire Keycloak 19.0.3 (archive et distribution sous `../keycloak-distribution/`). Depuis la racine du projet, lancer `./keycloak-distribution/run-keycloak.ps1`. Le script ouvre un serveur de développement sur le port `8080` et écrit ses journaux sous `../keycloak-distribution/logs/`. Pour le compte d’administration local, les variables `KEYCLOAK_ADMIN` et `KEYCLOAK_ADMIN_PASSWORD` peuvent remplacer les valeurs de démonstration `admin` / `admin`.
2. Attendre la disponibilité de `http://localhost:8080` et exécuter `./keycloak-distribution/configure-keycloak.ps1`. Le script crée le realm `glsid` (filière GLSID), les clients `ecom-angular-client` (public, flux navigateur + password pour les essais Postman) et `ecom-service-client` (confidentiel, client credentials), les rôles `USER` et `ADMIN`, les utilisateurs `user1` et `user2`, les affectations et l’identité de service. Il ajuste la durée de vie des jetons et archive l’avant/après sans stocker le secret dans le rapport. Le secret de service est écrit dans le fichier local ignoré `postman/postman-environment.local.json`.
3. Installer le frontend : `cd frontend; npm install`; puis `npm run build` et `npm start` (port `4200`).
4. Depuis la racine de ce projet, compiler les microservices : `mvn -B package`. Démarrer `inventory-service` sur `8087`, puis `order-service` sur `8088`. Les deux résolvent la clé publique depuis le realm Keycloak et exigent un access token avec rôles.
5. Dans Postman, importer `postman/AP5-Keycloak-Microservices.postman_collection.json` et l’environnement local `postman/postman-environment.local.json`. Lancer les requêtes **dans l’ordre** : mot de passe USER, refresh token, client credentials, GET catalogue, refus d’écriture USER, mot de passe ADMIN, création ADMIN, création de commande (ordre → inventory) et détail de commande.
6. Ouvrir `http://localhost:4200`. Un clic sur Produits/Commandes sans session redirige vers Keycloak. Après connexion, Angular envoie le bearer token; l’écran Commandes crée une commande et montre ses détails/total.
7. Arrêter Keycloak avec `./keycloak-distribution/stop-keycloak.ps1`; terminer les processus Spring/Angular après les scénarios.

## API de démonstration

| Service | Port | Endpoints |
| --- | ---: | --- |
| Keycloak | 8080 | `/realms/glsid`, `/realms/glsid/protocol/openid-connect/token` |
| Inventory | 8087 | `GET /api/products`, `GET /api/products/{id}`, `POST /api/products` (ADMIN) |
| Orders | 8088 | `GET /api/orders`, `GET /api/orders/{id}`, `POST /api/orders` |
| Angular | 4200 | Routes `/products`, `/orders` protégées par Keycloak |

Un compte de démonstration a le rôle `USER`; un autre a le rôle `ADMIN`. Les mots de passe de laboratoire sont réinitialisés par `configure-keycloak.ps1`; ils ne doivent pas être utilisés en dehors de ce test local.

## Architecture de sécurité

`security-common` configure le resource server JWT, vérifie la signature via le JWKS du realm, contrôle la durée de validité et convertit `realm_access.roles` en autorités Spring `ROLE_USER`/`ROLE_ADMIN`. Tous les appels `/api/**` requièrent une authentification. Le contrôleur Inventory autorise la lecture aux deux rôles, mais réserve l’écriture à ADMIN. `order-service` propage le même access token avec un Feign `RequestInterceptor` quand il interroge Inventory. L’intercepteur Angular demande un renouvellement à Keycloak avant expiration puis ajoute `Authorization: Bearer …` aux appels des deux API.
