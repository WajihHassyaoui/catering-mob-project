import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/group_order_model.dart';

class CompanyGroupOrdersRepository {
  final ApiClient _api;
  CompanyGroupOrdersRepository(this._api);

  Future<List<GroupOrder>> list() async {
    try {
      final res = await _api.get(ApiEndpoints.companyGroupOrders);
      return unwrapList(res.data).map(GroupOrder.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<GroupOrder> getById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.companyGroupOrderById(id));
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<GroupOrder> create({
    required String name,
    required String deliveryAddress,
    required DateTime deliveryDate,
    required String deliveryTime,
    required DateTime orderDeadline,
    int? maxParticipants,
    String? menuPackageName,
    double? budgetPerPerson,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.companyGroupOrders, data: {
        'name': name,
        'delivery_address': deliveryAddress,
        'delivery_date': deliveryDate.toUtc().toIso8601String(),
        'delivery_time': deliveryTime,
        'order_deadline': orderDeadline.toUtc().toIso8601String(),
        if (maxParticipants != null) 'max_participants': maxParticipants,
        if (menuPackageName != null) 'menu_package_name': menuPackageName,
        if (budgetPerPerson != null) 'budget_per_person': budgetPerPerson,
      });
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  /// Close a group order for further submissions.
  Future<GroupOrder> close(String id) async {
    try {
      final res = await _api.patch(ApiEndpoints.closeGroupOrder(id));
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
