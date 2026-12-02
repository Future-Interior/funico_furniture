import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:funica/core/constants/app_assets.dart';
import 'package:funica/core/services/firebase_image_cache_manager.dart';
import 'package:funica/core/theme/app_theme.dart';
import 'package:funica/features/cart/views/cart_screen.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/estimator/viewmodels/estimator_viewmodel.dart';
import 'package:funica/features/estimator/views/estimator_screen.dart';
import 'package:funica/features/estimator/views/product_comparison_screen.dart';
import 'package:funica/features/home/views/main_shell_screen.dart';
import 'package:funica/shared/models/product.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Product Firestore data includes package placement fields', () {
    const product = Product(
      id: 'custom-tv',
      name: 'Custom TV Unit',
      category: 'TV Unit',
      price: 18000,
      image: 'https://example.com/tv.jpg',
      images: ['https://example.com/tv.jpg'],
      imageLabels: ['1BHK'],
      packageId: 'basic',
      packageTitle: 'Basic Package',
    );

    final map = product.toMap();
    expect(map['packageId'], 'basic');
    expect(map['packageTitle'], 'Basic Package');

    final restored = Product.fromMap(map, id: product.id);
    expect(restored.packageId, 'basic');
    expect(restored.packageTitle, 'Basic Package');
    expect(restored.imageLabels, ['1BHK']);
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

  test('saved quotes are empty until a quote is saved', () async {
    expect(await EstimatorRepository().loadSavedQuotes(), isEmpty);
  });

  test('previously grouped product quotes load as separate quotes', () async {
    final repository = EstimatorRepository();
    await repository.saveQuote(
      EstimatorQuote(
        id: '${EstimatorQuote.productQuoteIdPrefix}default_quote_1',
        quoteName: 'Quote 1',
        bhk: '',
        purpose: '',
        packageTitle: '',
        estimatedCostMin: 5000,
        estimatedCostMax: 5000,
        createdAt: DateTime(2026, 11, 30),
        roomBreakdown: const {'Wall Unit': 3000, 'Coffee Table': 2000},
      ),
    );

    final quotes = await repository.loadSavedQuotes();
    expect(quotes, hasLength(2));
    expect(quotes.map((quote) => quote.displayName).toSet(), {
      'Wall Unit',
      'Coffee Table',
    });
    expect(quotes.map((quote) => quote.estimatedCostMin).toSet(), {
      3000.0,
      2000.0,
    });
    expect((await repository.loadSavedQuotes()), hasLength(2));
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

  test('each product added to a selected quote is saved separately', () async {
    final target = estimatorQuoteTargets([]).first;
    final container = ProviderContainer(
      overrides: [
        estimatorRepositoryProvider.overrideWithValue(
          _TestEstimatorRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final viewModel = container.read(estimatorViewModelProvider.notifier);

    await viewModel.addProductToQuote(
      const Product(
        id: 'grouped-product-one',
        name: 'Oak Shelf',
        category: 'Storage',
        price: 1800,
        image: '',
      ),
      2,
      quoteName: target.name,
    );
    await viewModel.addProductToQuote(
      const Product(
        id: 'grouped-product-two',
        name: 'Desk Lamp',
        category: 'Lighting',
        price: 2200,
        image: '',
      ),
      1,
      quoteName: target.name,
    );

    final quotes = container
        .read(estimatorViewModelProvider)
        .savedQuotes
        .where((quote) => quote.quoteName == target.name)
        .toList();
    expect(quotes, hasLength(2));
    expect(quotes.map((quote) => quote.roomBreakdown.keys.single).toSet(), {
      'Oak Shelf',
      'Desk Lamp',
    });
    expect(quotes.map((quote) => quote.estimatedCostMin).toSet(), {
      3600.0,
      2200.0,
    });
    expect(quotes.every((quote) => quote.isProductQuote), isTrue);
    expect(quotes[0].id, isNot(quotes[1].id));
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
      final configurationImageBox = find.byKey(
        const ValueKey('bhk-configuration-image-box'),
      );
      expect(configurationImageBox, findsOneWidget);
      expect(
        find.descendant(
          of: configurationImageBox,
          matching: find.byIcon(Icons.chevron_left_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: configurationImageBox,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsNothing,
      );
      final configurationImage = tester.widget<CachedNetworkImage>(
        find.descendant(
          of: configurationImageBox,
          matching: find.byType(CachedNetworkImage),
        ),
      );
      expect(configurationImage.fit, BoxFit.contain);
      expect(configurationImage.fadeInDuration, Duration.zero);
      expect(configurationImage.memCacheWidth, 1200);
      expect(
        configurationImage.cacheManager,
        FirebaseImageCacheManager.instance,
      );
      final previewImage = configurationImage.placeholder!(
        tester.element(configurationImageBox),
        configurationImage.imageUrl,
      );
      expect(previewImage, isA<Image>());
      final preview = previewImage as Image;
      expect(preview.fit, BoxFit.contain);
      final previewProvider = preview.image;
      final assetProvider = previewProvider is ResizeImage
          ? previewProvider.imageProvider
          : previewProvider;
      expect(assetProvider, isA<AssetImage>());
      expect((assetProvider as AssetImage).assetName, AppAssets.floorplanBhk1);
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

      await tester.tap(
        find.byKey(const ValueKey('package-carousel-image-basic-0')),
      );
      await _pumpEstimator(tester);
      final imagePreview = find.byKey(
        const ValueKey('estimator-image-preview-dialog'),
      );
      expect(imagePreview, findsOneWidget);
      expect(
        find.descendant(
          of: imagePreview,
          matching: find.byType(InteractiveViewer),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: imagePreview, matching: find.text('Basic Package')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close image preview'));
      await _pumpEstimator(tester);
      expect(imagePreview, findsNothing);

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

      await tester.tap(find.byTooltip('Search'));
      await _pumpEstimator(tester);
      final packageSearch = find.byKey(
        const ValueKey('package-products-search'),
      );
      expect(packageSearch, findsOneWidget);
      expect(tester.getSize(packageSearch).width, greaterThan(300));
      expect(find.byKey(const ValueKey('package-room-title')), findsOneWidget);

      await tester.enterText(packageSearch, 'no matching product');
      await _pumpEstimator(tester);
      expect(find.text('No products found.'), findsOneWidget);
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
    expect(find.text('Search saved quotes'), findsNothing);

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

  testWidgets('My Quotes tab shows quote cards without search', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _SeededEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('MY QUOTES'));
    await _pumpEstimator(tester);

    expect(find.text('Search saved quotes'), findsNothing);
    expect(find.byKey(const ValueKey('saved-quotes-search')), findsNothing);
    expect(find.byIcon(Icons.filter_list_rounded), findsNothing);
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
  });

  testWidgets('empty My Quotes opens Basic Package products directly', (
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

    await tester.tap(find.text('MY QUOTES'));
    await _pumpEstimator(tester);
    expect(find.text('Calculate Cost Now'), findsNothing);
    expect(find.text('Basic Package'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('my-quotes-basic-package')));
    await _pumpEstimator(tester);
    expect(find.byKey(const ValueKey('package-room-title')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('package-room-title')))
          .data,
      'Basic Package',
    );
    expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
  });

  testWidgets('Add to Quote picker includes existing saved quotes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _SeededEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('PRODUCTS'));
    await _pumpEstimator(tester);
    await tester.tap(find.text('Add to Quote').first);
    await _pumpEstimator(tester);

    expect(find.text('Dream 2BHK Renovation'), findsOneWidget);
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
    for (final tooltip in ['Search', 'Notifications', 'More Options']) {
      expect(find.byTooltip(tooltip), findsOneWidget);
    }
    expect(find.byTooltip('Wishlist'), findsNothing);
    expect(find.byTooltip('Share products'), findsNothing);
    expect(find.text('Search products...'), findsNothing);
    expect(
      find.byKey(const ValueKey('estimator-products-search')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('estimator-products-filter')),
      findsNothing,
    );
    expect(find.text('All Packages'), findsOneWidget);
    expect(find.text('All Items'), findsOneWidget);
    // Product images remain unlabeled; quantity controls are not shown.
    expect(find.text('Qty'), findsNothing);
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
      findsNothing,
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
    await tester.ensureVisible(dimensionControl);
    expect(tester.getSize(productCard).width, greaterThan(530));
    final dimensionSize = tester.getSize(dimensionControl);
    expect(dimensionSize.width, greaterThan(300));
    expect(dimensionSize.height, greaterThan(45));
    final dimensionValue = find.descendant(
      of: dimensionControl,
      matching: find.textContaining('ft'),
    );
    expect(tester.widget<Text>(dimensionValue).style?.fontSize, 16);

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
    for (final quoteName in ['Quote 1', 'Quote 2', 'Quote 3']) {
      expect(find.text(quoteName), findsOneWidget);
    }
    await tester.tap(find.text('Quote 1').last);
    await _pumpEstimator(tester);
    expect(find.text('₹18,500'), findsWidgets);
    expect(find.text('₹0 / sq.ft'), findsOneWidget);

    await tester.tap(find.text('MY QUOTES'));
    await _pumpEstimator(tester);
    expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
    expect(find.text('Added to Quote 1'), findsOneWidget);
    expect(find.text('Selected product'), findsOneWidget);
    expect(find.text('1BHK • Basic Package'), findsNothing);
    expect(find.text('₹18,500'), findsWidgets);
  });

  testWidgets('Products tab search opens inline without leaving the tab', (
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
    await tester.tap(find.byTooltip('Search'));
    await _pumpEstimator(tester);

    final searchBar = find.byKey(const ValueKey('estimator-product-search'));
    expect(searchBar, findsOneWidget);
    expect(tester.getSize(searchBar).width, greaterThan(300));
    expect(find.text('View our products'), findsOneWidget);

    await tester.enterText(searchBar, 'no matching product');
    await _pumpEstimator(tester);
    expect(find.text('No products found.'), findsOneWidget);
  });

  testWidgets('Estimator shows products received from Firestore stream', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final product = Product(
      id: 'new-basic-sofa',
      name: 'New Basic Sofa',
      category: 'Sofa',
      price: 24000,
      image: AppAssets.livingRoomImage,
      images: [AppAssets.livingRoomImage],
      description: 'Custom sofa saved by admin',
      packageId: 'basic',
      packageTitle: 'Basic Package',
    );

    final container = ProviderContainer(
      overrides: [
        estimatorRepositoryProvider.overrideWithValue(
          _DynamicEstimatorRepository(product),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EstimatorScreen()),
      ),
    );
    await _pumpEstimator(tester);
    expect(
      container
          .read(estimatorViewModelProvider)
          .estimatorProducts
          .any((entry) => entry.id == product.id),
      isTrue,
    );
    await tester.tap(find.text('PRODUCTS'));
    await _pumpEstimator(tester);

    final dynamicProduct = find.text('New Basic Sofa');
    await tester.scrollUntilVisible(
      dynamicProduct,
      400,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('estimator-products-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(dynamicProduct, findsOneWidget);
    expect(find.text('Custom sofa saved by admin'), findsOneWidget);
  });

  testWidgets(
    'Adding a product keeps the estimator open until Cart is tapped',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: '/estimator',
        routes: [
          ShellRoute(
            builder: (context, state, child) => MainShellScreen(
              currentLocation: state.matchedLocation,
              child: child,
            ),
            routes: [
              GoRoute(
                path: '/estimator',
                builder: (_, _) => const EstimatorScreen(),
              ),
              GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
            ],
          ),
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
      await _pumpEstimator(tester);

      expect(find.byType(EstimatorScreen), findsOneWidget);
      expect(find.text('My Cart'), findsNothing);
      final cartBadge = find.byKey(const ValueKey('cart-count-badge'));
      expect(cartBadge, findsOneWidget);
      expect(
        find.descendant(of: cartBadge, matching: find.text('1')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.remove_rounded), findsWidgets);
      expect(find.byIcon(Icons.add_rounded), findsWidgets);
      expect(find.text('1'), findsWidgets);
      expect(find.byKey(const ValueKey('cart-added-snackbar')), findsOneWidget);
      expect(find.text('1 item added'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await _pumpEstimator(tester);
      expect(find.text('2'), findsWidgets);
      expect(find.text('₹37,000'), findsWidgets);
      expect(find.text('₹37,000 / sq.ft'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.remove_rounded).first);
      await _pumpEstimator(tester);
      expect(find.text('1'), findsWidgets);
      expect(find.text('₹18,500'), findsWidgets);
      expect(find.text('₹18,500 / sq.ft'), findsOneWidget);

      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();
      expect(find.text('My Cart'), findsOneWidget);
      expect(find.text('Review your items'), findsOneWidget);
      expect(find.text('My Code'), findsNothing);
      expect(find.text('Wall Mount TV Unit - 1BHK'), findsOneWidget);
      expect(find.text('Price: ₹18,500'), findsOneWidget);
    },
  );

  testWidgets('Adding a product to cart updates the total rate estimate', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final router = GoRouter(
      initialLocation: '/estimator',
      routes: [
        GoRoute(path: '/estimator', builder: (_, _) => const EstimatorScreen()),
        GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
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
    await _pumpEstimator(tester);
    expect(find.text('My Cart'), findsNothing);
    expect(find.text('₹18,500 / sq.ft'), findsOneWidget);
  });

  testWidgets('Dimension edit dialog renders cleanly with AppTheme.light', (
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
        child: MaterialApp(
          theme: AppTheme.light,
          home: const EstimatorScreen(),
        ),
      ),
    );
    await _pumpEstimator(tester);

    await tester.tap(find.text('PRODUCTS'));
    await _pumpEstimator(tester);

    final dimensionControl = find.byKey(
      const ValueKey('estimator-product-dimensions-basic-tv-unit'),
    );
    await tester.ensureVisible(dimensionControl);
    await tester.tap(dimensionControl);
    await _pumpEstimator(tester);

    expect(find.byKey(const ValueKey('dimension-edit-dialog')), findsOneWidget);
    expect(find.text('ENTER DIMENSIONS'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('Height'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('dimension-length-input')),
      '10.5 ft',
    );
    await tester.enterText(
      find.byKey(const ValueKey('dimension-height-input')),
      '6.0 ft',
    );
    await tester.tap(find.byKey(const ValueKey('dimension-save-button')));
    await _pumpEstimator(tester);

    expect(find.text('10.5 ft × 6.0 ft'), findsOneWidget);
  });

  testWidgets('package comparison uses the product dimension dialog', (
    tester,
  ) async {
    final package = PackageConfig.allPackages.first;
    final product = Product.sampleProducts.first.copyWith(
      dimensions: '(L × H) 8.5 ft × 4.0 ft',
      packageId: package.id,
      packageTitle: package.title,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estimatorRepositoryProvider.overrideWithValue(
            _TestEstimatorRepository(),
          ),
        ],
        child: MaterialApp(
          home: ProductComparisonScreen(
            products: [product],
            packages: PackageConfig.allPackages,
          ),
        ),
      ),
    );
    await _pumpEstimator(tester);

    final quantityControl = find.byKey(
      ValueKey('product-comparison-quantity-${product.id}'),
    );
    expect(tester.getSize(quantityControl).height, 44);

    final dimensionControl = find.byKey(
      ValueKey('product-comparison-dimensions-${product.id}'),
    );
    await tester.ensureVisible(dimensionControl);
    await tester.tap(dimensionControl);
    await _pumpEstimator(tester);

    expect(find.byKey(const ValueKey('dimension-edit-dialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('dimension-length-input')),
      '9.0 ft',
    );
    await tester.enterText(
      find.byKey(const ValueKey('dimension-height-input')),
      '5.0 ft',
    );
    await tester.tap(find.byKey(const ValueKey('dimension-save-button')));
    await _pumpEstimator(tester);
    expect(
      find.descendant(
        of: dimensionControl,
        matching: find.text('9.0 ft × 5.0 ft'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: dimensionControl,
        matching: find.byTooltip('Swap dimensions'),
      ),
    );
    await _pumpEstimator(tester);
    expect(
      find.descendant(of: dimensionControl, matching: find.text('(H × L)')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dimensionControl,
        matching: find.text('5.0 ft × 9.0 ft'),
      ),
      findsOneWidget,
    );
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

class _DynamicEstimatorRepository extends _TestEstimatorRepository {
  _DynamicEstimatorRepository(this.product);

  final Product product;

  @override
  Stream<List<Product>> watchEstimatorProducts() async* {
    yield [...Product.estimatorProducts, product];
  }
}

class _SeededEstimatorRepository extends _TestEstimatorRepository {
  @override
  Future<List<EstimatorQuote>> loadSavedQuotes() async => [
    EstimatorQuote(
      id: 'sample_quote_1',
      quoteName: 'Dream 2BHK Renovation',
      bhk: '2BHK',
      purpose: 'Renovate',
      packageTitle: 'Modern Package',
      ratePerSqFt: 1500,
      approxAreaSqFt: 960,
      estimatedCostMin: 1296000,
      estimatedCostMax: 1584000,
      createdAt: DateTime(2026, 11, 28),
      itemsSummaryText: '14 items (Acrylic Kitchen, 3 Wardrobes...)',
      roomBreakdown: const {
        'Modular Kitchen': 460000,
        'Living & Dining': 403000,
        'Bedrooms & Wardrobes': 360000,
        'Bathrooms & Lighting': 144000,
        'Civil, Paint & Electrical': 73000,
      },
    ),
  ];
}

class _FailingEstimatorRepository extends EstimatorRepository {
  @override
  Future<List<PackageConfig>> fetchPackages() async {
    throw StateError('package fetch failed');
  }
}
