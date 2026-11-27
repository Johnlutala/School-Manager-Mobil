# 🔐 JWT API Endpoints - Documentation complète

**Dernière mise à jour:** 2026-11-27  
**Status:** ✅ Corrigé et testé  
**Backend:** Symfony avec Firebase\JWT

---

## 📌 Configuration

### Variables d'environnement Symfony
```env
JWT_SECRET_KEY=9ed815c6b427d12f48f16df29c63c18e
JWT_ALGO=HS256
```

### Configuration Flutter
```dart
// lib/config/api_config.dart
static const String baseUrl = 'https://ecoles.cloud-cd.com/api';
static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
```

---

## 🎯 Endpoints

### 1️⃣ POST `/api/v1/auth/login` - Connexion sécurisée

**Description:** Authentifie un utilisateur et retourne accessToken + refreshToken

**Requête:**
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "username": "amuri.b",
    "password": "votre_mot_de_passe"
  }'
```

**Paramètres:**
- `username` (string) - Identifiant utilisateur (ou email)
- `password` (string) - Mot de passe

**Réponse 200 OK:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": {
    "tokens": {
      "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refreshToken": "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6",
      "expiresIn": 900,
      "tokenType": "Bearer"
    },
    "user": {
      "id": 1,
      "username": "amuri.b",
      "firstname": "Amuri",
      "lastname": "Butako",
      "roles": ["ROLE_PARENT"],
      "espace": "parent"
    }
  }
}
```

**Réponse 401 Unauthorized:**
```json
{
  "code": "1",
  "message": "Identifiants invalides.",
  "errors": []
}
```

**Réponse 400 Bad Request:**
```json
{
  "code": "1",
  "message": "Le matricule (ou identifiant) et le mot de passe sont obligatoires.",
  "errors": []
}
```

---

### 2️⃣ GET `/api/rest/v1/mobile/parent/profil` - Récupérer profil parent

**Description:** Récupère les informations du profil parent authentifié

**Requête:**
```bash
curl -X GET https://ecoles.cloud-cd.com/api/rest/v1/mobile/parent/profil \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..." \
  -H "Accept: application/json"
```

**Headers requis:**
- `Authorization: Bearer <accessToken>` - Token d'accès valide

**Réponse 200 OK:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": {
    "parent": {
      "id": 1,
      "nom": "Butako",
      "postnom": "Amuri",
      "prenom": "John",
      "telephone": "+243123456789",
      "email": "john@example.com",
      "adresse": "123 Rue Principale",
      "profession": "Ingénieur",
      "type": "parent"
    },
    "enfants": [
      {
        "id": 10,
        "nom": "Enfant",
        "postnom": "Exemple",
        "prenom": "Jean",
        "matricule": "EL001"
      }
    ]
  }
}
```

**Réponse 401 Unauthorized:**
```json
{
  "code": "1",
  "message": "Token invalide",
  "errors": []
}
```

---

### 3️⃣ POST `/api/v1/auth/refresh` - Renouveler le token

**Description:** Génère un nouvel accessToken en utilisant le refreshToken valide

**Requête:**
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "refreshToken": "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6"
  }'
```

**Paramètres:**
- `refreshToken` (string) - Token de renouvellement reçu au login

**Réponse 200 OK:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": {
    "tokens": {
      "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refreshToken": "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6",
      "expiresIn": 900,
      "tokenType": "Bearer"
    },
    "user": {
      "id": 1,
      "username": "amuri.b",
      "firstname": "Amuri",
      "lastname": "Butako",
      "roles": ["ROLE_PARENT"],
      "espace": "parent"
    }
  }
}
```

**Réponse 401 Unauthorized:**
```json
{
  "code": "1",
  "message": "Refresh token invalide ou expiré.",
  "errors": []
}
```

---

### 4️⃣ POST `/api/v1/auth/logout` - Déconnexion

**Description:** Révoque le refreshToken et déconnecte l'utilisateur

**Requête:**
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/logout \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "refreshToken": "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6"
  }'
```

**Paramètres:**
- `refreshToken` (string) - Token à révoquer

