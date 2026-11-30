import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/cart_item.dart';

class CartSnapshot {
  const CartSnapshot({
    this.items = const [],
    this.codes = const [],
    this.selectedCodeId = 'code_1',
  });

  final List<CartItem> items;
  final List<Map<String, dynamic>> codes;
  final String selectedCodeId;
}

abstract class CartRepository {
  Future<CartSnapshot> loadCart();
  Future<void> saveCart(CartSnapshot cart);
}

class CartRepositoryImpl implements CartRepository {
  static const _cartStorageKey = 'funica_cart_v1';

  Future<CartSnapshot>? _loadFuture;

  @override
  Future<CartSnapshot> loadCart() {
    return _loadFuture ??= _readCart();
  }

  Future<CartSnapshot> _readCart() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedCart = preferences.getString(_cartStorageKey);
    if (encodedCart == null || encodedCart.isEmpty) {
      return const CartSnapshot();
    }

    final decoded = jsonDecode(encodedCart);
    if (decoded is! Map) {
      throw const FormatException('Saved cart data is not an object.');
    }
    final data = Map<String, dynamic>.from(decoded);
    final rawItems = data['items'];
    final rawCodes = data['codes'];
    if (rawItems is! List || rawCodes is! List) {
      throw const FormatException('Saved cart data is incomplete.');
    }

    final items = rawItems.map((item) {
      if (item is! Map) {
        throw const FormatException('Saved cart item is invalid.');
      }
      return CartItem.fromMap(Map<String, dynamic>.from(item));
    }).toList();
    final codes = rawCodes.map((code) {
      if (code is! Map) {
        throw const FormatException('Saved cart code is invalid.');
      }
      return Map<String, dynamic>.from(code);
    }).toList();

    return CartSnapshot(
      items: items,
      codes: codes,
      selectedCodeId: data['selectedCodeId'] as String? ?? 'code_1',
    );
  }

  @override
  Future<void> saveCart(CartSnapshot cart) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _cartStorageKey,
      jsonEncode({
        'items': cart.items.map((item) => item.toMap()).toList(),
        'codes': cart.codes,
        'selectedCodeId': cart.selectedCodeId,
      }),
    );
    if (!saved) {
      throw StateError('The cart could not be saved to local storage.');
    }
    _loadFuture = Future<CartSnapshot>.value(cart);
  }
}

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepositoryImpl(),
);
