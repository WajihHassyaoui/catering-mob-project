import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/invoice_model.dart';

class NotificationsRepository {
  final ApiClient _api;
  NotificationsRepository(this._api);

  Future<List<NotificationModel>> list() async {
    try {
      final res = await _api.get(ApiEndpoints.notifications);
      return unwrapList(res.data).map(NotificationModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> markRead(String id) async {
    try {
      await _api.patch(ApiEndpoints.markNotificationRead(id));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _api.patch(ApiEndpoints.markAllNotificationsRead);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