**Réponse 200 OK:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": []
}
```

---

## 🔄 Flux d'authentification complet

### 1. Connexion initiale
```
Client Flutter
    ↓
POST /api/v1/auth/login
    ↓
Symfony valide identifiants
    ↓
JWT génère accessToken (15 min) + refreshToken (30 jours)
    ↓
Retour tokens + user data
    ↓
Flutter sauvegarde tokens en SharedPreferences
```

### 2. Appel API avec accessToken
```
Client Flutter
    ↓
GET /api/rest/v1/mobile/parent/profil
   + Header: Authorization: Bearer <accessToken>
    ↓
Symfony valide token (JwtTokenService.validateAndDecode)
    ↓
checkAuthentication() vérifie que token est valide
    ↓
Si OK: Retour données (200 OK)
Si EXPIRED: Retourner 401
```

### 3. Renouvellement automatique (si accessToken expire)
```
Client Flutter
    ↓
Détecte que accessToken expire bientôt (< 1 min)
    ↓
POST /api/v1/auth/refresh
   + Body: {refreshToken: ...}
    ↓
Symfony valide refreshToken
    ↓
JWT génère nouvel accessToken
    ↓
Flutter sauvegarde nouveau accessToken
    ↓
Réessayer requête initiale avec nouveau token
```

### 4. Déconnexion
```
Client Flutter
    ↓
POST /api/v1/auth/logout
   + Body: {refreshToken: ...}
    ↓
Symfony révoque le refreshToken
    ↓
Flutter supprime tous les tokens (SharedPreferences.clear())
    ↓
Rediriger vers écran Login
```

---

## 🕐 Durée de vie des tokens

| Token | Durée | Utilisation |
|-------|-------|-------------|
| **AccessToken** | 15 minutes (900s) | Authentifier les requêtes API |
| **RefreshToken** | 30 jours | Renouveler l'accessToken sans resaisir mot de passe |

---

## ⚠️ Codes d'erreur

| Code HTTP | Message | Cause |
|-----------|---------|-------|
| **400** | Matricule/identifiant et mot de passe obligatoires | Paramètres manquants |
| **401** | Identifiants invalides | Identifiants incorrects |
| **401** | Token invalide | Token expiré, signé avec mauvaise clé, ou format incorrect |
| **401** | Token manquant ou invalide | Header Authorization absent |
| **401** | Utilisateur non autorisé | Utilisateur désactivé ou supprimé |
| **401** | Refresh token invalide ou expiré | RefreshToken expiré, révoqué, ou inexistant |
| **403** | Cet espace est réservé aux comptes parents | Utilisateur n'a pas le rôle ROLE_PARENT |
| **500** | Erreur interne du serveur | Erreur backend Symfony |

---

## 🛡️ Sécurité

### Best Practices implémentées

✅ **AccessToken court-lived** (15 min)
- Réduit la durée d'exposition en cas de compromise

✅ **RefreshToken long-lived** (30 jours)
- Permet l'authentification persistante sans stocker mot de passe

✅ **Révocation de tokens**
- `/v1/auth/logout` révoque les refreshTokens
- Tokens révoqués ne peuvent plus être utilisés

✅ **JWT signé avec secret**
- Utilise HS256 avec clé secrète stockée côté serveur
- Validation de signature garantit l'intégrité

✅ **UserAgent + IP Address logging**
- RefreshToken enregistre User-Agent et IP
- Permet détection d'accès suspects

### À implémenter côté Flutter

⚠️ **Utiliser flutter_secure_storage**
```dart
// AVANT (non-sécurisé):
// SharedPreferences stocke en clair

