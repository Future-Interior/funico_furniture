import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_collections.dart';
import '../../../shared/models/product.dart';

abstract class ProductRepository {
  Future<void> updateProductTimeline(
    String productId,
    List<TimelineStep> timeline,
  );
}

class ProductRepositoryImpl implements ProductRepository {
  @override
  Future<void> updateProductTimeline(
    String productId,
    List<TimelineStep> timeline,
  ) async {
    try {
      if (Firebase.apps.isNotEmpty) {
        final collection = FirebaseFirestore.instance.collection(
          FirestoreCollections.products,
        );
        await collection.doc(productId).set({
          'timeline': timeline.map((e) => e.toMap()).toList(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Error updating product timeline in Firestore: $e');
      rethrow;
    }
  }
}

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(),
);

