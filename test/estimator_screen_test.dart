import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/cart/views/cart_screen.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/estimator/viewmodels/estimator_viewmodel.dart';
import 'package:funica/features/estimator/views/estimator_screen.dart';
import 'package:funica/features/orders/views/my_orders_screen.dart';
import 'package:funica/shared/models/product.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PackageConfig reads image paths from Firestore data', () {
    final package = PackageConfig.fromFirestore('modern', {
      'title': 'Modern Package',
      'ratePerSqFt': 1500,
      'coverImagePath': 'estimator_packages/modern/Sofa/cover.webp',
      'imagePaths': [
        'estimator_packages/modern/Sofa/cover.webp',
        'estimator_packages/modern/Bed/bedroom.png',
      ],
      'description': 'Modern interiors',
      'order': 1,
    });

    expect(package.imageAsset, 'estimator_packages/modern/Sofa/cover.webp');
    expect(package.images, [
      'estimator_packages/modern/Sofa/cover.webp',
      'estimator_packages/modern/Bed/bedroom.png',
    ]);
    expect(package.ratePerSqFt, 1500);
    expect(package.order, 1);
  });

  test('bundled package carousel data includes all packages and images', () {
    expect(PackageConfig.allPackages.map((package) => package.id), [
      'basic',
      'modern',
      'deluxe',
      'premium',
      'luxury',
    ]);
    for (final package in PackageConfig.allPackages) {
      expect(package.imageAsset, isNotEmpty);
      expect(package.images, isNotEmpty);
    }
  });

  test('estimate calculation uses the fetched package configuration', () {
    const package = PackageConfig(
      id: 'custom',
      title: 'Custom Package',
      ratePerSqFt: 1750,
      imageAsset: 'estimator_packages/custom/cover.jpg',
      images: ['estimator_packages/custom/cover.jpg'],
      description: '',
    );

    final quote = EstimatorRepository().calculateEstimate(
      quoteName: 'Custom estimate',
      bhk: '1BHK',
      purpose: 'Renovate',
      packageId: package.id,
      packages: [package],
    );

    expect(quote.packageTitle, package.title);
    expect(quote.ratePerSqFt, package.ratePerSqFt);
  });

  test('product quotes show selected products without package names', () {
    final quote = EstimatorQuote(
      id: EstimatorQuote.productQuoteId,
      quoteName: 'Product Quote',
      bhk: '1BHK',
      purpose: 'Renovate',
      packageTitle: 'Basic Package',
      estimatedCostMin: 18500,
      estimatedCostMax: 18500,
      createdAt: DateTime(2026),
      roomBreakdown: const {'Basic Package - Wall Mount TV Unit': 18500.0},
    );

    expect(quote.displayName, 'Wall Mount TV Unit');
    expect(quote.itemsSummary, '1 product added to My Quotes');
    expect(quote.productNames, ['Wall Mount TV Unit']);
  });

  test('each Add to Quote action creates a separate product quote', () async {
    const firstProduct = Product(
      id: 'quote-product-one',
      name: 'Oak Shelf',
      category: 'Storage',
      price: 1800,
      image: '',
    );
    const secondProduct = Product(
      id: 'quote-product-two',
      name: 'Desk Lamp',
      category: 'Lighting',
      price: 2200,
      image: '',
    );
    final container = ProviderContainer(
      overrides: [
        estimatorRepositoryProvider.overrideWithValue(
          _TestEstimatorRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final viewModel = container.read(estimatorViewModelProvider.notifier);

    await viewModel.addProductToQuote(firstProduct, 2);
    await viewModel.addProductToQuote(secondProduct, 1);

    final productQuotes = container
        .read(estimatorViewModelProvider)
        .savedQuotes
        .where((quote) => quote.isProductQuote)
        .toList();
    expect(productQuotes, hasLength(2));
    expect(productQuotes.map((quote) => quote.displayName), [
      'Oak Shelf',
      'Desk Lamp',
    ]);
    expect(productQuotes[0].roomBreakdown.keys, ['Oak Shelf']);
    expect(productQuotes[1].roomBreakdown.keys, ['Desk Lamp']);
    expect(productQuotes[0].id, isNot(productQuotes[1].id));
    expect(
      container.read(estimatorViewModelProvider).savedQuotes.last.id,
      productQuotes.last.id,
    );
  });

  test(
    'splits a previously combined product quote on the next addition',
    () async {
      final repository = _TestEstimatorRepository();
      await repository.saveQuote(
        EstimatorQuote(
          id: EstimatorQuote.productQuoteId,
          quoteName: 'Product Quote',
          bhk: '1BHK',
          purpose: 'Renovate',
          packageTitle: 'Basic Package',
          estimatedCostMin: 5000,
          estimatedCostMax: 5000,
          createdAt: DateTime(2026),
          roomBreakdown: const {
            'Basic Package - Wall Mount TV Unit': 3000,
            'Basic Package - Coffee Table': 2000,
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [estimatorRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      await container
          .read(estimatorViewModelProvider.notifier)
          .addProductToQuote(
            const Product(
              id: 'quote-product-three',
              name: 'Oak Shelf',
              category: 'Storage',
              price: 1800,
              image: '',
            ),
            1,
          );

      final productQuotes = container
          .read(estimatorViewModelProvider)
          .savedQuotes
          .where((quote) => quote.isProductQuote)
          .toList();
      expect(productQuotes.map((quote) => quote.displayName), [
        'Wall Mount TV Unit',
        'Coffee Table',
        'Oak Shelf',
      ]);
      expect(
        productQuotes.every((quote) => quote.roomBreakdown.length == 1),
        isTrue,
      );
    },
  );

  testWidgets(
    'Estimator package selection opens products without cost button',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            estimatorRepositoryProvider.overrideWithValue(
              _TestEstimatorRepository(),
            ),
          ],
          child: const MaterialApp(home: EstimatorScreen()),
        ),
      );
      await _pumpEstimator(tester);

      // 1. App Bar Title
      expect(find.text('Calculate Your Interior Cost'), findsOneWidget);

      // 2. Tabs
      expect(find.text('CALCULATE'), findsOneWidget);
      expect(find.text('MY QUOTES'), findsOneWidget);
      expect(find.text('PRODUCTS'), findsOneWidget);

      // 3. Step 1 sections
      expect(find.text('Name of the Quote'), findsOneWidget);
      expect(find.text('Select Configuration (1BHK - 5BHK)'), findsOneWidget);
      expect(find.text('Select Purpose'), findsOneWidget);
      expect(find.text('Next Step'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      final quoteNameField = tester.widget<TextField>(find.byType(TextField));
      expect(quoteNameField.decoration?.prefixIcon, isA<Icon>());

      // 4. Tap Next Step -> Should navigate to Step 2: Select Package
      final nextStepFinder = find.text('Next Step');
      await tester.ensureVisible(nextStepFinder);
      await tester.tap(nextStepFinder);
      await _pumpEstimator(tester);

      // 5. Verify Step 2 UI
      expect(find.text('4. Select Package'), findsOneWidget);
      expect(find.text('5 Packages Available'), findsOneWidget);
      expect(find.text('Calculate Est. Cost'), findsNothing);
      expect(find.text('Basic Package'), findsOneWidget);

      final packageCarousel = find.byKey(
        const ValueKey('package-carousel-basic'),
      );
      expect(packageCarousel, findsOneWidget);
      final imageArea = tester.getSize(
        find.byKey(const ValueKey('package-image-area-basic')),
      );
      final detailsArea = tester.getSize(
        find.byKey(const ValueKey('package-details-area-basic')),
      );
      expect(
        imageArea.width / (imageArea.width + detailsArea.width),
        closeTo(0.7, 0.02),
      );

      expect(
        find.byKey(const ValueKey('package-carousel-indicator-basic')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('package-carousel-indicator-modern')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('select-package-basic')),
        findsOneWidget,
      );
      expect(find.text('Select'), findsWidgets);

      await tester.drag(packageCarousel, const Offset(-300, 0));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.byKey(const ValueKey('package-carousel-indicator-basic')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('select-package-basic')));
      await _pumpEstimator(tester);
      final packageScreen = find.byKey(
        const ValueKey('package-room-products-screen'),
      );
      expect(packageScreen, findsOneWidget);
      for (final tooltip in ['Search', 'Notifications', 'More Options']) {
        expect(
          find.descendant(of: packageScreen, matching: find.byTooltip(tooltip)),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: packageScreen,
          matching: find.byKey(const ValueKey('estimator-products-search')),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('package-room-title')))
            .data,
        'Basic Package',
      );
      for (final room in ['Hall', 'Kitchen', 'Bedroom', 'Bathroom', 'Others']) {
        expect(find.byKey(ValueKey('package-room-$room')), findsOneWidget);
      }
      expect(find.textContaining('Wall Mount TV Unit'), findsWidgets);
      expect(find.textContaining('Modular Kitchen Cabinet'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('package-room-Kitchen')));
      await _pumpEstimator(tester);
      expect(find.textContaining('Modular Kitchen Cabinet'), findsWidgets);
      expect(find.textContaining('Wall Mount TV Unit'), findsNothing);
    },
  );

  testWidgets('Estimator tabs navigate with a horizontal swipe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _TestEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    final tabPagesFinder = find.byKey(const ValueKey('estimator-tab-pages'));
    final pageController = tester.widget<PageView>(tabPagesFinder).controller!;

    await tester.drag(tabPagesFinder, const Offset(-500, 0));
    await tester.pump(const Duration(seconds: 2));

    expect(pageController.page, closeTo(1, 0.15));
    expect(find.text('Search saved quotes'), findsOneWidget);

    await tester.drag(tabPagesFinder, const Offset(500, 0));
    await tester.pump(const Duration(seconds: 2));

    expect(pageController.page, closeTo(0, 0.15));
    expect(find.text('Name of the Quote'), findsOneWidget);
  });

  testWidgets('falls back to bundled packages if package loading throws', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _FailingEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('Next Step'));
    await _pumpEstimator(tester);

    expect(find.text('5 Packages Available'), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
  });

  testWidgets('My Quotes tab shows searchable quote cards', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _TestEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('MY QUOTES'));
    await _pumpEstimator(tester);

    expect(find.text('Search saved quotes'), findsOneWidget);
    expect(find.text('Dream 2BHK Renovation'), findsOneWidget);
    expect(find.text('View Details'), findsOneWidget);
    expect(find.text('Compare'), findsOneWidget);
    expect(find.text('Generate All Packages PDFs'), findsOneWidget);
    expect(find.text('Add Products'), findsOneWidget);

    final quotesList = find.ancestor(
      of: find.text('Dream 2BHK Renovation'),
      matching: find.byType(ListView),
    );
    expect(
      find.descendant(
        of: quotesList,
        matching: find.text('Generate All Packages PDFs'),
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('saved-quotes-search')),
      'not a saved quote',
    );
    await _pumpEstimator(tester);
    expect(find.text('No quotes match your search.'), findsOneWidget);
  });

  testWidgets('Products tab shows package filters and selectable products', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _TestEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('PRODUCTS'));
    await _pumpEstimator(tester);

    expect(find.text('View our products'), findsOneWidget);
    expect(find.text('Search products...'), findsOneWidget);
    expect(find.text('All Packages'), findsOneWidget);
    expect(find.text('All Items'), findsOneWidget);
    // Product images remain unlabeled; dimensions can be swapped.
    expect(find.text('Qty'), findsWidgets);
    expect(find.text('(L × H)'), findsWidgets);
    expect(find.byTooltip('Swap dimensions'), findsWidgets);
    expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
    expect(find.text('Wall Mount TV Unit - 2BHK'), findsOneWidget);
    expect(find.text('Wall Mount TV Unit - 3BHK'), findsOneWidget);
    expect(find.text('₹19,000'), findsWidgets);
    expect(find.text('₹21,000'), findsWidgets);
    final packageFilterList = find
        .ancestor(
          of: find.text('All Packages').first,
          matching: find.byType(Scrollable),
        )
        .first;
    final packageFilterListCenter = tester.getCenter(packageFilterList);
    Future<void> selectPackage(String label) async {
      final viewportWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      for (var attempt = 0; attempt < 10; attempt++) {
        final matchingChips = find.text(label);
        if (matchingChips.evaluate().isNotEmpty) {
          final chip = matchingChips.first;
          final rect = tester.getRect(chip);
          if (rect.left >= 0 && rect.right <= viewportWidth) {
            await tester.tap(chip);
            await _pumpEstimator(tester);
            return;
          }
          await tester.dragFrom(
            packageFilterListCenter,
            Offset(rect.right > viewportWidth ? -180 : 180, 0),
          );
        } else {
          await tester.dragFrom(
            packageFilterListCenter,
            Offset(label == 'All Packages' ? 180 : -180, 0),
          );
        }
        await _pumpEstimator(tester);
      }
      fail('Could not scroll package filter "$label" into view');
    }

    for (final entry in {
      'Modern Package': ['₹29,000', '₹30,000'],
      'Deluxe Package': ['₹34,000', '₹35,000'],
      'Premium Package': ['₹44,000', '₹45,000'],
      'Luxury Package': ['₹60,000', '₹61,000'],
    }.entries) {
      await selectPackage(entry.key);
      for (final price in entry.value) {
        expect(find.text(price), findsWidgets);
      }
    }
    await selectPackage('All Packages');
    expect(
      find.text(
        'Essential woodwork with standard matte laminate and concealed wiring.',
      ),
      findsWidgets,
    );
    expect(find.text('1BHK'), findsNothing);
    expect(find.text('2BHK'), findsNothing);
    expect(find.text('3BHK'), findsNothing);
    expect(find.text('Add to Quote'), findsWidgets);
    expect(find.text('Add to Cart'), findsWidgets);
    expect(find.text('Total Rate Estimate'), findsOneWidget);

    final productsScroll = find.byKey(
      const ValueKey('estimator-products-scroll'),
    );
    expect(
      find.descendant(
        of: productsScroll,
        matching: find.text('Search products...'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: productsScroll, matching: find.text('All Packages')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: productsScroll, matching: find.text('All Items')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: productsScroll,
        matching: find.text('Total Rate Estimate'),
      ),
      findsNothing,
    );
    expect(find.text('₹0 / sq.ft'), findsOneWidget);
    final verticalScrollable = tester.state<ScrollableState>(
      find
          .descendant(of: productsScroll, matching: find.byType(Scrollable))
          .first,
    );

    await tester.drag(productsScroll, const Offset(0, -100));
    await _pumpEstimator(tester);

    expect(verticalScrollable.position.pixels, greaterThan(0));
    expect(find.text('Total Rate Estimate'), findsOneWidget);

    final dimensionControl = find.byKey(
      const ValueKey('estimator-product-dimensions-basic-tv-unit'),
    );
    final productCard = find.byKey(
      const ValueKey('estimator-product-card-basic-tv-unit'),
    );
    final quantityControl = find.byKey(
      const ValueKey('estimator-product-quantity-basic-tv-unit'),
    );
    await tester.ensureVisible(dimensionControl);
    expect(tester.getSize(productCard).width, greaterThan(530));
    final quantitySize = tester.getSize(quantityControl);
    expect(quantitySize.width, greaterThan(102));
    expect(quantitySize.height, greaterThan(38));

    await tester.tap(dimensionControl);
    await _pumpEstimator(tester);
    final dimensionDialog = find.byKey(const ValueKey('dimension-edit-dialog'));
    expect(dimensionDialog, findsOneWidget);
    final dimensionDialogContent = find.byKey(
      const ValueKey('dimension-edit-dialog-content'),
    );
    expect(
      tester.getSize(dimensionDialogContent).width,
      lessThanOrEqualTo(320),
    );
    final lengthField = find.byKey(const ValueKey('dimension-length-input'));
    final heightField = find.byKey(const ValueKey('dimension-height-input'));
    await tester.enterText(lengthField, '9.0 ft');
    await tester.enterText(heightField, '5.0 ft');
    await tester.tap(find.byKey(const ValueKey('dimension-save-button')));
    await _pumpEstimator(tester);
    expect(find.text('9.0 ft × 5.0 ft'), findsOneWidget);

    final swapDimensionsButton = find.descendant(
      of: dimensionControl,
      matching: find.byTooltip('Swap dimensions'),
    );
    await tester.ensureVisible(swapDimensionsButton);
    await tester.tap(swapDimensionsButton);
    await _pumpEstimator(tester);
    expect(find.text('(H × L)'), findsWidgets);
    expect(find.text('5.0 ft × 9.0 ft'), findsOneWidget);

    await tester.ensureVisible(find.text('Add to Quote').first);
    await tester.tap(find.text('Add to Quote').first);
    await _pumpEstimator(tester);
    expect(find.text('₹18,500'), findsWidgets);

    await tester.tap(find.text('MY QUOTES'));
    await _pumpEstimator(tester);
    expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
    expect(find.text('Selected product'), findsOneWidget);
    expect(find.text('1 product added to My Quotes'), findsOneWidget);
    expect(find.text('1BHK • Basic Package'), findsNothing);
    expect(find.text('₹18,500'), findsOneWidget);

    await tester.tap(find.text('Detailed').last);
    await _pumpEstimator(tester);
    expect(find.text('Products in this quote'), findsOneWidget);
    expect(find.text('1BHK • Basic Package • Renovate'), findsNothing);
  });

  testWidgets('Adding an estimator product opens the cart', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final router = GoRouter(
      initialLocation: '/estimator',
      routes: [
        GoRoute(path: '/estimator', builder: (_, _) => const EstimatorScreen()),
        GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
        GoRoute(path: '/orders', builder: (_, _) => const MyOrdersScreen()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _TestEstimatorRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('PRODUCTS'));
    await _pumpEstimator(tester);
    await tester.ensureVisible(find.text('Add to Cart').first);
    await tester.tap(find.text('Add to Cart').first);
    await tester.pumpAndSettle();

    expect(find.text('My Cart'), findsOneWidget);
    expect(find.text('Review your items'), findsOneWidget);
    expect(find.text('My Code'), findsNothing);
    expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
    expect(find.text('Price: ₹18,500'), findsOneWidget);
    expect(find.text('Buy Now'), findsOneWidget);
    await tester.ensureVisible(find.text('Buy Now'));
    await tester.tap(find.text('Buy Now'));
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
  });
}

Future<void> _pumpEstimator(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

class _TestEstimatorRepository extends EstimatorRepository {
  @override
  Future<List<PackageConfig>> fetchPackages() async =>
      PackageConfig.allPackages;
}

class _FailingEstimatorRepository extends EstimatorRepository {
  @override
  Future<List<PackageConfig>> fetchPackages() async {
    throw StateError('package fetch failed');
  }
}
