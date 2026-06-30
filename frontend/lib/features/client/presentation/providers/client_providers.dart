import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/providers.dart';
import '../../../../shared/models/catering_request_model.dart';
import '../../../../shared/models/group_order_model.dart';
import '../../../../shared/models/invoice_model.dart';
import '../../../../shared/models/meal_model.dart';
import '../../../../shared/models/order_model.dart';
import '../../data/catering_repository.dart';
import '../../data/group_orders_repository.dart';
import '../../data/meal_prep_repository.dart';
import '../../data/meals_repository.dart';
import '../../data/notifications_repository.dart';
import '../../data/orders_repository.dart';

final clientNavIndexProvider = StateProvider<int>((ref) => 0);
final activeGroupOrderProvider = StateProvider<GroupOrder?>((ref) => null);

// ── Repositories ─────────────────────────────────────────────────────────────

final mealsRepositoryProvider =
    Provider((ref) => MealsRepository(ref.watch(apiClientProvider)));
final ordersRepositoryProvider =
    Provider((ref) => OrdersRepository(ref.watch(apiClientProvider)));
final groupOrdersRepositoryProvider =
    Provider((ref) => GroupOrdersRepository(ref.watch(apiClientProvider)));
final cateringRepositoryProvider =
    Provider((ref) => CateringRepository(ref.watch(apiClientProvider)));
final notificationsRepositoryProvider =
    Provider((ref) => NotificationsRepository(ref.watch(apiClientProvider)));
final mealPrepRepositoryProvider =
    Provider((ref) => MealPrepRepository(ref.watch(apiClientProvider)));

// ── Data providers (backend-driven) ──────────────────────────────────────────

final featuredMealsProvider = FutureProvider.autoDispose<List<MealModel>>(
    (ref) => ref.watch(mealsRepositoryProvider).featured());

final allMealsProvider = FutureProvider.autoDispose<List<MealModel>>(
    (ref) => ref.watch(mealsRepositoryProvider).list());

final mealCategoriesProvider = FutureProvider.autoDispose<List<MealCategory>>(
    (ref) => ref.watch(mealsRepositoryProvider).categories());

final mealByIdProvider = FutureProvider.autoDispose.family<MealModel, String>(
    (ref, id) => ref.watch(mealsRepositoryProvider).getById(id));

final myOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>(
    (ref) => ref.watch(ordersRepositoryProvider).myOrders());

final orderByIdProvider = FutureProvider.autoDispose.family<OrderModel, String>(
    (ref, id) => ref.watch(ordersRepositoryProvider).getById(id));

final myGroupOrdersProvider = FutureProvider.autoDispose<List<GroupOrder>>(
    (ref) => ref.watch(groupOrdersRepositoryProvider).myGroupOrders());

final notificationsProvider =
    FutureProvider.autoDispose<List<NotificationModel>>(
        (ref) => ref.watch(notificationsRepositoryProvider).list());

final myMealPrepProvider = FutureProvider.autoDispose<List<MealPrepPlan>>(
    (ref) => ref.watch(mealPrepRepositoryProvider).myPlans());

final mealPrepPackagesProvider = FutureProvider.autoDispose<List<MealPrepPackage>>(
    (ref) => ref.watch(mealPrepRepositoryProvider).packages());

final cateringPackagesProvider =
    FutureProvider.autoDispose<List<CateringPackage>>(
        (ref) => ref.watch(cateringRepositoryProvider).packages());

final myCateringRequestsProvider =
    FutureProvider.autoDispose<List<CateringRequest>>(
        (ref) => ref.watch(cateringRepositoryProvider).myRequests());

// ── Cart Provider ──────────────────────────────────────────────────────────────

class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  /// Add a meal to the cart. If it already exists, increment quantity.
  void addItem(CartItem item) {
    final idx = state.indexWhere((c) => c.mealId == item.mealId);
    if (idx != -1) {
      final updated = List<CartItem>.from(state);
      updated[idx] = updated[idx].copyWith(quantity: updated[idx].quantity + 1);
      state = updated;
    } else {
      state = [...state, item];
    }
  }

  /// Remove a meal entirely from the cart.
  void removeItem(String mealId) {
    state = state.where((c) => c.mealId != mealId).toList();
  }

  /// Increase the quantity of a cart item by 1.
  void increment(String mealId) {
    state = state.map((c) {
      if (c.mealId == mealId) return c.copyWith(quantity: c.quantity + 1);
      return c;
    }).toList();
  }

  /// Decrease the quantity of a cart item by 1, removing it if it reaches 0.
  void decrement(String mealId) {
    final item = state.firstWhere((c) => c.mealId == mealId);
    if (item.quantity <= 1) {
      removeItem(mealId);
    } else {
      state = state.map((c) {
        if (c.mealId == mealId) return c.copyWith(quantity: c.quantity - 1);
        return c;
      }).toList();
    }
  }

  /// Empty the cart (called after a successful checkout).
  void clear() => state = [];

  /// Total number of individual items across all cart entries.
  int get totalItems => state.fold(0, (sum, c) => sum + c.quantity);

  /// Grand total price.
  double get subtotal => state.fold(0.0, (sum, c) => sum + c.subtotal);
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>(
  (ref) => CartNotifier(),
);
