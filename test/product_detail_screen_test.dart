import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/product/views/product_detail_screen.dart';
import 'package:funica/shared/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Firebase product images use the disk-cached image loader', (
    tester,
  ) async {
    final product = Product(
      id: 'remote-product',
      name: 'Remote product',
      category: 'Furniture',
      price: 1800,
      image: 'https://firebasestorage.googleapis.com/v0/b/example/image.jpg',
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: ProductDetailScreen(product: product)),
      ),
    );

    final cachedImage = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage).first,
    );
    expect(cachedImage.imageUrl, product.image);
    expect(cachedImage.memCacheWidth, 1200);
    expect(cachedImage.fadeInDuration, Duration.zero);
    expect(cachedImage.placeholder, isNotNull);
  });

  testWidgets('selecting a color updates the selected swatch', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ProductDetailScreen(product: Product.sampleProducts.first),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final firstSwatch = find.byKey(const ValueKey('color-swatch-0'));
    final secondSwatch = find.byKey(const ValueKey('color-swatch-1'));
    await tester.ensureVisible(firstSwatch);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: firstSwatch, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: secondSwatch, matching: find.byIcon(Icons.check)),
      findsNothing,
    );

    await tester.tap(secondSwatch);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: firstSwatch, matching: find.byIcon(Icons.check)),
      findsNothing,
    );
    expect(
      find.descendant(of: secondSwatch, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
  });

  testWidgets('sofa details show estimator sofa options and package names', (
    tester,
  ) async {
    final sofaOptions = [
      Product(
        id: 'basic-sofa',
        name: 'Basic Sofa',
        category: 'Sofa',
        price: 25000,
        image: 'https://example.com/basic-sofa.jpg',
        packageId: 'basic',
        packageTitle: 'Basic Package',
      ),
      Product(
        id: 'modern-sofa',
        name: 'Modern 3-Seater Sofa',
        category: 'Sofa',
        price: 32000,
        image: 'https://example.com/modern-sofa.jpg',
        packageId: 'modern',
        packageTitle: 'Modern Package',
      ),
      Product(
        id: 'deluxe-sofa',
        name: 'Deluxe Sofa',
        category: 'Sofa',
        price: 45000,
        image: 'https://example.com/deluxe-sofa.jpg',
        packageId: 'deluxe',
        packageTitle: 'Deluxe Package',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _ProductDetailEstimatorRepository(sofaOptions),
          ),
        ],
        child: MaterialApp(home: ProductDetailScreen(product: sofaOptions[1])),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Modern Package'), findsWidgets);
    expect(find.text('Available colors'), findsNothing);
    await tester.ensureVisible(find.text('Sofa options'));
    await tester.pumpAndSettle();

    expect(find.text('Sofa options'), findsOneWidget);
    expect(find.text('Basic Sofa'), findsOneWidget);
    expect(find.text('Modern 3-Seater Sofa'), findsWidgets);
    expect(find.text('Deluxe Sofa'), findsOneWidget);
    expect(find.text('2 Seater Sofa'), findsNothing);
    expect(find.text('Basic Package'), findsOneWidget);
    expect(find.text('Deluxe Package'), findsOneWidget);
    expect(
      tester
          .widget<GridView>(find.byKey(const ValueKey('sofa-options-list')))
          .gridDelegate,
      isA<SliverGridDelegateWithFixedCrossAxisCount>().having(
        (delegate) => delegate.crossAxisCount,
        'crossAxisCount',
        2,
      ),
    );
  });
}

class _ProductDetailEstimatorRepository extends EstimatorRepository {
  _ProductDetailEstimatorRepository(this.products);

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
