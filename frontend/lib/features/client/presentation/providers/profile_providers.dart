import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/providers.dart';
import '../../../../shared/models/user_model.dart';
import '../../../../shared/models/meal_model.dart';
import '../../../../shared/models/review_model.dart';
import '../../../../shared/models/order_model.dart';
import '../../data/favorites_repository.dart';
import '../../data/profile_repository.dart';
import '../../data/reviews_repository.dart';
import 'client_providers.dart';

// ── Repositories ─────────────────────────────────────────────────────────────

final profileRepositoryProvider =
    Provider((ref) => ProfileRepository(ref.watch(apiClientProvider)));
final favoritesRepositoryProvider =
    Provider((ref) => FavoritesRepository(ref.watch(apiClientProvider)));
final reviewsRepositoryProvider =
    Provider((ref) => ReviewsRepository(ref.watch(apiClientProvider)));

// ── Dietary Preferences ───────────────────────────────────────────────────────

class DietaryPreferencesNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final user = await ref.watch(profileRepositoryProvider).getMe();
    return user.dietaryPreferences;
  }

  Future<void> updatePreferences(List<String> preferences) async {
    state = AsyncData(preferences);
    final updated = await ref
        .read(profileRepositoryProvider)
        .updateProfile(dietaryPreferences: preferences);
    state = AsyncData(updated.dietaryPreferences);
  }
}

final dietaryPreferencesProvider =
    AsyncNotifierProvider<DietaryPreferencesNotifier, List<String>>(
        DietaryPreferencesNotifier.new);

// ── Addresses ─────────────────────────────────────────────────────────────────

class AddressesNotifier extends AsyncNotifier<List<AddressModel>> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  Future<List<AddressModel>> build() => _repo.listAddresses();

  Future<void> addAddress(AddressModel address) async {
    await _repo.createAddress(address);
    ref.invalidateSelf();
    await future;
  }

  Future<void> updateAddress(AddressModel address) async {
    await _repo.updateAddress(address);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deleteAddress(String id) async {
    await _repo.deleteAddress(id);
    ref.invalidateSelf();
    await future;
  }

  Future<void> setDefaultAddress(String id) async {
    await _repo.setDefault(id);
    ref.invalidateSelf();
    await future;
  }
}

final addressesProvider =
    AsyncNotifierProvider<AddressesNotifier, List<AddressModel>>(
        AddressesNotifier.new);

// ── Favorites ─────────────────────────────────────────────────────────────────

class FavoritesNotifier extends AsyncNotifier<List<MealModel>> {
  FavoritesRepository get _repo => ref.read(favoritesRepositoryProvider);

  @override
  Future<List<MealModel>> build() => _repo.list();

  bool isFavorite(String mealId) =>
      state.valueOrNull?.any((m) => m.id == mealId) ?? false;

  Future<void> toggleFavorite(MealModel meal) async {
    final current = state.valueOrNull ?? const [];
    final exists = current.any((m) => m.id == meal.id);

    // Optimistic update.
    state = AsyncData(exists
        ? current.where((m) => m.id != meal.id).toList()
        : [...current, meal]);
    try {
      if (exists) {
        await _repo.remove(meal.id);
      } else {
        await _repo.add(meal.id);
      }
    } catch (_) {
      state = AsyncData(current); // revert
      rethrow;
    }
  }

  Future<void> removeFavorite(String mealId) async {
    final current = state.valueOrNull ?? const [];
    state = AsyncData(current.where((m) => m.id != mealId).toList());
    try {
      await _repo.remove(mealId);
    } catch (_) {
      state = AsyncData(current);
      rethrow;
    }
  }
}

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<MealModel>>(
        FavoritesNotifier.new);

// ── Reviews ───────────────────────────────────────────────────────────────────

class ReviewsNotifier extends AsyncNotifier<List<ReviewModel>> {
  ReviewsRepository get _repo => ref.read(reviewsRepositoryProvider);

  @override
  Future<List<ReviewModel>> build() => _repo.myReviews();

  Future<void> addReview({
    required String mealId,
    required int rating,
    required String comment,
  }) async {
    await _repo.create(mealId: mealId, rating: rating, comment: comment);
    ref.invalidateSelf();
    await future;
  }

  Future<void> updateReview(String id, {int? rating, String? comment}) async {
    await _repo.update(id, rating: rating, comment: comment);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deleteReview(String id) async {
    await _repo.delete(id);
    ref.invalidateSelf();
    await future;
  }
}

final reviewsProvider =
    AsyncNotifierProvider<ReviewsNotifier, List<ReviewModel>>(
        ReviewsNotifier.new);

// ── Address copyWith helper ─────────────────────────────────────────────────────

extension AddressModelCopy on AddressModel {
  AddressModel copyWith({
    String? id,
    String? label,
    String? street,
    String? city,
    String? state,
    String? zip,
    String? country,
    bool? isDefault,
    double? latitude,
    double? longitude,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      street: street ?? this.street,
      city: city ?? this.city,
      state: state ?? this.state,
      zip: zip ?? this.zip,
      country: country ?? this.country,
      isDefault: isDefault ?? this.isDefault,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}

// ── Cart Checkout Helper ────────────────────────────────────────────────────────

Future<void> placeCartOrder(
  WidgetRef ref,
  BuildContext context,
  List<CartItem> cartItems,
) async {
  if (cartItems.isEmpty) return;

  final addresses = ref.read(addressesProvider).valueOrNull ?? const [];
  AddressModel? defaultAddr;
  for (final a in addresses) {
    if (a.isDefault) {
      defaultAddr = a;
      break;
    }
  }
  defaultAddr ??= addresses.isNotEmpty ? addresses.first : null;

  try {
    await ref.read(ordersRepositoryProvider).create(
          items: cartItems,
          addressId: defaultAddr?.id,
          deliveryAddress: defaultAddr?.fullAddress ?? 'Office delivery',
          deliveryDate: DateTime.now().add(const Duration(days: 1)),
          deliveryTime: '12:30 PM',
          paymentMethod: 'invoice',
        );

    ref.read(cartProvider.notifier).clear();
    ref.invalidate(myOrdersProvider);
    ref.read(clientNavIndexProvider.notifier).state = 3;

    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Order placed successfully!'),
          backgroundColor: AppColors.oliveGreen,
          action: SnackBarAction(
            label: 'VIEW',
            textColor: Colors.white,
            onPressed: () =>
                ref.read(clientNavIndexProvider.notifier).state = 3,
          ),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not place order: $e'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }
}
