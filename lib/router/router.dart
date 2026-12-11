import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/data.dart';
import '../features/admin/admin_shell.dart';
import '../features/auth/auth_pages.dart';
import '../features/chat/chat_pages.dart';
import '../features/client/client_setup_page.dart';
import '../features/client/client_shell.dart';
import '../features/client/checkout_page.dart';
import '../features/client/trainer_detail_page.dart';
import '../features/common/info_pages.dart';
import '../features/common/plan_detail_page.dart';
import '../features/common/settings_page.dart';
import '../features/trainer/client_detail_page.dart';
import '../features/trainer/plan_editor_page.dart';
import '../features/trainer/trainer_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomePage()),
      GoRoute(path: '/signin', builder: (_, __) => const SignInPage()),
      GoRoute(path: '/signup', builder: (_, __) => const SignUpPage()),
      GoRoute(path: '/forgot', builder: (_, __) => const ForgotPasswordPage()),
      GoRoute(path: '/verify', builder: (_, __) => const VerifyEmailPage()),
      GoRoute(path: '/setup', builder: (_, __) => const ClientSetupPage()),
      GoRoute(path: '/client', builder: (_, __) => const ClientShell()),
      GoRoute(path: '/trainer', builder: (_, __) => const TrainerShell()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminShell()),
      GoRoute(
        path: '/trainer-profile/:id',
        builder: (_, s) => TrainerDetailPage(trainerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/checkout/:id',
        builder: (_, s) => CheckoutPage(trainerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, s) => ChatPage(chatId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/plan/:id',
        builder: (_, s) => PlanDetailPage(planId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/plan-editor',
        builder: (_, s) => PlanEditorPage(args: s.extra as PlanEditorArgs),
      ),
      GoRoute(
        path: '/client-detail/:id',
        builder: (_, s) => ClientDetailPage(clientId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/trainer-edit', builder: (_, __) => const TrainerEditProfilePage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyPage()),
      GoRoute(path: '/terms', builder: (_, __) => const TermsPage()),
      GoRoute(path: '/about', builder: (_, __) => const AboutPage()),
    ],
  );
});

/// Re-runs the redirect whenever auth or the user profile changes.
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    introDone.addListener(notifyListeners);
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
    _ref.listen(currentUserProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;

  @override
  void dispose() {
    introDone.removeListener(notifyListeners);
    super.dispose();
  }

  static const _public = {'/welcome', '/signin', '/signup', '/forgot', '/onboarding'};

  String? redirect(BuildContext context, GoRouterState state) {
    final loc = state.matchedLocation;
    if (loc == '/splash' && !introDone.value) return null;
    final auth = _ref.read(authStateProvider);
    if (auth.isLoading) return loc == '/splash' ? null : '/splash';

    if (auth.valueOrNull == null) {
      if (_public.contains(loc)) return null;
      final seen = _ref.read(sharedPrefsProvider).getBool('onboarded') ?? false;
      return seen ? '/welcome' : '/onboarding';
    }

    final me = _ref.read(currentUserProvider);
    final profile = me.valueOrNull;
    if (me.isLoading || profile == null) return loc == '/splash' ? null : '/splash';

    final home = '/${profile.role.name}';
    // New accounts must confirm their email link before using the app.
    if (!profile.emailVerified) return loc == '/verify' ? null : '/verify';
    if (profile.role == UserRole.client && !profile.profileComplete) {
      return loc == '/setup' ? null : '/setup';
    }
    if (_public.contains(loc) || loc == '/splash' || loc == '/verify') return home;

    // Keep each role inside its own area.
    for (final r in UserRole.values) {
      if (r != profile.role && (loc == '/${r.name}' || loc.startsWith('/${r.name}/'))) {
        return home;
      }
    }
    return null;
  }
}
