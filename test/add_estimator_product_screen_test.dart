import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/estimator/models/estimator_room_categories.dart';
import 'package:funica/features/estimator/repositories/estimator_repository.dart';
import 'package:funica/features/estimator/views/add_estimator_product_screen.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/shared/enums/user_role.dart';
import 'package:funica/shared/models/product.dart';
import 'package:funica/shared/models/user.dart';

void main() {
  testWidgets('Only staff can open the Add Item form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.customer),
          ),
        ],
        child: const MaterialApp(home: AddEstimatorProductScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Is screen ko kholne ki permission nahi hai.'),
      findsOneWidget,
    );
    expect(find.text('Save item'), findsNothing);
  });

  testWidgets('Product category includes live room-catalog categories', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
          estimatorRepositoryProvider.overrideWithValue(
            _LiveCategoryEstimatorRepository(),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(initialRoomCategory: 'Hall'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    expect(
      find.byKey(
        const ValueKey('product-category-option-Custom Kitchen Option'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Hall category includes its furniture and finish options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(
            initialRoomCategory: 'Hall',
            initialCategory: 'Mandir',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    final categoryItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(
      categoryItems.map((item) => item.value),
      containsAll(
        EstimatorRoomCategories.categoryOptionsByRoom.values
            .expand((options) => options)
            .toSet(),
      ),
    );
    final overlayRect = tester.getRect(find.byType(Overlay).first);
    final firstItemRect = tester.getRect(
      find.byKey(const ValueKey('product-category-option-TV Unit')),
    );
    expect(firstItemRect.right, closeTo(overlayRect.right - 8, 1));
    expect(firstItemRect.width, closeTo(180, 1));
    final selectedItemRect = tester.getRect(
      find.byKey(const ValueKey('product-category-option-Mandir')),
    );
    expect(firstItemRect.top, lessThan(selectedItemRect.top));

    await tester.tap(
      find.byKey(const ValueKey('product-category-option-Sofa')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sofa'), findsOneWidget);

    final packageSelector = find.byKey(
      const ValueKey('product-package-selector'),
    );
    await tester.ensureVisible(packageSelector);
    await tester.pumpAndSettle();
    await tester.tap(packageSelector);
    await tester.pumpAndSettle();

    final packageItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(packageItems.map((item) => item.value), hasLength(5));
    final firstPackageRect = tester.getRect(
      find.byKey(const ValueKey('product-package-option-basic')),
    );
    expect(firstPackageRect.right, closeTo(overlayRect.right - 8, 1));
    expect(firstPackageRect.width, closeTo(180, 1));
    await tester.tap(
      find.byKey(const ValueKey('product-package-option-modern')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Modern Package'), findsOneWidget);
  });

  testWidgets('Kitchen category includes the requested kitchen options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(initialRoomCategory: 'Kitchen'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    const kitchenOptions = [
      'Upper Cabinet',
      'Shutter',
      'Crockery Set',
      'Slim Slider',
      'Sitting Counter',
      'Sliding Door',
    ];
    final categoryItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(
      categoryItems.map((item) => item.value),
      containsAll(kitchenOptions),
    );
    for (final option in kitchenOptions) {
      expect(EstimatorRoomCategories.roomForCategory(option), 'Kitchen');
    }
  });

  testWidgets('Bedroom category includes the requested bedroom options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(initialRoomCategory: 'Bedroom'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    const bedroomOptions = [
      'Bed',
      'Bed with Full Height Wardrobe',
      'Wallpaper',
      'Side Table',
      'Dressing Table',
      'Study Table',
      'Wardrobe',
      'Ceiling',
      'AC Panelling',
    ];
    final categoryItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(
      categoryItems.map((item) => item.value),
      containsAll(bedroomOptions),
    );
    final bedroomCategories =
        EstimatorRoomCategories.categoriesByRoom['Bedroom']!;
    for (final option in bedroomOptions) {
      expect(bedroomCategories, contains(option.toLowerCase()));
    }
  });

  testWidgets('Bathroom category includes the requested washroom options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(initialRoomCategory: 'Bathroom'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    const bathroomOptions = [
      'Common Washroom',
      'Sliding Glass',
      'Master Washroom',
    ];
    final categoryItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(
      categoryItems.map((item) => item.value),
      containsAll(bathroomOptions),
    );
    final bathroomCategories =
        EstimatorRoomCategories.categoriesByRoom['Bathroom']!;
    for (final option in bathroomOptions) {
      expect(bathroomCategories, contains(option.toLowerCase()));
    }
  });

  testWidgets('Other category includes the requested additional options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(
          home: AddEstimatorProductScreen(initialRoomCategory: 'Others'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categorySelector = find.byKey(
      const ValueKey('product-category-selector'),
    );
    await tester.ensureVisible(categorySelector);
    await tester.pumpAndSettle();
    await tester.tap(categorySelector);
    await tester.pumpAndSettle();

    const otherOptions = [
      'Grass',
      'Chair',
      'Swing',
      'Ceiling',
      'Painting',
      'Wallpaper',
      'Shoe Rack',
      'Panelling/Decorative',
      'Safety Door',
    ];
    final categoryItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    expect(categoryItems.map((item) => item.value), containsAll(otherOptions));
    final otherCategories = EstimatorRoomCategories.categoriesByRoom['Others']!;
    for (final option in otherOptions) {
      expect(otherCategories, contains(option.toLowerCase()));
    }
  });

  testWidgets('Admin can select package and category and enter item details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _TestProfileViewModel(UserRole.admin),
          ),
        ],
        child: const MaterialApp(home: AddEstimatorProductScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create a product listing'), findsNothing);
    expect(find.byTooltip('Manage existing products'), findsNothing);
    expect(find.text('Product images'), findsOneWidget);
    expect(find.text('Package aur category'), findsOneWidget);
    expect(find.text('Product details'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Product name'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Price (₹)'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('Height'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Other details (optional)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Material (optional)'), findsOneWidget);
    expect(find.text('Other details (optional)'), findsOneWidget);
    expect(find.text('Add Image'), findsOneWidget);
    expect(find.textContaining('Select up to 10 images'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Package'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Package aur category'), findsOneWidget);
    expect(find.text('Package'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save item'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save item'), findsOneWidget);
  });

  test('other details survive product serialization', () {
    final product = Product(
      id: 'product-1',
      name: 'TV unit',
      category: 'TV Unit',
      price: 18000,
      image: '',
      otherDetails: 'Wall mounted',
    );

    expect(Product.fromMap(product.toMap()).otherDetails, 'Wall mounted');
    expect(
      product.copyWith(otherDetails: 'Freestanding').otherDetails,
      'Freestanding',
    );
  });
}

class _TestProfileViewModel extends ProfileViewModel {
  _TestProfileViewModel(this.role);

  final UserRole role;

  @override
  ProfileState build() => ProfileState(
    userProfile: UserProfile(uid: 'test-user', name: 'Test User', role: role),
  );
}

class _LiveCategoryEstimatorRepository extends EstimatorRepository {
  @override
  Stream<List<Product>> watchEstimatorProducts() async* {
    yield [
      ...Product.estimatorProducts,
      Product(
        id: 'custom-kitchen-option',
        name: 'Custom kitchen item',
        category: 'Custom Kitchen Option',
        price: 100,
        image: '',
        packageId: 'basic',
      ),
    ];
  }
}
