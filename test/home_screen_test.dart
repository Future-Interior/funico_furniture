import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:funica/core/router/app_router.dart';
import 'package:funica/features/estimator/views/add_estimator_product_screen.dart';
import 'package:funica/features/cart/viewmodels/cart_viewmodel.dart';
import 'package:funica/features/home/views/home_screen.dart';
import 'package:funica/features/home/views/main_shell_screen.dart';
import 'package:funica/features/help/views/help_center_screen.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/shared/enums/user_role.dart';
import 'package:funica/shared/models/product.dart';
import 'package:funica/shared/models/user.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Cart navigation tab shows the number of items in the cart', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: MainShellScreen(
            currentLocation: '/estimator',
            child: SizedBox.shrink(),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('cart-count-badge')), findsNothing);
    for (var count = 1; count <= 3; count++) {
      await container
          .read(cartViewModelProvider.notifier)
          .addToCart(
            Product(
              id: 'badge-product-$count',
              name: 'Badge Product $count',
              category: 'Furniture',
              price: 1800,
              image: '',
            ),
          );
      await tester.pump();

      expect(find.text('$count'), findsOneWidget);
    }
  });

  testWidgets(
    'HomeScreen renders with top bar and hero banner above special offers',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: HomeScreen())),
      );

      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Verify Brand Top Bar
      expect(find.text('Future Interior'), findsOneWidget);
      expect(find.text('INTERIOR SOLUTIONS'), findsOneWidget);
      expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

      // Verify Hero Banner above Special Offers
      expect(find.text('Design Your\nDream Space'), findsOneWidget);
      expect(find.text('Modern | Functional | Timeless'), findsOneWidget);
      expect(find.text('Explore Designs'), findsOneWidget);

      // Verify room categories above Special Offers
      expect(find.text('Hall'), findsOneWidget);
      expect(find.text('Kitchen'), findsOneWidget);
      expect(find.text('Bedroom'), findsOneWidget);
      expect(find.text('Bathroom'), findsOneWidget);
      expect(find.text('Others'), findsOneWidget);
      expect(find.text('Basic'), findsNothing);
      expect(find.text('Deluxe'), findsNothing);
      expect(find.text('Modern'), findsNothing);

      // Verify Special Offers is removed from home screen
      expect(find.text('Special Offers'), findsNothing);

      // Verify relative vertical position: Hero banner < room categories
      final heroLocation = tester.getTopLeft(
        find.text('Design Your\nDream Space'),
      );
      final roomCategoryLocation = tester.getTopLeft(find.text('Hall'));
      expect(heroLocation.dy, lessThan(roomCategoryLocation.dy));

      // Tap Kitchen category
      await tester.tap(find.text('Kitchen'));
      await tester.pumpAndSettle();
      expect(find.text('Kitchen'), findsOneWidget);
    },
  );

  testWidgets('Home drawer logout asks for confirmation', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Account & Settings'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out?'), findsNothing);
  });

  testWidgets('Home drawer Add Item is limited to admin and super admin', (
    tester,
  ) async {
    for (final role in [
      UserRole.customer,
      UserRole.admin,
      UserRole.superAdmin,
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(role),
          overrides: [
            profileViewModelProvider.overrideWith(
              () => _HomeRoleProfileViewModel(role),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Add Item'),
        role.isStaff ? findsOneWidget : findsNothing,
      );

      if (role.isStaff) {
        expect(find.text('Add List coming soon'), findsNothing);
      } else {
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Home drawer refreshes role before checking Add Item access', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _HomeRoleProfileViewModel(
              UserRole.customer,
              refreshToRole: UserRole.admin,
            ),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);
  });

  testWidgets('Admin can open the Add Item screen from the home drawer', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.addItem,
          builder: (_, _) => const AddEstimatorProductScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileViewModelProvider.overrideWith(
            () => _HomeRoleProfileViewModel(UserRole.admin),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();

    expect(find.text('Product details'), findsOneWidget);
  });

  testWidgets('HelpCenterScreen renders with warm theme', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HelpCenterScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Help Center'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Contact Us'), findsOneWidget);
    expect(find.text('Search FAQ...'), findsOneWidget);

    // Tap on Contact Us tab
    await tester.tap(find.text('Contact Us'));
    await tester.pumpAndSettle();

    expect(find.text('Customer Service'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
  });
}

class _HomeRoleProfileViewModel extends ProfileViewModel {
  _HomeRoleProfileViewModel(this.role, {this.refreshToRole});

  final UserRole role;
  final UserRole? refreshToRole;

  @override
  ProfileState build() => ProfileState(
    userProfile: UserProfile(uid: 'test-user', name: 'Test User', role: role),
  );

  @override
  Future<void> refreshProfile() async {
    final updatedRole = refreshToRole;
    if (updatedRole == null) return;
    state = state.copyWith(
      userProfile: UserProfile(
        uid: 'test-user',
        name: 'Test User',
        role: updatedRole,
      ),
    );
  }
}
