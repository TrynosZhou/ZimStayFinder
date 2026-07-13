import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/features/auth/data/auth_repository.dart';
import 'package:zimstay_finder/features/auth/presentation/login_screen.dart';
import 'package:zimstay_finder/features/auth/presentation/signup_screen.dart';
import 'package:zimstay_finder/features/listings/presentation/listing_detail_screen.dart';
import 'package:zimstay_finder/features/profile/presentation/about_screen.dart';
import 'package:zimstay_finder/features/profile/presentation/main_shell.dart';

class AppRouter {
  AppRouter._();

  static const login = '/login';
  static const signup = '/signup';
  static const home = '/';
  static const listingDetail = '/listing/:id';
  static const about = '/about';
}

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);

  return GoRouter(
    initialLocation: AppRouter.login,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      if (auth.isLoading) return null;

      final user = auth.valueOrNull;
      final path = state.matchedLocation;
      final isAuthRoute =
          path == AppRouter.login || path == AppRouter.signup;
      final isPublicAbout = path == AppRouter.about;

      if (user == null) {
        if (isAuthRoute || isPublicAbout) return null;
        return AppRouter.login;
      }

      if (isAuthRoute) return AppRouter.home;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRouter.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRouter.signup,
        builder: (_, __) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRouter.home,
        builder: (_, __) => const MainShell(),
      ),
      GoRoute(
        path: '/listing/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListingDetailScreen(listingId: id);
        },
      ),
      GoRoute(
        path: AppRouter.about,
        builder: (_, __) => const AboutScreen(),
      ),
    ],
  );
});
