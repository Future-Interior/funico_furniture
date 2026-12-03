import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/product.dart';
import '../repositories/wishlist_repository.dart';

class WishlistState {
  const WishlistState({
    this.products = const [],
    this.isLoading = false,
    this.error,
  });

  final List<Product> products;
  final bool isLoading;
  final String? error;

  bool contains(String productId) =>
      products.any((product) => product.id == productId);

  WishlistState copyWith({
    List<Product>? products,
    bool? isLoading,
    String? error,
  }) {
    return WishlistState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class WishlistViewModel extends Notifier<WishlistState> {
  late final WishlistRepository _repository;

  @override
  WishlistState build() {
    _repository = ref.watch(wishlistRepositoryProvider);
    _load();
    return const WishlistState(isLoading: true);
  }

  Future<void> _load() async {
    try {
      final products = await _repository.loadWishlist();
      state = state.copyWith(products: products, isLoading: false);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load wishlist',
      );
    }
  }

  Future<void> toggle(Product product) async {
    final exists = state.contains(product.id);
    final products = exists
        ? state.products
              .where((item) => item.id != product.id)
              .toList(growable: false)
        : <Product>[...state.products, product];

    state = state.copyWith(products: products);
    await _repository.saveWishlist(products);
  }

  Future<void> remove(String productId) async {
    final products = state.products
        .where((product) => product.id != productId)
        .toList(growable: false);
    state = state.copyWith(products: products);
    await _repository.saveWishlist(products);
  }
}

final wishlistViewModelProvider =
    NotifierProvider<WishlistViewModel, WishlistState>(WishlistViewModel.new);
