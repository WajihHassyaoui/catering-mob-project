import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/catering_request_model.dart';
import '../../../shared/models/meal_model.dart';

class CateringRepository {
  final ApiClient _api;
  CateringRepository(this._api);

  Future<List<CateringPackage>> packages() async {
    try {
      final res = await _api.get(ApiEndpoints.cateringPackages);
      return unwrapList(res.data).map(CateringPackage.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<CateringRequest>> myRequests() async {
    try {
      final res = await _api.get(ApiEndpoints.myCateringRequests);
      return unwrapList(res.data).map(CateringRequest.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> getById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.cateringRequestById(id));
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> create({
    required String contactPerson,
    required String workEmail,
    required String phone,
    required String eventType,
    required DateTime eventDate,
    required String eventTime,
    required String eventLocation,
    required int numberOfGuests,
    String? packageId,
    List<String> dietaryRestrictions = const [],
    required String serviceType,
    required String budgetRange,
    String? specialRequests,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.createCateringRequest, data: {
        'contact_person': contactPerson,
        'work_email': workEmail,
        'phone': phone,
        'event_type': eventType,
        'event_date': eventDate.toIso8601String(),
        'event_time': eventTime,
        'event_location': eventLocation,
        'number_of_guests': numberOfGuests,
        if (packageId != null) 'package_id': packageId,
        'dietary_restrictions': dietaryRestrictions,
        'service_type': serviceType,
        'budget_range': budgetRange,
        if (specialRequests != null && specialRequests.isNotEmpty)
          'special_requests': specialRequests,
      });
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> acceptQuote(String id) async {
    try {
      final res = await _api.patch(ApiEndpoints.acceptCateringQuote(id));
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> rejectQuote(String id) async {
    try {
      final res = await _api.patch(ApiEndpoints.rejectCateringQuote(id));
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> join(String joinCode) async {
    try {
      final res = await _api.post(
        ApiEndpoints.joinCateringRequest,
        data: {'join_code': joinCode.trim().toUpperCase()},
      );
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
