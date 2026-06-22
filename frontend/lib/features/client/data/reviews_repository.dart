import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/review_model.dart';

class ReviewsRepository {
  final ApiClient _api;
  ReviewsRepository(this._api);

  Future<List<ReviewModel>> myReviews() async {
    try {
      final res = await _api.get(ApiEndpoints.myReviews);
      return unwrapList(res.data).map(ReviewModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<ReviewModel>> forMeal(String mealId) async {
    try {
      final res = await _api.get(ApiEndpoints.mealReviews(mealId));
      return unwrapList(res.data).map(ReviewModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<ReviewModel> create({
    required String mealId,
    required int rating,
    required String comment,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.reviews, data: {
        'meal_id': mealId,
        'rating': rating,
        'comment': comment,
      });
      return ReviewModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<ReviewModel> update(String id, {int? rating, String? comment}) async {
    try {
      final res = await _api.patch(ApiEndpoints.reviewById(id), data: {
        if (rating != null) 'rating': rating,
        if (comment != null) 'comment': comment,
      });
      return ReviewModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _api.delete(ApiEndpoints.reviewById(id));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
