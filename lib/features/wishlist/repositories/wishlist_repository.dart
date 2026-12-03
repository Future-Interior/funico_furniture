import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/product.dart';

abstract class WishlistRepository {
  Future<List<Product>> loadWishlist();
  Future<void> saveWishlist(List<Product> products);
}

class WishlistRepositoryImpl implements WishlistRepository {
  static const _key = 'wishlist_products';

  @override
  Future<List<Product>> loadWishlist() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => Product.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  @override
  Future<void> saveWishlist(List<Product> products) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = jsonEncode(products.map((product) => product.toMap()).toList());
    await preferences.setString(_key, raw);
  }
}

final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => WishlistRepositoryImpl(),
);
