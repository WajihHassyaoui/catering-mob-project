import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../shared/models/user_model.dart';

/// Talks to the real backend auth endpoints. Tokens + user role/id are persisted
/// in secure storage; the API contract returns `access_token`, `refresh_token`
/// and `user` at the top level of the response (no envelope).
class AuthRepository {
  final ApiClient _api;
  final SecureStorage _storage;

  AuthRepository(this._api, this._storage);

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.post(
        ApiEndpoints.login,
        data: {'email': email.trim(), 'password': password},
      );
      return _persistAuth(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<UserModel> registerClient({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? inviteCode,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.registerClient, data: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'phone': phone,
        'password': password,
        if (inviteCode != null && inviteCode.trim().isNotEmpty)
          'invite_code': inviteCode.trim(),
      });
      return _persistAuth(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<UserModel> registerCompany({
    required String companyName,
    required String adminFullName,
    required String email,
    required String phone,
    required String industry,
    required String size,
    required String password,
    String? website,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.registerCompany, data: {
        'company_name': companyName.trim(),
        'admin_full_name': adminFullName.trim(),
        'email': email.trim(),
        'phone': phone,
        'industry': industry,
        'size': size,
        'password': password,
        if (website != null && website.trim().isNotEmpty)
          'website': website.trim(),
      });
      return _persistAuth(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _api.post(ApiEndpoints.forgotPassword, data: {'email': email.trim()});
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> logout() async {
    try {
      final refresh = await _storage.getRefreshToken();
      await _api.post(ApiEndpoints.logout, data: {'refresh_token': refresh});
    } catch (_) {
      // Best-effort server-side revoke; clear local state regardless.
    } finally {
      await _storage.clearAll();
    }
  }

  /// Restores the session on app start. Returns null when there's no valid token.
  Future<UserModel?> getCurrentUser() async {
    final token = await _storage.getToken();
    if (token == null) return null;
    try {
      final res = await _api.get(ApiEndpoints.me);
      return UserModel.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _storage.clearAll();
        return null;
      }
      throw AppException.fromDioError(e);
    }
  }

  /// The authenticated company's status (`pending|approved|rejected|suspended`),
  /// used to gate access to company features. Null for non-company users.
  Future<String?> fetchCompanyStatus() async {
    try {
      final res = await _api.get(ApiEndpoints.companyProfile);
      final data = res.data as Map<String, dynamic>;
      return data['status'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<UserModel> _persistAuth(Map<String, dynamic> data) async {
    final token = data['access_token'] as String;
    final refresh = data['refresh_token'] as String?;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    await _storage.saveToken(token);
    if (refresh != null) await _storage.saveRefreshToken(refresh);
    await _storage.saveUserRole(user.role);
    await _storage.saveUserId(user.id);
    return user;
  }
}
