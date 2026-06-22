import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/meal_model.dart';

class MealsRepository {
  final ApiClient _api;
  MealsRepository(this._api);

  Future<List<MealModel>> list({
    String? search,
    String? categoryId,
    bool? featured,
    String? sortBy,
    String? sortOrder,
    int? limit,
  }) async {
    try {
      final res = await _api.get(ApiEndpoints.meals, queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'categoryId': categoryId,
        if (featured == true) 'featured': 'true',
        if (sortBy != null) 'sortBy': sortBy,
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (limit != null) 'limit': limit,
      });
      return unwrapList(res.data).map(MealModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<MealModel>> featured() => list(featured: true, limit: 10);

  Future<MealModel> getById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.mealById(id));
      return MealModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<MealCategory>> categories() async {
    try {
      final res = await _api.get(ApiEndpoints.mealCategories);
      return unwrapList(res.data).map(MealCategory.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
