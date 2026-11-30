import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/cart_item.dart';
import '../../../shared/models/product.dart';
import '../repositories/cart_repository.dart';

class CartCode {
  const CartCode({required this.id, required this.name});

  final String id;
  final String name;
}

class CartState {
  static const defaultCodes = [
    CartCode(id: 'code_1', name: 'Code 1'),
    CartCode(id: 'code_2', name: 'Code 2'),
    CartCode(id: 'code_3', name: 'Code 3'),
  ];

  const CartState({
    this.items = const [],
    this.codes = defaultCodes,
    this.selectedCodeId = 'code_1',
    this.isLoading = false,
    this.error,
  });

  final List<CartItem> items;
  final List<CartCode> codes;
  final String selectedCodeId;
  final bool isLoading;
  final String? error;

  List<CartItem> get selectedCodeItems =>
      items.where((item) => item.codeId == selectedCodeId).toList();
  double get subtotal =>
      selectedCodeItems.fold(0.0, (sum, item) => sum + item.totalPrice);
  double get total => subtotal;
  int get totalItemCount =>
      selectedCodeItems.fold(0, (sum, item) => sum + item.quantity);
  int get allItemCount => items.fold(0, (sum, item) => sum + item.quantity);
  bool get isEmpty => selectedCodeItems.isEmpty;
  bool get isNotEmpty => selectedCodeItems.isNotEmpty;

  CartCode get selectedCode =>
      codes.firstWhere((code) => code.id == selectedCodeId);

  CartState copyWith({
    List<CartItem>? items,
    List<CartCode>? codes,
    String? selectedCodeId,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      codes: codes ?? this.codes,
      selectedCodeId: selectedCodeId ?? this.selectedCodeId,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class CartViewModel extends Notifier<CartState> {
  late final CartRepository _repository;
  late Future<void> _cartLoaded;
  bool _disposed = false;

  Future<void> get initialized => _cartLoaded;

  @override
  CartState build() {
    _repository = ref.watch(cartRepositoryProvider);
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    _cartLoaded = _loadCart();
    return const CartState(isLoading: true);
  }

  Future<void> _loadCart() async {
    try {
      final savedCart = await _repository.loadCart();
      final codes = {
        for (final code in CartState.defaultCodes) code.id: code,
      };
      for (final savedCode in savedCart.codes) {
        final id = savedCode['id'];
        final name = savedCode['name'];
        if (id is! String || name is! String) {
          throw const FormatException('Saved cart code is incomplete.');
        }
        codes[id] = CartCode(id: id, name: name);
      }
      for (final item in savedCart.items) {
        codes.putIfAbsent(
          item.codeId,
          () => CartCode(id: item.codeId, name: item.codeId),
        );
      }
      final restoredCodes = codes.values.toList();
      final selectedCodeId = restoredCodes.any(
        (code) => code.id == savedCart.selectedCodeId,
      )
          ? savedCart.selectedCodeId
          : restoredCodes.first.id;

      if (!_disposed) {
        state = CartState(
          items: savedCart.items,
          codes: restoredCodes,
          selectedCodeId: selectedCodeId,
          isLoading: false,
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to restore cart: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!_disposed) {
        state = CartState(isLoading: false, error: 'Could not load cart: $error');
      }
    }
  }

  Future<void> _saveState(CartState nextState) async {
    state = nextState.copyWith(isLoading: false);
    try {
      await _repository.saveCart(
        CartSnapshot(
          items: nextState.items,
          codes: nextState.codes
              .map(
                (code) => <String, dynamic>{
                  'id': code.id,
                  'name': code.name,
                },
              )
              .toList(),
          selectedCodeId: nextState.selectedCodeId,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Failed to save cart: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!_disposed) {
        state = state.copyWith(error: 'Could not save cart: $error');
      }
    }
  }

  Future<void> addToCart(
    Product product, {
    int quantity = 1,
    int? selectedColor,
    String? codeId,
  }) async {
    await _cartLoaded;
    final targetCodeId = codeId ?? state.selectedCodeId;
    if (!state.codes.any((code) => code.id == targetCodeId)) {
      throw ArgumentError.value(targetCodeId, 'codeId', 'Unknown cart code');
    }
    final colorSuffix = selectedColor != null
        ? selectedColor.toString()
        : 'default';
    final itemId = '${product.id}_${targetCodeId}_$colorSuffix';

    final cartItem = CartItem(
      id: itemId,
      product: product,
      quantity: quantity,
      codeId: targetCodeId,
      selectedColor: selectedColor,
    );

    final items = List<CartItem>.from(state.items);
    final existingIndex = items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          item.codeId == targetCodeId &&
          item.selectedColor == selectedColor,
    );
    if (existingIndex >= 0) {
      final existing = items[existingIndex];
      items[existingIndex] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      items.add(cartItem);
    }
    await _saveState(state.copyWith(items: items));
  }

  Future<void> selectCode(String codeId) async {
    await _cartLoaded;
    if (!state.codes.any((code) => code.id == codeId)) {
      throw ArgumentError.value(codeId, 'codeId', 'Unknown cart code');
    }
    await _saveState(state.copyWith(selectedCodeId: codeId));
  }

  Future<CartCode> createCode(String name) async {
    await _cartLoaded;
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Code name cannot be empty');
    }
    if (state.codes.any(
      (code) => code.name.toLowerCase() == normalizedName.toLowerCase(),
    )) {
      throw ArgumentError.value(name, 'name', 'This code already exists');
    }
    var suffix = 1;
    while (state.codes.any((code) => code.id == 'code_$suffix')) {
      suffix++;
    }
    final code = CartCode(id: 'code_$suffix', name: normalizedName);
    await _saveState(state.copyWith(
      codes: [...state.codes, code],
      selectedCodeId: code.id,
    ));
    return code;
  }

  Future<void> updateQuantity(String cartItemId, int quantity) async {
    await _cartLoaded;
    final items = state.items
        .where((item) => item.id != cartItemId || quantity > 0)
        .map(
          (item) => item.id == cartItemId
              ? item.copyWith(quantity: quantity)
              : item,
        )
        .toList();
    await _saveState(state.copyWith(items: items));
  }

  Future<void> removeFromCart(String cartItemId) async {
    await _cartLoaded;
    final items = state.items
        .where((item) => item.id != cartItemId)
        .toList();
    await _saveState(state.copyWith(items: items));
  }

  Future<void> clearCart() async {
    await _cartLoaded;
    await _saveState(state.copyWith(items: const []));
  }

  bool isInCart(String productId) {
    return state.items.any((item) => item.product.id == productId);
  }

  int getQuantity(String productId, {int? selectedColor}) {
    for (final item in state.items) {
      if (item.product.id == productId) {
        if (selectedColor == null || item.selectedColor == selectedColor) {
          return item.quantity;
        }
      }
    }
    return 0;
  }
}

final cartViewModelProvider = NotifierProvider<CartViewModel, CartState>(
  CartViewModel.new,
);
