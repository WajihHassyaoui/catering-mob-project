import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/user_model.dart';

class ProfileRepository {
  final ApiClient _api;
  ProfileRepository(this._api);

  Future<UserModel> getMe() async {
    try {
      final res = await _api.get(ApiEndpoints.usersMe);
      return UserModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
    List<String>? dietaryPreferences,
    List<String>? allergyTags,
  }) async {
    try {
      final res = await _api.patch(ApiEndpoints.usersMe, data: {
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (dietaryPreferences != null) 'dietary_preferences': dietaryPreferences,
        if (allergyTags != null) 'allergy_tags': allergyTags,
      });
      return UserModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  // ── Addresses ────────────────────────────────────────────────────────────

  Future<List<AddressModel>> listAddresses() async {
    try {
      final res = await _api.get(ApiEndpoints.addresses);
      return unwrapList(res.data).map(AddressModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<AddressModel> createAddress(AddressModel address) async {
    try {
      final res = await _api.post(ApiEndpoints.addresses, data: _addressBody(address));
      return AddressModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<AddressModel> updateAddress(AddressModel address) async {
    try {
      final res = await _api.patch(
        ApiEndpoints.addressById(address.id),
        data: _addressBody(address),
      );
      return AddressModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<AddressModel> setDefault(String id) async {
    try {
      final res = await _api.patch(ApiEndpoints.setDefaultAddress(id));
      return AddressModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> deleteAddress(String id) async {
    try {
      await _api.delete(ApiEndpoints.addressById(id));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Map<String, dynamic> _addressBody(AddressModel a) => {
        'label': a.label,
        'street': a.street,
        'city': a.city,
        'state': a.state,
        'zip': a.zip,
        'country': a.country,
        'is_default': a.isDefault,
        if (a.latitude != null) 'latitude': a.latitude,
        if (a.longitude != null) 'longitude': a.longitude,
      };
}
