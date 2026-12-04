import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:funica/core/router/app_router.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/models/estimator_room_categories.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/estimator/views/add_estimator_product_catalog_screen.dart';
import 'package:funica/features/estimator/views/add_estimator_product_screen.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/shared/enums/user_role.dart';
import 'package:funica/shared/models/product.dart';
import 'package:funica/shared/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Add Item plus button opens the add-item form', (tester) async {
    final router = GoRouter(
      initialLocation: '/catalog-test',
      routes: [
        GoRoute(
          path: '/catalog-test',
          builder: (_, _) => const AddEstimatorProductCatalogScreen(),
        ),
        GoRoute(
          path: AppRoutes.addItemForm,
          builder: (_, _) => const AddEstimatorProductScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _CatalogProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(
            _CatalogEstimatorRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add item'), findsOneWidget);
    final addButton = tester.widget<FloatingActionButton>(
      find.byKey(const ValueKey('add-item-form-button')),
    );
    expect((addButton.child as Icon).size, 28);
    await tester.tap(find.byTooltip('Add item'));
    await tester.pumpAndSettle();

    expect(find.text('Product images'), findsOneWidget);
  });

  testWidgets('Add Item has the Manage Products toolbar and inline search', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _CatalogProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(
            _CatalogEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(home: AddEstimatorProductCatalogScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('More Options'), findsOneWidget);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('add-item-catalog-search')),
      findsOneWidget,
    );
    expect(find.text('Add Item'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('add-item-catalog-search')),
      'no matching catalog item',
    );
    await tester.pumpAndSettle();

    expect(find.text('No matching products found.'), findsOneWidget);
    expect(find.text('Add Item'), findsOneWidget);

    await tester.tap(find.byTooltip('More Options'));
    await tester.pumpAndSettle();
    expect(find.text('My Cart'), findsOneWidget);
  });

  testWidgets(
    'Package and room lists expand, then Add opens a contextual form',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/catalog-test',
        routes: [
          GoRoute(
            path: '/catalog-test',
            builder: (_, _) => const AddEstimatorProductCatalogScreen(),
          ),
          GoRoute(
            path: AppRoutes.addItemForm,
            builder: (context, state) {
              final extra = state.extra as Map;
              return AddEstimatorProductScreen(
                initialPackageId: extra['packageId'] as String,
                initialRoomCategory: extra['roomCategory'] as String,
                initialCategory: extra['category'] as String?,
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileViewModelProvider.overrideWith(
              () => _CatalogProfileViewModel(UserRole.admin),
            ),
            estimatorRepositoryProvider.overrideWithValue(
              _CatalogEstimatorRepository(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      for (final package in PackageConfig.allPackages) {
        expect(
          find.byKey(ValueKey('catalog-package-${package.id}')),
          findsOneWidget,
        );
      }
      expect(
        find.byKey(const ValueKey('catalog-room-basic-Hall')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('catalog-package-basic')));
      await tester.pumpAndSettle();
      for (final room in EstimatorRoomCategories.rooms) {
        expect(
          find.byKey(ValueKey('catalog-room-basic-$room')),
          findsOneWidget,
        );
      }

      await tester.tap(find.byKey(const ValueKey('catalog-room-basic-Hall')));
      await tester.pumpAndSettle();
      final hallProduct = Product.estimatorProducts.firstWhere(
        (product) =>
            product.packageId == 'basic' &&
            EstimatorRoomCategories.roomForCategory(product.category) == 'Hall',
      );
      expect(find.text(hallProduct.name), findsOneWidget);
      expect(
        find.byKey(const ValueKey('catalog-add-basic-Hall')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('catalog-add-basic-Hall')));
      await tester.pumpAndSettle();

      expect(find.text('Product images'), findsOneWidget);
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(
              find.byKey(const ValueKey('product-package')),
            )
            .initialValue,
        'basic',
      );
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(
              find.byKey(const ValueKey('product-category-basic')),
            )
            .initialValue,
        hallProduct.category,
      );
    },
  );

  testWidgets('Only staff can open the package catalog', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _CatalogProfileViewModel(UserRole.customer),
          ),
        ],
        child: const MaterialApp(home: AddEstimatorProductCatalogScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Is screen ko kholne ki permission nahi hai.'),
      findsOneWidget,
    );
    expect(find.text('Basic Package'), findsNothing);
  });
}

class _CatalogEstimatorRepository extends EstimatorRepository {
  @override
  Stream<List<Product>> watchEstimatorProducts() async* {
    yield Product.estimatorProducts;
  }

  @override
  Future<List<PackageConfig>> fetchPackages() async =>
      PackageConfig.allPackages;

  @override
  Future<List<BhkConfig>> fetchBhkConfigs() async => BhkConfig.allConfigs;
}

class _CatalogProfileViewModel extends ProfileViewModel {
  _CatalogProfileViewModel(this.role);

  final UserRole role;

  @override
  ProfileState build() => ProfileState(
    userProfile: UserProfile(
      uid: 'catalog-user',
      name: 'Catalog User',
      role: role,
    ),
  );
}
