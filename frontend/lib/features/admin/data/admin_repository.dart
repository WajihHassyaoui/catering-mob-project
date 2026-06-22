import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/catering_request_model.dart';
import '../../../shared/models/company_model.dart';
import '../../../shared/models/meal_model.dart';
import '../../../shared/models/order_model.dart';

/// Platform-admin scoped data + actions.
class AdminRepository {
  final ApiClient _api;
  AdminRepository(this._api);

  Future<Map<String, dynamic>> dashboard() async {
    try {
      final res = await _api.get(ApiEndpoints.adminDashboard);
      return asMap(res.data);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  // ── Companies ───────────────────────────────────────────────────────────────

  Future<List<CompanyModel>> companies({String? status}) async {
    try {
      final res = await _api.get(ApiEndpoints.adminCompanies, queryParameters: {
        if (status != null) 'status': status,
        'limit': 100,
      });
      return unwrapList(res.data).map(CompanyModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CompanyModel> approveCompany(String id) async {
    try {
      final res = await _api.patch(ApiEndpoints.approveCompany(id));
      return CompanyModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CompanyModel> rejectCompany(String id, {String? reason}) async {
    try {
      final res = await _api.patch(ApiEndpoints.rejectCompany(id),
          data: {if (reason != null) 'reason': reason});
      return CompanyModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CompanyModel> suspendCompany(String id, {String? reason}) async {
    try {
      final res = await _api.patch(ApiEndpoints.suspendCompany(id),
          data: {if (reason != null) 'reason': reason});
      return CompanyModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  // ── Meals ─────────────────────────────────────────────────────────────────

  Future<List<MealModel>> meals() async {
    try {
      final res = await _api.get(ApiEndpoints.adminMeals, queryParameters: {'limit': 100});
      return unwrapList(res.data).map(MealModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<MealModel> createMeal({
    required String name,
    required String description,
    required double price,
    required String categoryId,
    String? imageUrl,
    int? calories,
    int? preparationTimeMinutes,
    bool? isAvailable,
    bool? isFeatured,
    List<String>? dietaryTags,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.adminMeals, data: {
        'name': name,
        'description': description,
        'price': price,
        'category_id': categoryId,
        // base64 data URLs exceed the backend's URL length cap; only send real URLs.
        if (imageUrl != null && imageUrl.startsWith('http')) 'image_url': imageUrl,
        if (calories != null) 'calories': calories,
        if (preparationTimeMinutes != null)
          'preparation_time_minutes': preparationTimeMinutes,
        if (isAvailable != null) 'is_available': isAvailable,
        if (isFeatured != null) 'is_featured': isFeatured,
        if (dietaryTags != null) 'dietary_tags': dietaryTags,
      });
      return MealModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<MealModel> updateMeal(
    String id, {
    String? name,
    String? description,
    double? price,
    String? categoryId,
    String? imageUrl,
    int? calories,
    int? preparationTimeMinutes,
    bool? isAvailable,
    bool? isFeatured,
    List<String>? dietaryTags,
  }) async {
    try {
      final res = await _api.patch(ApiEndpoints.adminMealById(id), data: {
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (price != null) 'price': price,
        if (categoryId != null) 'category_id': categoryId,
        if (imageUrl != null && imageUrl.startsWith('http')) 'image_url': imageUrl,
        if (calories != null) 'calories': calories,
        if (preparationTimeMinutes != null)
          'preparation_time_minutes': preparationTimeMinutes,
        if (isAvailable != null) 'is_available': isAvailable,
        if (isFeatured != null) 'is_featured': isFeatured,
        if (dietaryTags != null) 'dietary_tags': dietaryTags,
      });
      return MealModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  // ── Orders ──────────────────────────────────────────────────────────────────

  Future<List<OrderModel>> orders() async {
    try {
      final res = await _api.get(ApiEndpoints.adminOrders, queryParameters: {'limit': 100});
      return unwrapList(res.data).map(OrderModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<OrderModel> updateOrderStatus(String id, String status) async {
    try {
      final res =
          await _api.patch(ApiEndpoints.updateOrderStatus(id), data: {'status': status});
      return OrderModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  // ── Catering ────────────────────────────────────────────────────────────────

  Future<List<CateringRequest>> cateringRequests() async {
    try {
      final res = await _api.get(ApiEndpoints.adminCateringRequests,
          queryParameters: {'limit': 100});
      return unwrapList(res.data).map(CateringRequest.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> quoteCatering(String id,
      {required double amount, String? notes}) async {
    try {
      await _api.post(ApiEndpoints.quoteCateringRequest(id), data: {
        'amount': amount,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
