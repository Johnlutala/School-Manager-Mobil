# 🔴 Diagnostic Erreur 401 "Token invalide"

**Date:** 2026-11-27  
**Statut:** 🔍 En analyse  
**Problème:** Flutter reçoit 401 lors des appels API après connexion

---

## 📋 Résumé du problème

```
I/flutter (12107): ║ STATUS CODE  : 401
I/flutter (12107): ║ BODY         : {"code":"1","message":"Token invalide","errors":[]}
```

---

## 🔎 Root Cause Analysis

Après avoir inspecté le code backend Symfony, j'ai identifié **3 incohérences majeures**:

### ❌ Problème 1: Méthode `generateToken()` inexistante

**Fichier:** `src/Controller/ApiResource/AuthApiController.php:48`

```php
return $this->success(['token' => $this->jwt->generateToken([
    'shortcode' => $user->getCode() ?? (string)$user->getId(),
    'username' => $user->getUserIdentifier()
]), ...
```

**Issue:** 
- `JwtTokenService` n'a PAS de méthode `generateToken()`
- La méthode correcte est: `generateTokenPair(User $user, Request $request): array`
- Route `/login` est l'ancienne route non sécurisée
- Document `MISE-A-JOUR-JWT.md` dit d'utiliser `/v1/auth/login` mais elle n'existe pas

### ❌ Problème 2: Structure JWT incohérente

**JWT généré par `generateAccessToken()`:**
```json
{
  "iat": 1234567890,
  "exp": 1234568790,
  "sub": 123,
  "username": "user@example.com",
  "email": "user@example.com",
  "roles": ["ROLE_PARENT"]
}
```

**Champs attendus par `checkAuthentication()`:**
```php
if (!isset($payload['username'], $payload['shortcode'])) {
    return error("Token invalide");
}
```

**Issue:** 
- `generateAccessToken()` génère `sub` (user ID)
- `checkAuthentication()` cherche `shortcode` (inexistant dans le JWT)
- Validation échoue → Token invalide

### ❌ Problème 3: Route `/v1/auth/login` inexistante

**Document:** `MISE-A-JOUR-JWT.md`
> "Vous avez remarqué l'erreur... Votre app Flutter appelait l'ancienne route `/api/login` au lieu de la nouvelle route sécurisée `/api/v1/auth/login`."

**Réalité:** 
- Seule route d'auth: `/api/login` (non sécurisée)
- Route `/api/v1/auth/login` n'existe pas
- Flutter tente de se connecter via `/v1/auth/login` (selon `api_config.dart`)
- Symfony retourne 404 ou 401

---

## 🔧 Architecture JWT actuellement en place

### JwtTokenService.php (NOUVEAU - Correct)
```
✅ Génère Access Token + Refresh Token
✅ Méthode generateTokenPair(User, Request)
✅ Stocke RefreshToken en DB
✅ Valide et décode JWT avec Firebase\JWT
✅ Charge d'expiration: 15 min (AccessToken) + 30 jours (RefreshToken)
```

### AuthApiController.php (ANCIEN - BROKEN)
```
❌ Appelle $this->jwt->generateToken() (inexistant)
❌ Utilise route `/api/login` non sécurisée
❌ Structure de réponse incompatible
❌ Ne retourne pas accessToken + refreshToken
```

### AbstractApiController::checkAuthentication() (INCOMPATIBLE)
```
❌ Cherche 'username' + 'shortcode' dans JWT
❌ Mais generateAccessToken() génère 'sub' + 'username'
❌ Validation échoue pour tous les tokens
```

---

## 🛠️ Solution nécessaire

### Étape 1: Créer route sécurisée `/v1/auth/login` ✅
- Doit utiliser `generateTokenPair()`
- Doit retourner format: `{success: true, data: {tokens: {...}, user: {...}}}`
- Doit retourner accessToken + refreshToken

### Étape 2: Corriger `checkAuthentication()` ✅
- Au lieu de chercher `shortcode`, chercher `sub` ou `username`
- Adapter la validation au nouveau format JWT

### Étape 3: Optionnel - Dépublier ancienne route ✅
- `/api/login` peut être supprimée ou marquée deprecated
- Ou basculer vers le nouveau système JWT

### Étape 4: Implémenter refresh endpoint `/v1/auth/refresh` ✅
- Accepter refreshToken
- Retourner nouveau accessToken
- Flutter appelera cet endpoint automatiquement

---

## 📊 Comparaison Format JWT

| Champ | generateAccessToken | Attendu par checkAuth | Correct? |
|-------|---------------------|----------------------|----------|
| `iat` | ✅ Oui | - | ✅ |
| `exp` | ✅ Oui | - | ✅ |
| `sub` | ✅ Oui (user ID) | ❌ Non | ❌ |
| `username` | ✅ Oui | ✅ Oui | ✅ |
| `email` | ✅ Oui | - | ✅ |
| `roles` | ✅ Oui | - | ✅ |
| `shortcode` | ❌ Non | ✅ Oui | ❌ |

---

## 🚀 Plan de fix

```
1. AuthApiController::login()
   - Remplacer generateToken() par generateTokenPair()
   - Adapter réponse au format Flutter attendu
   - Créer route `/v1/auth/login` ou migrer

2. AbstractApiController::checkAuthentication()
   - Accepter 'sub' au lieu de 'shortcode'
   - Ou chercher ID depuis 'sub' pour lookup utilisateur

3. Ajouter route refresh:
   - POST /api/v1/auth/refresh
   - Accepter refreshToken
   - Retourner nouvel accessToken

4. Vérifier config JWT_SECRET_KEY:
   - Flutter et Symfony doivent avoir même clé
```

---

## 🧪 Test recommandé

```bash
# 1. POST /api/v1/auth/login
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"amuri.b","password":"..."}'

# Réponse attendue:
{
  "code": "0",
  "message": "Succès",
  "data": {
    "tokens": {
      "accessToken": "eyJ...",
      "refreshToken": "a1b2c...",
      "expiresIn": 900,
      "tokenType": "Bearer"
    },
    "user": {
      "id": 123,
      "username": "amuri.b",
      ...
    }
  }
}

# 2. GET /api/rest/v1/mobile/parent/profil
curl -X GET https://ecoles.cloud-cd.com/api/rest/v1/mobile/parent/profil \
  -H "Authorization: Bearer eyJ..."

# Réponse: 200 OK
```

---

## 📝 Prochaines étapes

- [ ] Créer/corriger route `/v1/auth/login`
- [ ] Mettre à jour `AuthApiController`
- [ ] Corriger `checkAuthentication()`
- [ ] Tester avec Flutter
- [ ] Implémenter `/v1/auth/refresh`
- [ ] Implémenter `/v1/auth/logout`
