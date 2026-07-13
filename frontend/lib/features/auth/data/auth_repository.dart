import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/core/config/env_config.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/local_jwt_service.dart';
import 'package:zimstay_finder/data/local/local_database.dart';
import 'package:zimstay_finder/data/remote/auth_api_service.dart';
import 'package:zimstay_finder/data/remote/rest_sync_service.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

class AuthRepository {
  AuthRepository(this._db, this._api, this._sync);

  final LocalDatabase _db;
  final AuthApiService _api;
  final RestSyncService _sync;

  Future<UserModel?> getCurrentUser() async {
    _ensurePostgresConfigured();

    final cached = await _db.getSessionUser();
    if (cached == null || !LocalJwtService.isValid(cached.token)) {
      await _db.clearSession();
      return null;
    }

    try {
      final user = await _api.fetchMe(cached.token);
      await _persistSession(user);
      return user;
    } catch (_) {
      await _db.clearSession();
      return null;
    }
  }

  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String location,
    required UserRole role,
  }) async {
    _ensurePostgresConfigured();
    final user = await _api.register(
      name: name,
      email: email,
      password: password,
      phone: phone,
      location: location,
      role: role,
    );
    await _persistSession(user);
    // Fire-and-forget: never let a slow/unreachable sync block login.
    unawaited(_syncPropertyData());
    return user;
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    _ensurePostgresConfigured();
    final user = await _api.login(
      email: email,
      password: password,
      expectedRole: expectedRole,
    );
    await _persistSession(user);
    // Fire-and-forget: never let a slow/unreachable sync block login.
    unawaited(_syncPropertyData());
    return user;
  }

  Future<void> signOut() async {
    await _db.clearSession();
  }

  Future<UserModel> updateProfile({
    String? name,
    String? phone,
    String? location,
  }) async {
    _ensurePostgresConfigured();
    final current = await _db.getSessionUser();
    if (current == null || current.token.isEmpty) {
      throw Exception('Not signed in');
    }

    final updated = await _api.updateProfile(
      token: current.token,
      name: name,
      phone: phone,
      location: location,
    );
    await _persistSession(updated);

    // Keep listing cards in sync when the owner renames their account.
    if (name != null && name.trim().isNotEmpty && name.trim() != current.name) {
      final listings = await _db.getAllListings();
      for (final listing in listings.where((l) => l.ownerId == updated.id)) {
        await _db.upsertListing(listing.copyWith(ownerName: updated.name));
        try {
          await _sync.pushListing(
            listing.copyWith(ownerName: updated.name),
            isUpdate: true,
          );
        } catch (_) {}
      }
    }

    return updated;
  }

  void _ensurePostgresConfigured() {
    if (!EnvConfig.hasRestApi) {
      throw Exception(
        'PostgreSQL backend required. Set REST_API_URL in .env and start the server.',
      );
    }
  }

  Future<void> _persistSession(UserModel user) async {
    await _db.clearSession();
    await _db.clearLocalUsers();
    await _db.upsertUser(user);
  }

  Future<void> _syncPropertyData() async {
    try {
      await _sync.pullAll();
    } catch (_) {
      // Login succeeded; listings can be refreshed from Cloud Sync.
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    LocalDatabase.instance,
    ref.watch(authApiServiceProvider),
    RestSyncService(),
  ),
);

final authStateProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>(
  (ref) => AuthNotifier(ref.watch(authRepositoryProvider)),
);

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  AuthNotifier(this._repo) : super(const AsyncValue.loading()) {
    _load();
  }

  final AuthRepository _repo;

  Future<void> _load() async {
    state = const AsyncValue.loading();
    try {
      if (!EnvConfig.hasRestApi) {
        state = const AsyncValue.data(null);
        return;
      }
      final user = await _repo.getCurrentUser();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    // Do NOT set AsyncValue.loading() here. app.dart replaces the entire
    // router with AuthSplashScreen whenever auth is loading, which made
    // tenant (and owner) logins feel stuck on "Checking your session…".
    // The login screen already shows its own button spinner.
    try {
      final user = await _repo.signIn(
        email: email,
        password: password,
        expectedRole: expectedRole,
      );
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String location,
    required UserRole role,
  }) async {
    // Same as signIn — keep the form visible; only flip to data/error.
    try {
      final user = await _repo.signUp(
        name: name,
        email: email,
        password: password,
        phone: phone,
        location: location,
        role: role,
      );
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncValue.data(null);
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? location,
  }) async {
    // Keep the current session on failure — never flip auth to error mid-edit
    // (that tears down the shell and triggers InheritedWidget dispose crashes).
    final user = await _repo.updateProfile(
      name: name,
      phone: phone,
      location: location,
    );
    state = AsyncValue.data(user);
  }
}
