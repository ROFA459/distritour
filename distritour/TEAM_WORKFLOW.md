# 🚀 Guide Architecture Multi-App - DistriTour (Client & Commerçant)

Le projet **DistriTour** est séparé en **2 applications indépendantes** partageant le même socle `core/` :
1. **Application CLIENT** (`lib/main_client.dart`) : Bleu Roi 🔵
2. **Application COMMERÇANT** (`lib/main_merchant.dart`) : Indigo 🟣

---

## 💻 Commandes de Lancement

### 📱 1. Lancer l'application CLIENT :
```bash
flutter run -t lib/main_client.dart -d windows
```

### 🏪 2. Lancer l'application COMMERÇANT :
```bash
flutter run -t lib/main_merchant.dart -d windows
```

---

## 📁 Organisation des Fichiers

```
lib/
├── core/                               --> Socle commun (Thèmes, Widgets, Utilitaires)
│   ├── config/app_config.dart          --> Configuration AppType.client / AppType.merchant
│   ├── routing/
│   │   ├── client_router.dart          --> GoRouter de l'app Client
│   │   └── merchant_router.dart        --> GoRouter de l'app Commerçant
│   ├── theme/                          --> AppColors (Couleurs Client & Commerçant), AppTheme
│   └── widgets/                        --> AppButton, AppTextField, AppCard, AppAppBar
│
├── features/                           --> Dossiers par fonctionnalités
│   ├── auth/                           --> Connexion / Inscription (Commun)
│   ├── client/                         --> [App Client] Accueil, Suivi Colis, Commandes Client
│   ├── merchant/                       --> [App Commerçant] Dashboard, Expéditions, Boutique
│   ├── tours/                          --> Tournées & Livraisons
│   ├── profile/                        --> Profils
│   └── settings/                       --> Paramètres
│
├── main_client.dart                    --> Point d'entrée App Client 🔵
├── main_merchant.dart                  --> Point d'entrée App Commerçant 🟣
├── main_layout.dart                    --> Shell Scaffold adapté selon le type d'application
└── main.dart                           --> Point d'entrée par défaut (Client)
```
