# 🚀 Guide d'Intégration - Module Admin Amélioré

## ✨ Qu'est-ce qui a changé ?

L'espace administrateur de ScoolManager a été **complètement refondu** avec 4 nouveaux modules intégrés à partir de l'API Symfony :

1. **Gestion des Finances** 💰
2. **Gestion du Personnel** 👥
3. **Autorisations de Paie** ✅
4. **Gestion des Écoles** 🏫

---

## 📁 Nouveaux Fichiers

Tous les fichiers ont été créés dans la structure suivante :

```
lib/
├── api/
│   └── mobile_api.dart                      ✏️ Modifié (11 endpoints ajoutés)
├── models/
│   └── admin_models.dart                    ✨ Nouveau
├── pages/
│   ├── Admin/
│   │   ├── admin_finances.dart              ✨ Nouveau
│   │   ├── admin_personnel.dart             ✨ Nouveau
│   │   ├── admin_autorisations.dart         ✨ Nouveau
│   │   └── admin_ecoles.dart                ✨ Nouveau
│   └── dashboard_admin.dart                 ✏️ Modifié
└── widgets/
    └── app_error.dart                       ✨ Nouveau
```

---

## 🔧 Installation & Configuration

### 1. Prérequis
- Flutter 3.0+
- Dart 3.0+
- Backend Symfony actif et accessible

### 2. Mise à Jour des Dépendances
```bash
cd D:\Android\Projets Mobile\scoolmanager
flutter pub get
```

**Packages ajoutés** :
- `intl: ^0.19.0` - Formatage des dates et devises

### 3. Configuration API
Modifiez votre `lib/config/api_config.dart` pour pointer vers votre backend :

```dart
class ApiConfig {
  static const baseUrl = 'http://your-backend-url.com';
  // Exemple: 'http://localhost:8000' ou 'https://api.scoolmanager.com'
}
```

---

## 🎯 Utilisation

### Accès depuis le Dashboard Admin

Les 4 nouveaux modules sont accessibles via le dashboard admin amélioré :

```dart
// Automatically integrated - just navigate to DashboardAdmin
Navigator.push(context,
  MaterialPageRoute(builder: (_) => const DashboardAdmin()));
```

Le dashboard affiche maintenant :
- ✅ 8 raccourcis (au lieu de 4)
- ✅ Résumé financier global
- ✅ Alerte autorisations en attente
- ✅ Statistiques complètes

### Accès Direct aux Modules

```dart
// Finances
import 'pages/Admin/admin_finances.dart';
Navigator.push(context,
  MaterialPageRoute(builder: (_) => const AdminFinancesPage()));

// Personnel
import 'pages/Admin/admin_personnel.dart';
Navigator.push(context,
  MaterialPageRoute(builder: (_) => const AdminPersonnelPage()));

// Autorisations
import 'pages/Admin/admin_autorisations.dart';
Navigator.push(context,
  MaterialPageRoute(builder: (_) => const AdminAutorisationsPage()));

// Écoles
import 'pages/Admin/admin_ecoles.dart';
Navigator.push(context,
  MaterialPageRoute(builder: (_) => const AdminEcolesPage()));
```

---

## 📊 Fonctionnalités Détaillées

### 1️⃣ Finances
**Route** : `lib/pages/Admin/admin_finances.dart`

**Fonctionnalités** :
- 📋 Liste complète des mouvements (entrées/sorties)
- 🔍 Filtres avancés :
  - Par type (entrées, sorties, tous)
  - Par devise (USD, CDF)
  - Par plage de dates
  - Pagination (30 items par défaut)
- 💳 Affichage détaillé :
  - Date/heure de la transaction
  - Montant et devise
  - Nature et libellé
  - École associée

**API Endpoints** :
```
GET /rest/v1/admin/finance/mouvements
  Paramètres: ?ecole=ID&devise=USD&sens=entree&du=2024-01-01&au=2024-12-31&page=1&limite=30
```

---

### 2️⃣ Personnel
**Route** : `lib/pages/Admin/admin_personnel.dart`

**Fonctionnalités** :
- 🔎 Recherche par nom
- 🏷️ Filtrage par statut (actif/inactif)
- 📊 Statistiques :
  - Nombre total de personnes
  - Répartition par fonction
  - Répartition par école
- 📋 Affichage détaillé :
  - Matricule
  - Fonction
  - Téléphone
  - École d'affectation
  - Statut (actif/inactif)
  - Compte utilisateur

**API Endpoints** :
```
GET /rest/v1/admin/personnel
  Paramètres: ?ecole=ID&fonction=ID&statut=1&q=nom
```

---

### 3️⃣ Autorisations de Paie
**Route** : `lib/pages/Admin/admin_autorisations.dart`

**Fonctionnalités** :
- 📝 Création de nouvelles autorisations
- 🔍 Filtrage par statut (attente, validée, rejetée)
- 🏷️ Filtrage par type (salaire, décaissement)
- ✅ Actions :
  - Valider une demande
  - Refuser avec motif
  - Consulter l'historique
- 🎨 Statuts visuels :
  - 🟡 En attente (orange)
  - 🟢 Validée (vert)
  - 🔴 Rejetée (rouge)

