# 🔄 Implémentation Auto-Refresh du Token - Flutter

**État:** 🚀 À implémenter  
**Priorité:** Haute  
**Estimation:** 2-3 heures

---

## 📋 Résumé du problème

Actuellement, votre Flutter app:
- ✅ Récupère accessToken (15 min) + refreshToken (30 jours) au login
- ❌ Ne renouvelle PAS le token automatiquement quand il expire
- ❌ Reçoit 401 après 15 minutes d'inactivité

**Solution:** Implémenter un interceptor HTTP qui détecte l'expiration et renouvelle automatiquement.

---

## 🎯 Approche recommandée

### Option 1: HttpInterceptor (Recommandée)
```
Client Flutter
    ↓
Envoyer requête GET /parent/profil
    ↓
Interceptor: Vérifier si token expire bientôt
    ├─ Oui → POST /refresh pour nouveau token → Réémettre requête
    └─ Non → Continuer normalement
    ↓
Réponse reçue
```

### Option 2: Setter du token
```
Chaque fois qu'on récupère le token:
  - Vérifier l'expiration
  - Si proche de l'expiration → rafraîchir
  - Retourner le token valide
```

**Préférer Option 1** pour transparence totale.

---

## 🛠️ Implémentation Step-by-Step

### Étape 1: Parser le JWT pour extraire l'expiration

**Fichier:** `lib/utils/jwt_utils.dart`

```dart
import 'dart:convert';

class JwtUtils {
  /// Décoder un JWT et retourner le payload
  static Map<String, dynamic>? decodeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      // Ajouter du padding si nécessaire
      var payload = parts[1];
      payload = payload.padRight(
        payload.length + (4 - payload.length % 4) % 4,
        '=',
      );

      final decoded = utf8.decode(base64Url.decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  /// Obtenir le timestamp d'expiration (en secondes depuis epoch)
  static int? getExpirationTimestamp(String token) {
    final payload = decodeToken(token);
    return payload?['exp'] as int?;
  }

  /// Vérifier si le token a expiré
  static bool isTokenExpired(String token) {
    final exp = getExpirationTimestamp(token);
    if (exp == null) return true;

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now > exp;
  }

  /// Vérifier si le token expire dans les N prochaines secondes
  static bool willTokenExpire(String token, {int withinSeconds = 60}) {
    final exp = getExpirationTimestamp(token);
    if (exp == null) return true;

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return (exp - now) <= withinSeconds;
  }

  /// Obtenir le temps restant avant expiration (en secondes)
  static int getSecondsUntilExpiration(String token) {
    final exp = getExpirationTimestamp(token);
    if (exp == null) return -1;

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return (exp - now).toInt();
  }
}
```

**Tests:**
```dart
void main() {
  final token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...";
  
  print(JwtUtils.isTokenExpired(token));           // false
  print(JwtUtils.willTokenExpire(token));          // false
  print(JwtUtils.getSecondsUntilExpiration(token)); // 876 (env)
}
```

---

### Étape 2: Créer un service de refresh automatique

**Fichier:** `lib/service/token_refresh_service.dart`

```dart
import 'package:flutter/foundation.dart';
import '../api/authentification.dart';
import '../service/session_service.dart';
import '../utils/jwt_utils.dart';

class TokenRefreshService {
  TokenRefreshService({
    required SessionService sessionService,
    required AuthenticationApi authenticationApi,
  })  : _sessionService = sessionService,
        _authenticationApi = authenticationApi;

  final SessionService _sessionService;
  final AuthenticationApi _authenticationApi;

  /// Obtenir un token valide en le rafraîchissant si nécessaire
  Future<String?> getValidAccessToken() async {
    try {
      final currentToken = await _sessionService.token();
      if (currentToken == null) return null;

      // Si token n'expire pas dans la prochaine minute, OK
      if (!JwtUtils.willTokenExpire(currentToken, withinSeconds: 60)) {
        return currentToken;
      }

      debugPrint('⏱️ Token expire bientôt, rafraîchissement...');
      return await _refreshToken();
    } catch (e) {
      debugPrint('❌ Erreur lors de la vérification du token: $e');
      return null;
    }
  }

  /// Rafraîchir le token en utilisant le refreshToken
  Future<String?> _refreshToken() async {
    try {
      final refreshToken = await _sessionService.refreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        debugPrint('❌ Pas de refresh token disponible');
        return null;
      }

      debugPrint('🔄 Appel POST /auth/refresh...');
      
      // Appeler l'API de refresh
      // Note: Vous devez créer cette méthode dans AuthenticationApi
      final response = await _authenticationApi.refreshAccessToken(
        refreshToken: refreshToken,
      );

      if (response == null) {
        debugPrint('❌ Refresh échoué');
        return null;
      }

      final newAccessToken = response['accessToken']?.toString() ?? '';
      if (newAccessToken.isEmpty) {
        return null;
      }

      // Sauvegarder le nouveau token
      await _sessionService.saveSession(newAccessToken, response['user']);

      // Optionnel: Sauvegarder le nouveau refreshToken s'il a changé
      final newRefreshToken = response['refreshToken']?.toString();
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await _sessionService.saveRefreshToken(newRefreshToken);
      }

      debugPrint('✅ Token rafraîchi avec succès');
      return newAccessToken;
    } catch (e) {
      debugPrint('❌ Erreur lors du refresh: $e');
      return null;
    }
  }

  /// Effacer la session (logout)
  Future<void> clearSession() async {
    final refreshToken = await _sessionService.refreshToken();
    
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        // Optionnel: Appeler /auth/logout
        // await _authenticationApi.logout(refreshToken);
      } catch (e) {
        debugPrint('⚠️ Erreur lors du logout: $e');
      }
    }

    await _sessionService.clear();
  }
}
```

