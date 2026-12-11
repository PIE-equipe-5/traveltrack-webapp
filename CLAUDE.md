# CLAUDE.md

Ce fichier donne à Claude le contexte et les règles pour travailler dans ce dépôt.

**Claude doit relire ce fichier en entier avant toute modification dans ce dépôt, à chaque fois, pas seulement en début de session.**

## Présentation du projet

**Pitch :** « Travel Track — Donnez un score à votre curiosité. » Travel Track transforme l'exploration d'une ville en jeu réel : l'utilisateur découvre des quêtes culturelles, gastronomiques et historiques géolocalisées, les valide par photo + vérification GPS, et suit sa progression sur la ville.

- **Produit :** application **web** en Flutter, pensée mobile d'abord (utilisée surtout depuis le navigateur d'un téléphone). Il n'y a plus d'application mobile native.
- **Architecture :** MVVM (Model-View-ViewModel)
- **Langage :** Dart (Flutter web) — nom du package : `traveltrack`
- **Gestion d'état :** `ChangeNotifier` / `ValueNotifier` de Flutter, écoutés dans les vues avec `ListenableBuilder`. Pas de Provider, Riverpod ni Bloc.
- **Base de données & auth :** Supabase (hébergement UE)
- **Analytics :** PostHog (hébergement UE), uniquement après consentement
- **Hébergement :** Vercel (front Flutter web) · Render (API Node.js)

## Périmètre fonctionnel — MVP

Le MVP couvre strictement ce qui est nécessaire pour démontrer la proposition de valeur : un utilisateur ouvre l'app web, découvre des quêtes autour de lui, en valide, et suit sa progression sur la ville pilote (Paris).

| Module | Fonctionnalités | Priorité |
|---|---|---|
| Auth & onboarding | Création de compte email/mdp, connexion, mot de passe oublié / réinitialisation, demande des autorisations navigateur (géolocalisation, caméra), choix du consentement analytics | Must |
| Quêtes (cœur) | Carte avec quêtes géolocalisées, liste par distance, fiche détaillée (titre, photo, description, lieu, type), géoloc temps réel, validation par photo + vérification GPS, notifications à proximité | Must |
| Progression | Profil (pseudo, photo, stats), mur des quêtes complétées, barre de progression ville en %, badges simples (1 par quartier/thématique) | Must |
| Favoris | Mise en favori d'une quête pour la retrouver plus tard | Should |
| Gestion des quêtes | Formulaire de création de quête dans l'app (`/admin/quests/new`), réservé aux rôles `editor` et `admin` ; modération des photos | Must |
| Légal | CGU, mentions légales, politique de confidentialité accessibles depuis l'app | Must |

**Backlog post-MVP (non priorisé) :** social (amis, fil, partage), UGC (quêtes créées par les utilisateurs, validation IA des photos), gamification avancée (XP/niveaux, avatar, quêtes duo/groupe, classements), enrichissement (itinéraire IA, traduction, audio-guides, souvenirs), nouvelles villes et partenariats locaux.

### Hors périmètre
Réservation de billets/transports/hébergements, paiements in-app, marketplace de guides, applications natives iOS/Android.

## Stack technique

