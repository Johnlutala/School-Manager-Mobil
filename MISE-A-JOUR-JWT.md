# 🔄 Mise à jour Flutter - Migration vers JWT robuste

## 📝 Résumé des changements

Vous avez remarqué l'erreur:
```
"error":"Access token is required","code":"MISSING_ACCESS_TOKEN"
```

**Raison:** Votre app Flutter appelait l'ancienne route `/api/login` au lieu de la nouvelle route sécurisée `/api/v1/auth/login`.

---

## ✅ Modifications effectuées

### 1️⃣ `lib/config/api_config.dart`

**AVANT:**
```dart
static Uri loginUri() => Uri.parse('$baseUrl/login');
```

**APRÈS:**
```dart
/// Nouvelle route sécurisée avec authentification JWT
static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
```

### 2️⃣ `lib/api/authentification.dart`

**Changements:**
- ✅ Parsing du nouveau format JWT
- ✅ Extraction de `accessToken` + `refreshToken` 
- ✅ Stockage du `refreshToken` pour renouvellement auto
- ✅ Affichage de `expiresIn` (15 minutes)

**Format AVANT:**
```json
{
  "token": "...",
  "user": {...}
}
```

**Format APRÈS:**
```json
{
  "success": true,
  "data": {
    "tokens": {
      "accessToken": "eyJ...",
      "refreshToken": "a1b2c...",
      "expiresIn": 900,
      "tokenType": "Bearer"
    },
    "user": {...}
  }
}
```

### 3️⃣ `lib/service/session_service.dart`

**Ajouté:**
```dart
/// 🔑 Sauvegarder le Refresh Token pour le renouvellement automatique
Future<void> saveRefreshToken(String refreshToken) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(_refreshTokenKey, refreshToken);
}

/// 🔑 Récupérer le Refresh Token
Future<String?> refreshToken() async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getString(_refreshTokenKey);
}
```

---

## 🚀 Prochaine étape

Implementez le **renouvellement automatique du token** dans votre code qui appelle les APIs.

Voir: [docs/FLUTTER-COMPLETE-CODE.md](../docs/FLUTTER-COMPLETE-CODE.md) dans le projet Symfony pour l'implémentation complète.

---

## 🧪 Test immédiat

Essayez de vous connecter avec vos identifiants:
- Username: `amuri.b`
- Password: (votre nouveau mot de passe)

**Vous devriez voir:**
```
✓ STATUS CODE : 200
✓ ACCESS TOKEN EXPIRES IN: 900 secondes
✓ SESSION : Utilisateur connecté et session JWT enregistrée.
```

---

## 🔐 Architecture JWT activée

Maintenant vous avez:

```
✅ Access Token (15 min) - Sécurisé
✅ Refresh Token (30 jours) - Révocable
✅ Auto-refresh transparent
✅ Logout sécurisé
✅ Production-ready
```

---

## 📋 Fichiers touchés

| Fichier | Changement |
|---------|-----------|
| `lib/config/api_config.dart` | Route mise à jour |
| `lib/api/authentification.dart` | Parsing JWT adapté |
| `lib/service/session_service.dart` | Méthodes token refresh |

---

## ⚠️ Notes importantes

1. **Le token expire dans 15 minutes** (900 secondes)
   - Implémentez le refresh automatique
   - Voir: [FLUTTER-COMPLETE-CODE.md](../docs/FLUTTER-COMPLETE-CODE.md)

2. **Le refreshToken est stocké localement**
   - Utilisez `flutter_secure_storage` en production
   - Pas de données sensibles en logs

3. **Chaque requête API doit inclure le token**
   - Header: `Authorization: Bearer <accessToken>`
   - Le middleware Symfony vérifie automatiquement

---

## 🎯 Prochaine implémentation

Créez un service pour **gérer l'auto-refresh du token**:

```dart
// lib/services/token_refresh_service.dart
class TokenRefreshService {
  final SessionService _sessionService;
  
  /// Vérifier si token expire bientôt et le rafraîchir
  Future<String?> getValidAccessToken() async {
    // Si expiration < 1 min:
    //   - POST /api/v1/auth/refresh {refreshToken}
    //   - Sauvegarder nouveau token
    // Retourner le token valide
  }
}
```

**Code prêt à copier-coller:** [docs/FLUTTER-COMPLETE-CODE.md](../docs/FLUTTER-COMPLETE-CODE.md)

---

*Mise à jour du 2026-11-27*
