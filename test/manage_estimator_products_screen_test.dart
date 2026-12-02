import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/core/constants/app_assets.dart';
import 'package:funica/features/estimator/models/estimator_model.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/estimator/views/manage_estimator_products_screen.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/shared/enums/user_role.dart';
import 'package:funica/shared/models/product.dart';
import 'package:funica/shared/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Only staff can open product management', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _ManageProfileViewModel(UserRole.customer),
          ),
        ],
        child: const MaterialApp(home: ManageEstimatorProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Is screen ko kholne ki permission nahi hai.'),
      findsOneWidget,
    );
    expect(find.text('Move existing catalog to Firebase'), findsNothing);
  });

  testWidgets('Admin can edit an existing product without losing its images', (
    tester,
  ) async {
    final product = Product.estimatorProducts.first.copyWith(
      image: AppAssets.livingRoomImage,
    );
    final repository = _ManageEstimatorRepository(product);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _ManageProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ManageEstimatorProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Move existing catalog to Firebase'), findsNothing);
    expect(find.text('Migrate old items'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('More Options'), findsOneWidget);
    expect(find.text(product.name), findsOneWidget);
    await tester.tap(find.byTooltip('Edit ${product.name}'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('edit-product-name')),
      'Updated TV Unit',
    );
    await tester.enterText(
      find.byKey(const ValueKey('edit-product-price')),
      '24500',
    );
    await tester.enterText(
      find.byKey(const ValueKey('edit-product-description')),
      'Updated product description',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repository.updatedProduct?.id, product.id);
    expect(repository.updatedProduct?.name, 'Updated TV Unit');
    expect(repository.updatedProduct?.price, 24500);
    expect(
      repository.updatedProduct?.description,
      'Updated product description',
    );
    expect(repository.updatedProduct?.image, product.image);
    expect(repository.updatedProduct?.images, product.images);
  });

  testWidgets('Manage Products does not show the Add Item shortcut', (
    tester,
  ) async {
    final product = Product.estimatorProducts.first;
    final repository = _ManageEstimatorRepository(product);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _ManageProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ManageEstimatorProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('manage-products-add-button')),
      findsNothing,
    );
  });

  testWidgets('Search opens inline and filters products on the same screen', (
    tester,
  ) async {
    final product = Product.estimatorProducts.first;
    final repository = _ManageEstimatorRepository(product);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _ManageProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ManageEstimatorProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('manage-product-search')), findsOneWidget);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('manage-product-search')).first)
          .width,
      greaterThan(300),
    );
    expect(find.text('Manage Products'), findsOneWidget);
    expect(find.text('Catalog items'), findsOneWidget);
    expect(find.byTooltip('Close search'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('manage-product-search')),
      'no matching product',
    );
    await tester.pumpAndSettle();

    expect(find.text('No matching products found.'), findsOneWidget);
    expect(find.text(product.name), findsNothing);
  });
}

class _ManageEstimatorRepository extends EstimatorRepository {
  _ManageEstimatorRepository(this.product);

  final Product product;
  Product? updatedProduct;

  @override
  Stream<List<Product>> watchEstimatorProducts() async* {
    yield [product];
  }

  @override
  Future<List<PackageConfig>> fetchPackages() async =>
      PackageConfig.allPackages;

  @override
  Future<List<BhkConfig>> fetchBhkConfigs() async => BhkConfig.allConfigs;

  @override
  Future<void> updateEstimatorProduct(Product product) async {
    updatedProduct = product;
  }
}

class _ManageProfileViewModel extends ProfileViewModel {
  _ManageProfileViewModel(this.role);

  final UserRole role;

  @override
  ProfileState build() => ProfileState(
    userProfile: UserProfile(uid: 'staff-user', name: 'Staff User', role: role),
  );
}
