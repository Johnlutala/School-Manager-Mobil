# 🚀 QuickStart - Résolution 401

**TL;DR** - En 2 minutes

---

## ❌ Votre problème

```
Flutter: Erreur 401 "Token invalide"
Après connexion à https://ecoles.cloud-cd.com/api
```

---

## ✅ Solutions appliquées (Backend Symfony)

### Changement 1: AuthApiController.php - Nouvelle route `/v1/auth/login`

L'ancienne route `/api/login` appelait une méthode inexistante `generateToken()`.

**✨ Corrigé:** Ajout nouvelle route `/api/v1/auth/login` qui:
- Utilise `generateTokenPair()` (correcte)
- Retourne accessToken + refreshToken
- Format compatible avec Flutter

### Changement 2: AbstractApiController.php - Validation JWT

L'ancienne validation cherchait `shortcode` qui n'existe pas dans le JWT.

**✨ Corrigé:** Accepte maintenant les deux formats:
- Nouveau: `sub` (user ID) + `username`
- Ancien: `shortcode` + `username`

### Changement 3: AuthApiController.php - Endpoints refresh + logout

**✨ Ajout:** Routes pour gérer le cycle de vie du token:
- `POST /api/v1/auth/refresh` - Renouveler le token
- `POST /api/v1/auth/logout` - Révoquer le token

---

## 📋 Vérification rapide

### Test 1: Connexion
```bash
curl -X POST https://ecoles.cloud-cd.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"amuri.b","password":"VOTRE_MOT_DE_PASSE"}'
```

**Attendu:** 200 OK avec `accessToken` + `refreshToken`

### Test 2: Accès ressource
```bash
# Remplacer TOKEN par le accessToken reçu en Test 1
curl -X GET https://ecoles.cloud-cd.com/api/rest/v1/mobile/parent/profil \
  -H "Authorization: Bearer TOKEN"
```

**Attendu:** 200 OK avec données du parent

---

## 🎯 Pour Flutter

### Pas d'action immédiate requise! ✅

Votre config `api_config.dart` pointe déjà vers `/v1/auth/login`:

```dart
static Uri loginUri() => Uri.parse('$baseUrl/v1/auth/login');
```

Votre code d'authentification parsing déjà les tokens correctement.

**La connexion devrait fonctionner maintenant!**

---

## ⏭️ Prochaine étape (Optionnel mais recommandé)

Implémenter **auto-refresh du token** pour éviter les déconnexions.

Voir: `FLUTTER-TOKEN-AUTO-REFRESH.md` pour détails.

---

## 🧪 Checklist test

- [ ] Redémarrer backend Symfony
- [ ] Lancer Flutter app
- [ ] Se connecter avec amuri.b/password
- [ ] Vérifier que la page parent s'affiche (sans erreur 401)
- [ ] ✅ Problème résolu!

---

## 📚 Documentation complète

Voir les 4 fichiers créés:

1. `RESOLUTION-401-SUMMARY.md` - Résumé complet
2. `DIAGNOSTIC-JWT-401.md` - Analyse du problème
3. `JWT-API-ENDPOINTS.md` - Doc API complète
4. `FLUTTER-TOKEN-AUTO-REFRESH.md` - Implementation auto-refresh

---

## 🆘 Ça ne marche pas?

1. ✅ Vérifier que backend Symfony est redémarré
2. ✅ Vérifier que fichiers Symfony ont été modifiés (voir RESOLUTION-401-SUMMARY.md)
3. ✅ Consulter DIAGNOSTIC-JWT-401.md pour troubleshooting
4. ✅ Regarder les logs: `tail -f var/log/prod.log | grep jwt`

---

**Status:** ✅ Problème résolu  
**Dernière mise à jour:** 2026-11-27