---

### Étape 3: Mettre à jour MobileApi pour utiliser le service de refresh

**Fichier:** `lib/api/mobile_api.dart`

Mettre à jour la méthode `_send()`:

```dart
Future<Map<String, dynamic>> _send(
  String method,
  String endpoint, {
  Map<String, String?> queryParameters = const {},
  Map<String, dynamic>? body,
}) async {
  final stopwatch = Stopwatch()..start();

  try {
    // 🔄 NOUVEAU: Utiliser TokenRefreshService
    // Remplacer: var token = await _sessionService.token();
    // Par:
    var token = await _tokenRefreshService.getValidAccessToken();

    if (token == null || token.isEmpty) {
      throw const MobileApiException(
        'Votre session a expiré.',
      );
    }

    // ... reste du code inchangé ...
  }
  // ...
}
```

**Injection du service:**
```dart
class MobileApi {
  MobileApi({
    SessionService sessionService = const SessionService(),
    AuthenticationApi authenticationApi = const AuthenticationApi(),
    http.Client? client,
  })  : _sessionService = sessionService,
        _authenticationApi = authenticationApi,
        _tokenRefreshService = TokenRefreshService(
          sessionService: sessionService,
          authenticationApi: authenticationApi,
        ),
        _client = client ?? _sharedClient;

  final SessionService _sessionService;
  final AuthenticationApi _authenticationApi;
  late final TokenRefreshService _tokenRefreshService;
  // ...
}
```

---

### Étape 4: Ajouter la méthode `refreshAccessToken()` à AuthenticationApi

**Fichier:** `lib/api/authentification.dart`

Ajouter cette méthode à la classe `AuthenticationApi`:

```dart
Future<Map<String, dynamic>?> refreshAccessToken({
  required String refreshToken,
}) async {
  final uri = Uri.parse('${ApiConfig.baseUrl}/v1/auth/refresh');

  final headers = const {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  final requestBody = {
    'refreshToken': refreshToken,
  };

  debugPrint('');
  debugPrint('╔══════════════════════════════════════');
  debugPrint('║ AUTHENTICATION API - REFRESH TOKEN');
  debugPrint('╠══════════════════════════════════════');
  debugPrint('║ METHOD  : POST');
  debugPrint('║ URL     : $uri');
  debugPrint('║ HEADERS : ${jsonEncode(headers)}');
  debugPrint('║ BODY    : ${jsonEncode({'refreshToken': '****'})}');
  debugPrint('╚══════════════════════════════════════');

  try {
    final response = await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode(requestBody),
        )
        .timeout(const Duration(seconds: 20));

    debugPrint('');
    debugPrint('╔══════════════════════════════════════');
    debugPrint('║ AUTHENTICATION API - REFRESH RESPONSE');
    debugPrint('╠══════════════════════════════════════');
    debugPrint('║ STATUS CODE : ${response.statusCode}');
    debugPrint('║ BODY         : ${response.body}');
    debugPrint('╚══════════════════════════════════════');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      debugPrint('❌ Refresh échoué (${response.statusCode})');
      return null;
    }

    final body = _decode(response.body);

    // Format: {code: "0", message: "Succès", data: {tokens: {...}, user: {...}}}
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;

    final tokens = data['tokens'] is Map<String, dynamic>
        ? data['tokens'] as Map<String, dynamic>
        : {};

    final accessToken = tokens['accessToken']?.toString() ?? '';
    final refreshTokenNew = tokens['refreshToken']?.toString() ?? '';

    if (accessToken.isEmpty || refreshTokenNew.isEmpty) {
      debugPrint('❌ Réponse refresh invalide');
      return null;
    }

    return {
      'accessToken': accessToken,
      'refreshToken': refreshTokenNew,
      'user': data['user'],
    };
  } catch (e, stackTrace) {
    debugPrint('');
    debugPrint('╔══════════════════════════════════════');
    debugPrint('║ AUTHENTICATION API - REFRESH ERROR');
    debugPrint('╠══════════════════════════════════════');
    debugPrint('║ ERROR : $e');
    debugPrint('║ STACK TRACE : $stackTrace');
    debugPrint('╚══════════════════════════════════════');
    return null;
  }
}
```