**API Endpoints** :
```
GET /rest/v1/admin/autorisations
  Paramètres: ?ecole=ID&statut=attente&type=salaire

POST /rest/v1/admin/autorisations
  Body: {ecole: ID, type: "salaire", mois: "2024-12"}

POST /rest/v1/admin/autorisations/{id}/decision
  Body: {decision: "valider", motif: "optional"}
```

---

### 4️⃣ Écoles
**Route** : `lib/pages/Admin/admin_ecoles.dart`

**Fonctionnalités** :
- 🏫 Vue d'ensemble de toutes les écoles
- 📊 Statistiques rapides :
  - Nombre d'élèves
  - Nombre d'enseignants
  - Nombre de personnel
- 🔍 Détails par école :
  - Répartition des élèves par classe
  - Répartition des élèves par option
  - Taux de paiement (%)
  - Montants encaissés par devise
- 📈 Indicateurs visuels :
  - Barre de progression colorée
  - Code couleur taux de paiement

**API Endpoints** :
```
GET /rest/v1/admin/ecoles

GET /rest/v1/admin/ecoles/{id}/classes

GET /rest/v1/admin/ecoles/{id}/options
```

---

## 🔐 Authentification & Sécurité

Tous les endpoints nécessitent une authentification JWT valide :

```dart
// Automatique via SessionService
final token = await sessionService.token();
// Headers: Authorization: Bearer {token}
```

**Rôles requis** :
- `ROLE_ADMIN`
- `ROLE_PROMOTEUR`

---

## 🛠️ Troubleshooting

### "Package intl not found"
```bash
flutter pub get
flutter clean
flutter pub get
```

### "Endpoint not found (404)"
- Vérifiez `ApiConfig.baseUrl`
- Assurez-vous que le backend est actif
- Vérifiez les logs du backend

### "Unauthorized (401)"
- Token JWT expiré → reconnexion
- Rôle insuffisant → utiliser un compte admin
- Vérifiez `SessionService`

### "Build fails"
```bash
flutter clean
flutter pub get
flutter analyze --no-fatal-infos
flutter run
```

---

## 📱 Testing

### Test des Endpoints
```bash
# Via terminal
curl -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  http://your-backend/rest/v1/admin/dashboard

curl -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  "http://your-backend/rest/v1/admin/finance/mouvements?devise=USD"
```

### Test dans l'Application
1. Connectez-vous en tant qu'admin
2. Accédez au dashboard
3. Cliquez sur chaque raccourci
4. Testez les filtres
5. Testez les actions (valider, créer, etc.)

---

## 📚 Documentation Complète

Pour plus de détails, consultez :

- **[`ADMIN-MODULE-IMPROVEMENTS.md`](../ADMIN-MODULE-IMPROVEMENTS.md)**
  - Guide complet des fonctionnalités
  - Endpoints API détaillés
  - Notes de développement

- **[`CHANGELOG-ADMIN-MODULE.md`](../CHANGELOG-ADMIN-MODULE.md)**
  - Résumé des changements
  - Statistiques du code
  - Points d'intégration

---

## 🎓 Guide de Développement

### Ajouter un Nouvel Endpoint

1. **Dans `mobile_api.dart`** :
```dart
Future<Map<String, dynamic>> adminMonNouvelEndpoint() =>
    get('/rest/v1/admin/mon-endpoint');
```

2. **Dans le modèle approprié** :
```dart
// lib/models/admin_models.dart
class MonModel {
  final String id;
  // ...
  factory MonModel.fromJson(Map<String, dynamic> json) {
    return MonModel(/* ... */);
  }
}
```

3. **Dans la page** :
```dart
final response = await _api.adminMonNouvelEndpoint();
final data = MonModel.fromJson(response);
```

### Ajouter une Nouvelle Page

1. Créer : `lib/pages/Admin/admin_ma_page.dart`
2. Importer dans : `dashboard_admin.dart`
3. Ajouter un raccourci : `_Shortcut()` dans le GridView

---

## 🔄 Mise à Jour Automatique

Consultez le backend pour les changements d'API :

```bash
# Backend Symfony
cd C:\wamp64\www\Projet Symfony\Gestionecole
git pull
php bin/console cache:clear
```

Puis dans Flutter :
```bash
flutter pub get
```

---

## 📞 Support

En cas de problème :

1. Vérifiez les logs Flutter : `flutter logs`
2. Vérifiez les logs Symfony : `symfony console log:tail`
3. Vérifiez la connexion API
4. Consültez la documentation complète

---

## ✅ Checklist de Déploiement

- [ ] `pubspec.yaml` mis à jour
- [ ] `flutter pub get` exécuté
- [ ] `ApiConfig.baseUrl` configuré
- [ ] `flutter analyze` sans erreurs
- [ ] Tests des 4 modules effectués
- [ ] Authentification vérifiée
- [ ] Dépendances du backend à jour

---

## 🎉 Prêt ?

Vous êtes maintenant prêt à utiliser l'espace admin amélioré !

```bash
flutter run
```

Connectez-vous avec un compte admin et explorez les nouvelles fonctionnalités. 🚀

---

**Version** : 2.0.0  
**Date** : Décembre 2024  
**Statut** : ✅ Prêt pour production  
