import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/providers.dart';
import '../../../../shared/models/catering_request_model.dart';
import '../../../../shared/models/company_model.dart';
import '../../../../shared/models/meal_model.dart';
import '../../../../shared/models/order_model.dart';
import '../../data/admin_repository.dart';

final adminRepositoryProvider =
    Provider((ref) => AdminRepository(ref.watch(apiClientProvider)));

final adminDashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
    (ref) => ref.watch(adminRepositoryProvider).dashboard());

final adminCompaniesProvider = FutureProvider.autoDispose<List<CompanyModel>>(
    (ref) => ref.watch(adminRepositoryProvider).companies());

final adminMealsProvider = FutureProvider.autoDispose<List<MealModel>>(
    (ref) => ref.watch(adminRepositoryProvider).meals());

final adminOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>(
    (ref) => ref.watch(adminRepositoryProvider).orders());

final adminCateringProvider =
    FutureProvider.autoDispose<List<CateringRequest>>(
        (ref) => ref.watch(adminRepositoryProvider).cateringRequests());
