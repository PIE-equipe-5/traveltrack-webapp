// path: lib/src/navigation/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traveltrack/src/viewmodels/analytics_consent_viewmodel.dart';
import 'package:traveltrack/src/views/analytics_consent_screen.dart';
import 'package:traveltrack/src/views/auth/forgot_password_screen.dart';
import 'package:traveltrack/src/views/auth/reset_password_screen.dart';
import 'package:traveltrack/src/views/legal/legal_notice_screen.dart';
import 'package:traveltrack/src/views/legal/terms_of_use_screen.dart';

import '../services/supabase_client.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../views/auth/login_screen.dart';
import '../views/auth/register_screen.dart';
import '../views/add_quest_screen.dart';
import '../views/map_screen.dart';
import '../views/permission_onboarding_screen.dart';
import '../views/profile_screen.dart';
import '../views/quests_list_screen.dart';
import '../views/quest_detail_screen.dart';
import '../views/root_tabs_screen.dart';
import '../views/trip_detail_screen.dart';
import 'go_router_refresh_stream.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Adresse de l'écran des conditions d'utilisation.
const termsOfUseLocation = '/legal/terms';

/// Adresse de l'écran des mentions légales.
const legalNoticeLocation = '/legal/notice';

/// Pages consultables avec ou sans compte (documents légaux).
const _publicLocations = {termsOfUseLocation, legalNoticeLocation};

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/map',
  refreshListenable: Listenable.merge([
    GoRouterRefreshStream(supabase.auth.onAuthStateChange),
    authViewModel.isPasswordRecoveryPending,
    analyticsConsentViewModel,
  ]),
  redirect: (context, state) {
    const resetPasswordLocation = '/auth/reset-password';
    // Le lien de réinitialisation ouvre une session : on impose la saisie du
    // nouveau mot de passe avant de donner accès au reste de l'application.
    if (authViewModel.isPasswordRecoveryPending.value) {
      return state.matchedLocation == resetPasswordLocation
          ? null
          : resetPasswordLocation;
    }

    // Le choix est demandé avant tout le reste, pour que l'inscription puisse
    // être mesurée quand l'utilisateur a accepté.
    const analyticsConsentLocation = '/analytics-consent';
    if (analyticsConsentViewModel.isChoiceRequired) {
      return state.matchedLocation == analyticsConsentLocation
          ? null
          : analyticsConsentLocation;
    }
    if (state.matchedLocation == analyticsConsentLocation) return '/map';

    if (_publicLocations.contains(state.matchedLocation)) return null;

    final loggedIn = authViewModel.isAuthenticated;
    if (state.matchedLocation == resetPasswordLocation) {
      return loggedIn ? '/map' : '/auth/login';
    }

    final loggingIn = const {
      '/auth/login',
      '/auth/register',
      '/auth/forgot-password',
    }.contains(state.matchedLocation);

    if (!loggedIn && !loggingIn) return '/auth/login';
    if (loggedIn && loggingIn) return '/map';
    if (state.matchedLocation == '/admin/quests/new' &&
        !authViewModel.canCreateQuests) {
      return '/quests';
    }
    return null;
  },
  routes: [
    // Sur le web, le retour d'OAuth ou d'un email arrive sur la racine de l'app.
    GoRoute(path: '/', redirect: (context, state) => '/map'),
    GoRoute(
      path: '/analytics-consent',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const AnalyticsConsentScreen(),
    ),
    GoRoute(
      path: '/auth/login',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/auth/register',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/auth/forgot-password',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/auth/reset-password',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(
      path: termsOfUseLocation,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const TermsOfUseScreen(),
    ),
    GoRoute(
      path: legalNoticeLocation,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const LegalNoticeScreen(),
    ),

    // ===== MAIN APP ROUTES =====
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          RootTabsScreen(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/quests',
              builder: (context, state) => const QuestListScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/map',
              builder: (context, state) => const MapScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),

    // ===== DETAIL ROUTES =====
    GoRoute(
      path: '/admin/quests/new',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const AddQuestScreen(),
    ),
    GoRoute(
      path: '/permissions',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PermissionOnboardingScreen(),
    ),
    GoRoute(
      path: '/quest/:questId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          QuestDetailScreen(questId: state.pathParameters['questId']!),
    ),
    GoRoute(
      path: '/trip/:tripId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          TripDetailScreen(tripId: state.pathParameters['tripId']!),
    ),
  ],
);
