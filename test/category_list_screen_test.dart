import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/product/views/category_list_screen.dart';
import 'package:funica/shared/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Sofa category shows every estimator sofa image', (tester) async {
    final sofa = Product(
      id: 'estimator-sofa',
      name: 'Estimator Sofa',
      category: 'Sofa',
      price: 25000,
      image: 'https://example.com/sofa-1BHK.jpg',
      images: [
        'https://example.com/sofa-1BHK.jpg',
        'https://example.com/sofa-2BHK.jpg',
        'https://example.com/sofa-3BHK.jpg',
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _CategoryEstimatorRepository([sofa]),
          ),
        ],
        child: const MaterialApp(home: CategoryListScreen(category: 'Sofa')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estimator Sofa - 1BHK'), findsOneWidget);
    expect(find.text('Mid Century Sofa'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Estimator Sofa - 3BHK'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Estimator Sofa - 3BHK'), findsOneWidget);
  });
}

class _CategoryEstimatorRepository extends EstimatorRepository {
  _CategoryEstimatorRepository(this.products);

  final List<Product> products;

  @override
  Stream<List<Product>> watchEstimatorProducts() async* {
    yield products;
  }

  @override
  Future<List<PackageConfig>> fetchPackages() async =>
      PackageConfig.allPackages;

  @override
  Future<List<BhkConfig>> fetchBhkConfigs() async => BhkConfig.allConfigs;

  @override
  Future<List<EstimatorQuote>> loadSavedQuotes() async => [];
}