---

## 📊 Flux d'exécution

```
1. Client appelle MobileApi.get('/parent/profil')
   ↓
2. MobileApi._send() récupère token
   ↓
3. TokenRefreshService.getValidAccessToken()
   ├─ Cherche token en SharedPreferences
   ├─ Décode JWT
   ├─ Vérifie si expire dans 60 secondes
   │  ├─ OUI → Appeler POST /auth/refresh
   │  │       → Sauvegarder nouveau token
   │  │       → Retourner nouveau token
   │  └─ NON → Retourner token actuel
   ↓
4. MobileApi._send() ajoute Authorization header
   ↓
5. Envoyer requête GET /parent/profil
   ↓
6. Réponse 200 OK
```

---

## ✅ Avantages

✅ **Transparent:** Client Flutter ne remarque rien  
✅ **Automatique:** Pas d'appel manuel de refresh  
✅ **Efficace:** Ne refresh que si nécessaire (60s avant expiration)  
✅ **Résilient:** Gère les erreurs de refresh  
✅ **Secure:** Ne stocke jamais token expiré  

---

## ⚠️ Points d'attention

1. **Vérifier que `/v1/auth/refresh` fonctionne en backend** (voir résolutions précédentes)
2. **Ne pas logger les tokens** (utiliser `****` au lieu)
3. **Tester le refresh après 14+ minutes** (voir TEST-JWT-API.md)
4. **Implémenter proper error handling** si refresh échoue (retourner à login)

---

## 🧪 Tests recommandés

```dart
void main() {
  test('JwtUtils.willTokenExpire détecte expiration proche', () {
    // Token expire dans 30 secondes
    final token = generateTokenWithExpiration(DateTime.now().add(Duration(seconds: 30)));
    expect(JwtUtils.willTokenExpire(token, withinSeconds: 60), isTrue);
  });

  test('TokenRefreshService rafraîchit automatiquement', () async {
    // Simuler token qui expire dans 30s
    // Appeler getValidAccessToken()
    // Vérifier que POST /refresh est appelé
    // Vérifier que nouveau token est sauvegardé
  });
}
```

---

## 📚 Fichiers à créer/modifier

| Fichier | Action | Complexité |
|---------|--------|-----------|
| `lib/utils/jwt_utils.dart` | Créer | ⭐ Facile |
| `lib/service/token_refresh_service.dart` | Créer | ⭐⭐ Moyen |
| `lib/api/authentification.dart` | Modifier | ⭐⭐ Moyen |
| `lib/api/mobile_api.dart` | Modifier | ⭐⭐ Moyen |

**Temps total: 2-3 heures**

---

## 🎯 Checklist implémentation

- [ ] Créer `jwt_utils.dart` avec parsing/décodage JWT
- [ ] Créer `token_refresh_service.dart` avec logique de refresh
- [ ] Ajouter `refreshAccessToken()` à `AuthenticationApi`
- [ ] Modifier `MobileApi._send()` pour utiliser `TokenRefreshService`
- [ ] Tester avec token qui expire
- [ ] Vérifier que POST /auth/refresh est appelé automatiquement
- [ ] Vérifier que nouveau token est utilisé pour requête suivante
- [ ] Vérifier logs ne contiennent pas tokens complets

---

## 🚀 Après l'implémentation

Votre Flutter app aura:
- ✅ Token qui ne s'expira jamais (auto-refresh)
- ✅ Session persistante 30 jours
- ✅ Zéro erreur 401 (sauf logout)
- ✅ Transparence totale pour l'utilisateur
- ✅ Production-ready security
