import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/catering_request_model.dart';
import '../../../shared/models/meal_model.dart';

class MealPrepRepository {
  final ApiClient _api;
  MealPrepRepository(this._api);

  Future<List<MealPrepPlan>> myPlans() async {
    try {
      final res = await _api.get(ApiEndpoints.myMealPrep);
      return unwrapList(res.data).map(MealPrepPlan.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<MealPrepPackage>> packages() async {
    try {
      final res = await _api.get(ApiEndpoints.mealPrepPackages);
      return unwrapList(res.data).map(MealPrepPackage.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
