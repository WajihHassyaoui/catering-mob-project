import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/providers.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/auth_repository.dart';

// ── Providers ────────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
  );
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

// ── State ────────────────────────────────────────────────────────────────────

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;

  /// For company users only: `pending | approved | rejected | suspended`.
  final String? companyStatus;
  final String? error;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.companyStatus,
    this.error,
  });

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  bool get isCompany => user?.role == AppConstants.roleCompany;
  bool get isApprovedCompany =>
      isCompany && companyStatus == AppConstants.companyApproved;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? companyStatus,
    String? error,
  }) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        companyStatus: companyStatus ?? this.companyStatus,
        error: error ?? this.error,
      );
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState()) {
    _checkSession();
  }

  /// Builds the authenticated state, resolving company status for company users.
  Future<AuthState> _authenticated(UserModel user) async {
    String? companyStatus;
    if (user.role == AppConstants.roleCompany) {
      companyStatus = await _repo.fetchCompanyStatus();
    }
    return AuthState(
      status: AuthStatus.authenticated,
      user: user,
      companyStatus: companyStatus,
    );
  }

  Future<void> _checkSession() async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final user = await _repo.getCurrentUser();
      if (user != null) {
        state = await _authenticated(user);
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final user = await _repo.login(email: email, password: password);
      state = await _authenticated(user);
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: _message(e));
    }
  }

  Future<UserModel?> registerClient({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? inviteCode,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final user = await _repo.registerClient(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        inviteCode: inviteCode,
      );
      state = await _authenticated(user);
      return user;
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: _message(e));
      return null;
    }
  }

  Future<UserModel?> registerCompany({
    required String companyName,
    required String adminFullName,
    required String email,
    required String phone,
    required String industry,
    required String size,
    required String password,
    String? website,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final user = await _repo.registerCompany(
        companyName: companyName,
        adminFullName: adminFullName,
        email: email,
        phone: phone,
        industry: industry,
        size: size,
        password: password,
        website: website,
      );
      // The backend authenticates the company admin immediately; the company is
      // PENDING until a platform admin approves it (router sends them to the
      // pending-approval screen).
      state = await _authenticated(user);
      return user;
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: _message(e));
      return null;
    }
  }

  Future<void> forgotPassword(String email) async {
    await _repo.forgotPassword(email);
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(status: AuthStatus.unauthenticated, error: null);
    }
  }

  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');
}