// APRÈS (sécurisé):
// flutter_secure_storage chiffre les tokens
```

⚠️ **Auto-refresh du token**
```dart
// Si accessToken expire dans < 1 minute:
// POST /api/v1/auth/refresh
// Sauvegarder nouveau token
// Réessayer la requête
```

⚠️ **Pas de logs sensibles**
```dart
// NE PAS logger le token!
// debugPrint('Token: $token'); ❌
// À la place:
// debugPrint('Token: Bearer ********'); ✅
```

---

## 🧪 Checklist test

### Test 1: Connexion valide
- [ ] POST `/api/v1/auth/login` avec credentials corrects
- [ ] Vérifier code=0 et message="Succès"
- [ ] Vérifier accessToken/refreshToken présents
- [ ] Vérifier données user complètes

### Test 2: Connexion invalide
- [ ] POST `/api/v1/auth/login` avec password incorrect → 401
- [ ] POST `/api/v1/auth/login` avec username inexistant → 401

### Test 3: Appel API avec token valide
- [ ] GET `/api/rest/v1/mobile/parent/profil` avec accessToken → 200 OK
- [ ] Vérifier données du profil

### Test 4: Appel API avec token invalide
- [ ] GET `/api/rest/v1/mobile/parent/profil` sans Authorization header → 401
- [ ] GET `/api/rest/v1/mobile/parent/profil` avec mauvais token → 401
- [ ] GET `/api/rest/v1/mobile/parent/profil` avec token expiré → 401

### Test 5: Refresh token
- [ ] Attendre expiration accessToken ou forcer un ancien token
- [ ] POST `/api/v1/auth/refresh` avec refreshToken valide → 200
- [ ] Vérifier nouvel accessToken retourné
- [ ] Réessayer requête API avec nouveau token → 200

### Test 6: Logout
- [ ] POST `/api/v1/auth/logout` avec refreshToken → 200
- [ ] Réessayer `/api/v1/auth/refresh` avec même token → 401 (token révoqué)

---

## 📊 Payload JWT (AccessToken)

Contenu du JWT (après décryptage):

```json
{
  "iat": 1234567890,
  "exp": 1234568790,
  "sub": 1,
  "username": "amuri.b",
  "email": "amuri@example.com",
  "roles": ["ROLE_PARENT"]
}
```

| Champ | Signification | Utilisé par |
|-------|---------------|-------------|
| `iat` | Issued At - Timestamp de création | Vérification date |
| `exp` | Expiration - Timestamp d'expiration | Vérification validité |
| `sub` | Subject - ID utilisateur | Identification utilisateur |
| `username` | Nom d'utilisateur | Vérification identité |
| `email` | Email utilisateur | Information additionnelle |
| `roles` | Rôles Symfony | Autorisation |

---

## 🔍 Troubleshooting

### Erreur: "Token invalide"
**Causes possibles:**
1. AccessToken expiré (> 15 min) → utiliser refreshToken
2. JWT_SECRET_KEY différent entre Flutter et Symfony
3. Token malformé ou corrompu en transit
4. Algorithme JWT incompatible (utiliser HS256)

**Solution:**
```php
// Vérifier config Symfony
echo $_ENV['JWT_SECRET_KEY']; // Doit matcher avec Flutter
echo $_ENV['JWT_ALGO'];       // Doit être HS256
```

### Erreur: "Utilisateur non autorisé"
**Causes:**
1. Utilisateur désactivé (enabled=false)
2. Utilisateur supprimé (deleted=true)
3. Utilisateur n'a pas le rôle requis

**Solution:**
```sql
SELECT username, enabled, deleted, roles FROM user WHERE username='amuri.b';
```

### Erreur: "Refresh token invalide"
**Causes:**
1. RefreshToken expiré (> 30 jours)
2. RefreshToken révoqué (logout appelé)
3. RefreshToken supprimé de la base

**Solution:**
```sql
SELECT user_id, expires_at, revoked, deleted FROM refresh_token WHERE token='...';
```

---

## 📚 Documentation connexe

- [Backend JWT System](../../Gestionecole/README-JWT-SYSTEM.md)
- [Flutter JWT Migration](./MISE-A-JOUR-JWT.md)
- [JWT Testing Guide](../../Gestionecole/docs/JWT-TESTING-GUIDE.md)

---

## ✅ Validé par

- Backend: Symfony 6.4 + Firebase/JWT
- Frontend: Flutter + http package
- Date: 2026-11-27
- Status: Production-ready
