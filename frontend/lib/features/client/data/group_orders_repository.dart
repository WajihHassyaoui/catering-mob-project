import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/group_order_model.dart';

class GroupOrdersRepository {
  final ApiClient _api;
  GroupOrdersRepository(this._api);

  Future<List<GroupOrder>> myGroupOrders() async {
    try {
      final res = await _api.get(ApiEndpoints.myGroupOrders);
      return unwrapList(res.data).map(GroupOrder.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<GroupOrder> getById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.groupOrderById(id));
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<GroupOrder> join(String joinCode, {String? department}) async {
    try {
      final res = await _api.post(ApiEndpoints.joinGroupOrder, data: {
        'join_code': joinCode.trim(),
        if (department != null && department.isNotEmpty) 'department': department,
      });
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<GroupOrder> submitItems(
    String id,
    List<GroupOrderMealSelection> selections,
  ) async {
    try {
      final res = await _api.post(ApiEndpoints.submitGroupOrderItems(id), data: {
        'items': selections
            .map((s) => {
                  'meal_id': s.mealId,
                  'quantity': s.quantity,
                  if (s.notes != null && s.notes!.isNotEmpty) 'notes': s.notes,
                })
            .toList(),
      });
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
    double? budgetPerPerson,
    bool? includeCreator,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.companyGroupOrders, data: {
        'name': name,
        'delivery_address': deliveryAddress,
        'delivery_date': deliveryDate.toUtc().toIso8601String(),
        'delivery_time': deliveryTime,
        'order_deadline': orderDeadline.toUtc().toIso8601String(),
        if (maxParticipants != null) 'max_participants': maxParticipants,
        if (budgetPerPerson != null) 'budget_per_person': budgetPerPerson,
        if (includeCreator != null) 'include_creator': includeCreator,
      });
      return GroupOrder.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
