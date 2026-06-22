import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/meal_model.dart';

class FavoritesRepository {
  final ApiClient _api;
  FavoritesRepository(this._api);

  Future<List<MealModel>> list() async {
    try {
      final res = await _api.get(ApiEndpoints.favorites);
      return unwrapList(res.data).map(MealModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> add(String mealId) async {
    try {
      await _api.post(ApiEndpoints.toggleFavorite(mealId));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> remove(String mealId) async {
    try {
      await _api.delete(ApiEndpoints.toggleFavorite(mealId));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
