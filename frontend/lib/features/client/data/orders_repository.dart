import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/order_model.dart';

class OrdersRepository {
  final ApiClient _api;
  OrdersRepository(this._api);

  Future<List<OrderModel>> myOrders() async {
    try {
      final res = await _api.get(ApiEndpoints.myOrders);
      return unwrapList(res.data).map(OrderModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<OrderModel> getById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.orderById(id));
      return OrderModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<OrderModel> create({
    required List<CartItem> items,
    String? addressId,
    String? deliveryAddress,
    required DateTime deliveryDate,
    String? deliveryTime,
    String paymentMethod = 'invoice',
    String? notes,
  }) async {
    try {
      final res = await _api.post(ApiEndpoints.createOrder, data: {
        'items': items
            .map((c) => {
                  'meal_id': c.mealId,
                  'quantity': c.quantity,
                  if (c.notes != null && c.notes!.isNotEmpty) 'notes': c.notes,
                })
            .toList(),
        if (addressId != null) 'address_id': addressId,
        if (deliveryAddress != null) 'delivery_address': deliveryAddress,
        'delivery_date': deliveryDate.toIso8601String(),
        if (deliveryTime != null) 'delivery_time': deliveryTime,
        'payment_method': paymentMethod,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
      return OrderModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<OrderModel> cancel(String id) async {
    try {
      final res = await _api.post(ApiEndpoints.cancelOrder(id));
      return OrderModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
