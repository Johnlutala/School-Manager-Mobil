# Flutter AuthX API Authentication

Application Flutter de connexion à une API Symfony. L’utilisateur peut se connecter avec son `username` ou son email; les comptes sont créés et gérés côté serveur.

## Features
- API Authentication: Envoie `username` et `password` à `POST /api/login`.
- JWT Session: Conserve le token retourné par l’API dans Shared Preferences.
- Login only: Aucun écran d’inscription ni fournisseur social n’est utilisé.

## Screenshot 

<img src="demo.png">

## Getting Started

## Configuration de l’API

L’URL par défaut est `https://ecoles.cloud-cd.com/api`. Pour utiliser un autre serveur Symfony, passez une URL qui se termine par `/api`:

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=https://mon-serveur.example/api
```

Le client appelle `https://ecoles.cloud-cd.com/api/login` avec:

```json
{"username":"mon-identifiant","password":"mon-mot-de-passe"}
```

La réponse doit contenir `token` et `user`, directement ou dans une propriété `data`. Une réponse `401` affiche un message d’identifiants invalides.

Après connexion, le JWT est envoyé aux routes mobiles avec `Authorization: Bearer <token>`. Les tableaux de bord utilisent les routes `/api/rest/v1/mobile` du contrôleur Symfony `MobileWorkflowApiController` et les routes de tableau de bord déjà disponibles.

### Espaces mobiles connectés

- **Parent** : profil, liste des enfants et dossier de chacun (emploi du temps, présences et notes validées). Le bulletin reste indisponible en attendant sa publication par le backend. La messagerie permet d'échanger avec la direction de chaque école liée aux enfants ; l'actualisation est manuelle.
- **Élève** : dossier scolaire, emploi du temps, notes validées et présences.
- **Professeur** : consultation/saisie des cotations et création, modification et soumission des préparations.
- **Direction / administrateur** : validation des cotations et préparations, consultation des utilisateurs, calcul et consultation des bulletins annuels.

Les écrans de saisie de cotations et de bulletins demandent les identifiants utilisés par l’API (cours, évaluation, élève, école et année scolaire). L’API actuelle expose la liste des utilisateurs en lecture seule.

La messagerie parent nécessite le déploiement des routes Symfony correspondantes et l'exécution de la migration `Version20261123010000` sur le serveur. Dans l'interface web, la direction accède aux conversations depuis « Messages des parents ». Les comptes `ROLE_ADMIN` y ont accès, conformément au périmètre administratif existant ; les parents n'accèdent qu'aux écoles de leurs enfants. En production, déployer les deux projets et sauvegarder la base avant toute migration.

Après vérification des migrations en attente et sauvegarde de la base, lancer depuis le projet Symfony :

```powershell
php bin\console doctrine:migrations:status
php bin\console doctrine:migrations:migrate
```

Cette commande applique **toutes** les migrations en attente. Elle n'a pas été exécutée automatiquement.

## Organisation du code

```text
lib/
├── main.dart
├── api/authentification.dart
├── config/api_config.dart
├── models/user.dart
├── pages/home_page.dart
├── security/login.dart
├── service/session_service.dart
├── providers/auth_provider.dart
├── routes/app_routes.dart
└── utils/
```

`security/login.dart` affiche le formulaire, `providers/auth_provider.dart` gère l’état de connexion, `api/authentification.dart` communique avec Symfony et `service/session_service.dart` conserve le JWT localement.

## Dependencies

This app utilizes the following dependencies:

- **google_fonts: ^5.1.0**: Provides easy access to a wide range of Google Fonts for consistent and appealing typography in the app.

- **get: ^4.6.5**: Offers a clean and reactive state management solution for your Flutter app, simplifying UI updates and interactions.

- **email_validator: ^2.1.17**: Allows you to validate email addresses, ensuring accurate input during user registration and login.

- **font_awesome_flutter: ^10.5.0**: Grants access to a comprehensive library of FontAwesome icons to enhance the visual elements of your app.

- **http: ^1.6.0**: Envoie les requêtes JSON à l’API Symfony.

- **shared_preferences: ^2.2.0**: Allows you to store simple key-value pairs on the device, facilitating data persistence.

Run the app: `flutter run -d RZ8T9142ZXK`



For more detailed information, check the API Symfony documentation and [Flutter documentation](https://docs.flutter.dev/).

### Designed and developed with ❤️ by [Hamad Anwar](https://www.linkedin.com/in/hamad-anwar/).