### Front — `frontend/`
- Flutter web, Material 3
- Navigation : `go_router` (`lib/src/navigation/app_router.dart`)
- Carte : `flutter_map` + `flutter_map_vector_tiles`, tuiles OpenFreeMap (données OpenStreetMap, sans clé d'API), style dans `assets/map_style.json`, coordonnées avec `latlong2`
- Géolocalisation : `geolocator` (API de géolocalisation du navigateur)
- Données & auth : `supabase_flutter` (client unique dans `lib/src/services/supabase_client.dart`)
- Analytics : `posthog_flutter`, configuré dans `web/index.html`
- Configuration : `flutter_dotenv` (fichier `.env` chargé comme asset)
- Stockage local : `shared_preferences` (ex. choix du consentement analytics)

### API — `backend/`
- Node.js + Express, client Supabase avec la clé service role
- Routes : `quests` (création, étapes, vérification de position, photo de preuve) et `trips`
- Middlewares d'accès : `requireAuth`, `requireRole`, `requireQuestCreator`, `requireAdmin`
- Déployée sur Render (`backend/render.yaml`)
- Le front lit et écrit aujourd'hui directement dans Supabase (sous RLS) ; il n'appelle pas encore cette API.

### Supabase
- Tables principales : `quests` (+ étapes, complétions), `user_roles`
- RLS activée : le front n'accède aux données qu'avec la session de l'utilisateur connecté
- Rôles : `user` (par défaut), `editor`, `admin`, lus dans les App Metadata (`role`) et gérés via la table `user_roles` (voir `lib/src/models/user_role.dart`)
- Les scripts SQL sont dans `backend/supabase/`, numérotés (`002_…`, `003_…`, `004_…`). Tout changement de schéma ou de politique RLS passe par un nouveau script numéroté.

### PostHog
- Actif **uniquement sur le web** et **uniquement après consentement** : sans accord, le SDK n'est même pas téléchargé.
- Point d'entrée unique : `AnalyticsService.instance` (`lib/src/services/analytics_service.dart`). Ne jamais appeler `Posthog()` ailleurs.
- Les noms d'événements sont déclarés dans `AnalyticsEvents` ; ajouter un événement = ajouter une constante.
- Les pages vues sont envoyées automatiquement par `RouterScreenViewTracker` à chaque changement de route.
- **Ne jamais envoyer** d'email, de nom, de coordonnées GPS ni de photo à PostHog.
- Une panne d'analytics ne doit jamais casser l'app : les erreurs sont journalisées, jamais propagées.

### Hébergement
- **Vercel** — projet relié à `PIE-equipe-5/traveltrack-webapp`, Root Directory `frontend/`. Chaque push sur `main` déploie en production ; les autres branches créent des previews.
  - `frontend/vercel.json` lance `scripts/vercel_build.sh`, qui télécharge Flutter (version épinglée dans le script), recrée le `.env` à partir des variables Vercel puis lance `flutter build web --release` (sortie : `build/web`).
  - Variables à définir dans Vercel : `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
- **Render** — API Node.js (`backend/`).

### Variables d'environnement

| Variable | Où | Description |
|---|---|---|
| `SUPABASE_URL` | front + API | URL du projet Supabase |
| `SUPABASE_ANON_KEY` | front uniquement | Clé publique (anon) |
| `SUPABASE_SERVICE_ROLE_KEY` | API uniquement | Clé service role — **ne jamais l'exposer côté front** |
| `ALLOWED_ORIGIN` | API | Origine autorisée (CORS) |
| `PORT` | API | Port d'écoute (3000 par défaut) |

Le `.env` du front n'est pas versionné (`frontend/.env.example` sert de modèle).

### Outils
Git/GitHub · Vercel · Render · Supabase · PostHog · Figma · Notion/Jira · Discord/Slack

### Exigences non fonctionnelles (MVP)
- **Compatibilité :** navigateurs récents (Chrome, Safari, Firefox, Edge), en priorité sur mobile. L'app s'affiche dans un cadre de largeur max 430 px centré sur grand écran (voir `builder` dans `main.dart`).
- **Performance :** premier affichage < 3 s · carte < 2 s · validation de quête < 5 s.
- **Sécurité & RGPD :** consentement explicite (y compris pour l'analytics), droit à l'oubli, export des données, mots de passe gérés par Supabase Auth, géolocalisation jamais revendue ni envoyée à l'analytics.
- **Accessibilité :** contrastes WCAG AA, tailles de police adaptables, compatibilité lecteurs d'écran sur les écrans principaux.
- **Maintenabilité :** code documenté, `flutter analyze` sans erreur, tests sur les fonctions critiques (validation de quête, calcul de progression), versionnement sémantique.

## Architecture — MVVM

Le code suit une séparation MVVM stricte :

- **Model** — classes de données et logique métier pure. Aucun import de widget Flutter.
- **View** — UI uniquement (écrans/widgets). Pas de logique métier, pas d'accès direct aux données, pas d'orchestration asynchrone. Toute action est déléguée à un ViewModel.
- **ViewModel** — `ChangeNotifier` qui porte l'état de l'écran, l'expose à la vue et appelle les services. Aucune référence à des widgets.

Arborescence réelle du front :
```
frontend/lib/
  main.dart              # init dotenv, Supabase, consentement + PostHog, thème, router
  src/
    models/              # données et logique métier (Quest, UserRole, validateurs…)
    viewmodels/          # ChangeNotifier (AuthViewModel, MapLocationViewModel…)
    views/               # écrans (auth/, legal/, map, quêtes, profil…)
    widgets/             # widgets réutilisables partagés
    services/            # Supabase, auth, quêtes, localisation, permissions, analytics
    navigation/          # go_router, redirections, suivi des pages vues
    constants/           # AppStrings, AppColors, textes légaux
frontend/test/           # tests (models/, viewmodels/, écrans)
```

- Les ViewModels partagés sont exposés en singletons de module (ex. `authViewModel`, `analyticsConsentViewModel`).
- Le code propre à une plateforme utilise des imports conditionnels : `xxx.dart` + `xxx_web.dart` + `xxx_non_web.dart` (voir `permission_service*` et `analytics_sdk_loader*`).
- Les redirections de `app_router.dart` s'appliquent dans cet ordre : réinitialisation du mot de passe → choix du consentement analytics → pages publiques → connexion → rôles. Garder cet ordre en ajoutant une route protégée.
- Les dossiers `android/`, `ios/`, `macos/`, `linux/` et `windows/` sont des restes du template Flutter : ce ne sont pas des cibles, ne pas les modifier.
- `services/data/mock_data.dart` contient des données factices d'avant l'intégration Supabase : ne pas s'en servir pour de nouvelles fonctionnalités.

Avant d'ajouter un fichier, vérifier si la couche existe déjà et placer le code au bon endroit plutôt que de créer une structure parallèle.

## Conventions de code

- **Nommage :** chaque variable, paramètre, fonction ou classe a un nom explicite qui reflète son rôle. Pas d'abréviations obscures ni de noms génériques (`data`, `tmp`, `x`, `val`, `res`), sauf portée triviale (compteur de boucle `i`). Préférer un nom un peu plus long mais clair.
- **Commentaires et textes :** en français.
- **Imports :** imports de package uniquement (`package:traveltrack/src/...`).

## À toujours faire

- **Gérer explicitement les états chargement / erreur / succès dans l'UI.** Tout écran qui dépend de données asynchrones affiche ces trois états : pas d'échec silencieux, pas de spinner infini.
- **Effacer l'erreur dès que l'utilisateur corrige.** Quand l'utilisateur modifie un champ ou relance une action en erreur, réinitialiser l'état d'erreur associé.
- **Gérer les erreurs de toute méthode asynchrone** (`try/catch`, `.catchError`…). Aucune exception non gérée ne doit atteindre l'utilisateur.
- **Chercher dans `lib/src/widgets/` avant de créer un widget.** Réutiliser ou étendre plutôt que dupliquer.
- **Extraire un widget réutilisable** dès qu'un même motif d'UI apparaît deux fois.
- **Passer par les services existants** : `supabase` (client unique), `AnalyticsService.instance`, `LocationService`, `PermissionService`.
- **Respecter les RLS Supabase** : toute nouvelle table ou politique est accompagnée d'un script SQL numéroté dans `backend/supabase/`.

## À ne jamais faire

- **Pas de texte en dur dans l'UI.** Tout texte visible passe par `AppStrings` (`lib/src/constants/app_strings.dart`), ou un fichier de constantes dédié du même dossier.
- **Pas de couleur en dur.** Les couleurs viennent de `AppColors` (`lib/src/constants/app_colors.dart`) ou du thème défini dans `main.dart` ; jamais de `Color(0x…)` ni de `Colors.xxx` dans un widget.
- **Pas de `print()` / `debugPrint()` / `console.log()`.** Journaliser avec `developer.log` (`dart:developer`) en indiquant `name`, `error` et `stackTrace`, comme dans `AnalyticsService`.
- **Pas d'imports relatifs** (ex. `../models/quest.dart`).
- **Pas de commentaire `TODO` dans une PR.** Terminer le travail, ouvrir un ticket, ou laisser le code hors de la PR.
- **Pas de logique dupliquée entre fichiers.** Extraire une fonction, un widget ou un service partagé.
- **Pas de clé service role ni de secret côté front**, et pas de `.env` commité.
- **Pas de données personnelles dans PostHog** (email, nom, position GPS, photo).

## Avant d'ouvrir une PR

- [ ] `flutter analyze` sans erreur et `flutter test` au vert
- [ ] Aucun `print` / `debugPrint` / `console.log` dans le diff
- [ ] Aucun commentaire `TODO` dans le diff
- [ ] Aucun texte ni couleur en dur ajouté
- [ ] Toutes les nouvelles méthodes asynchrones gèrent leurs erreurs
- [ ] États chargement / erreur / succès couverts dans l'UI nouvelle ou modifiée
- [ ] Aucun import relatif ajouté
- [ ] `lib/src/widgets/` vérifié avant d'ajouter un widget
- [ ] Aucune logique dupliquée depuis un autre fichier
- [ ] Changement de schéma Supabase → script SQL numéroté ajouté dans `backend/supabase/`
- [ ] Nouvel événement analytics → déclaré dans `AnalyticsEvents`, sans donnée personnelle

## Commandes

```bash
# Front (depuis frontend/)
cp .env.example .env          # puis renseigner SUPABASE_URL et SUPABASE_ANON_KEY
flutter pub get               # installer les dépendances
flutter run -d chrome         # lancer l'app web en local
flutter test                  # lancer les tests
flutter analyze               # lint
dart format lib test          # formater
flutter build web --release   # build de production (sortie : build/web)

# API (depuis backend/)
npm install
npm run dev                   # serveur avec rechargement (nodemon)
npm test                      # tests (node --test)
```

## Notes pour Claude

- En modifiant une vue, ne pas y ajouter de logique métier : la déplacer dans le ViewModel.
- Pour un nouvel écran, créer ensemble le modèle, la vue et le ViewModel si besoin, déclarer la route dans `app_router.dart` et ajouter ses textes dans `AppStrings`.
- En cas de doute sur l'emplacement d'une UI partagée, la mettre dans `lib/src/widgets/` avec un nom descriptif et réutilisable (pas lié à une seule fonctionnalité).
- Signaler les violations de ces règles rencontrées en travaillant à proximité, plutôt que de les laisser passer en silence.
