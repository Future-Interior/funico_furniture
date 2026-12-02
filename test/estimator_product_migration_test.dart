import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/shared/models/product.dart';

void main() {
  test('bundled product migration skips existing Firebase documents', () {
    final firstProductId = Product.estimatorProducts.first.id;
    final pending = EstimatorRepository.bundledProductsPendingMigration(
      existingIds: [firstProductId, 'custom-firebase-product'],
    );

    expect(pending, hasLength(Product.estimatorProducts.length - 1));
    expect(pending.any((product) => product.id == firstProductId), isFalse);
    expect(
      EstimatorRepository.bundledProductsPendingMigration(
        existingIds: Product.estimatorProducts.map((product) => product.id),
      ),
      isEmpty,
    );
  });
}
