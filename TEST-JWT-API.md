# 🧪 Script de test JWT API

## Configuration

```
Backend URL: https://ecoles.cloud-cd.com/api
Test User: amuri.b
```

---

## 🔍 Test 1: Connexion (GET accessToken + refreshToken)

```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "username": "amuri.b",
    "password": "PASSWORD_HERE"
  }' | jq .
```

**Résultat attendu:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": {
    "tokens": {
      "accessToken": "eyJhbGc...",
      "refreshToken": "a1b2c...",
      "expiresIn": 900,
      "tokenType": "Bearer"
    },
    "user": {...}
  }
}
```

---

## 🔐 Test 2: Accès ressource protégée

```bash
# Remplacer TOKEN_HERE par l'accessToken reçu en Test 1
curl -X GET https://ecoles.cloud-cd.com/api/rest/v1/mobile/parent/profil \
  -H "Authorization: Bearer TOKEN_HERE" \
  -H "Accept: application/json" | jq .
```

**Résultat attendu: 200 OK avec données du parent**

---

## 🔄 Test 3: Renouvellement du token (après expiration)

```bash
# Remplacer REFRESH_TOKEN_HERE par le refreshToken reçu en Test 1
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "refreshToken": "REFRESH_TOKEN_HERE"
  }' | jq .
```

**Résultat attendu:**
```json
{
  "code": "0",
  "message": "Succès",
  "data": {
    "tokens": {
      "accessToken": "NEW_TOKEN...",
      "refreshToken": "SAME_OR_NEW...",
      "expiresIn": 900,
      "tokenType": "Bearer"
    }
  }
}
```

---

## 🚪 Test 4: Logout

```bash
# Remplacer REFRESH_TOKEN_HERE par le refreshToken
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/logout \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "refreshToken": "REFRESH_TOKEN_HERE"
  }' | jq .
```

**Résultat attendu: 200 OK**

---

## ⚠️ Test 5: Erreurs

### 5a. Sans accessToken
```bash
curl -X GET https://ecoles.cloud-cd.com/api/rest/v1/mobile/parent/profil \
  -H "Accept: application/json"
```

**Résultat: 401 Unauthorized - "Token manquant ou invalide"**

### 5b. Avec mauvais identifiant
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "WRONG_USER",
    "password": "WRONG_PASSWORD"
  }'
```

**Résultat: 401 Unauthorized - "Identifiants invalides."**

### 5c. Avec refreshToken expiré
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{
    "refreshToken": "EXPIRED_TOKEN"
  }'
```

**Résultat: 401 Unauthorized - "Refresh token invalide ou expiré."**

---

## 📋 Checklist pour résoudre 401

Si vous recevez 401 "Token invalide":

✅ Vérifier que:
1. Token est inclus dans Authorization header: `Bearer <token>`
2. Token n'a pas expiré (< 15 minutes depuis login)
3. JWT_SECRET_KEY en backend = JWT_SECRET_KEY Flutter
4. JWT_ALGO = HS256
5. Token n'a pas été modifié en transit
6. Utilisateur est toujours enabled=true dans DB
7. Pas d'espace avant/après le token

---

## 🐛 Debugging

### Vérifier le contenu du JWT
```bash
# Utiliser https://jwt.io
# Coller le accessToken dans la boîte "Encoded"
# Vérifier:
# - Payload contient: sub, username, exp, iat, roles
# - Signature est valide (vérifier avec la clé secrète)
```

### Vérifier l'expiration du token
```bash
# Vérifier le timestamp "exp" dans le JWT
# Si exp < maintenant → token expiré
# Utiliser: date +%s pour obtenir timestamp actuel
```

### Logs Symfony
```bash
# Vérifier les logs pour erreurs JWT
tail -f /var/www/Gestionecole/var/log/prod.log | grep -i jwt
tail -f /var/www/Gestionecole/var/log/prod.log | grep -i token
```

---

## 🎯 Résumé des étapes pour Flutter

Après les changements Symfony, votre Flutter app:

1. ✅ Appelle POST `/api/v1/auth/login` avec username + password
2. ✅ Reçoit accessToken + refreshToken
3. ✅ Sauvegarde tokens dans SharedPreferences
4. ✅ Inclut `Authorization: Bearer <token>` dans chaque requête
5. ✅ Si 401 → appelle refresh pour nouveau token
6. ✅ Si 403 → rôle utilisateur insuffisant

**La requête GET `/rest/v1/mobile/parent/profil` devrait fonctionner maintenant! ✨**
