import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:funica/core/router/app_router.dart';
import 'package:funica/core/utils/formatters.dart';
import 'package:funica/features/cart/repositories/cart_repository.dart';
import 'package:funica/features/cart/viewmodels/cart_viewmodel.dart';
import 'package:funica/features/cart/views/cart_screen.dart';
import 'package:funica/features/checkout/views/checkout_screen.dart';
import 'package:funica/features/checkout/viewmodels/checkout_viewmodel.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/features/product/views/product_detail_screen.dart';
import 'package:funica/shared/models/cart_item.dart';
import 'package:funica/shared/models/product.dart';

class _TestProfileViewModel extends ProfileViewModel {
  @override
  ProfileState build() => const ProfileState();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('formats amounts as Indian rupees', () {
    expect(CurrencyFormatter.inRupees(399), '₹399');
    expect(CurrencyFormatter.inRupees(18500), '₹18,500');
    expect(CurrencyFormatter.inRupees(1234567), '₹12,34,567');
  });

  test('keeps catalog product prices above the minimum', () {
    expect(
      [
        ...Product.sofaOptions,
        ...Product.sampleProducts,
      ].every((product) => product.price >= Product.minimumPrice),
      isTrue,
    );

    final firestoreProduct = Product.fromMap({
      'id': 'mapped-product',
      'price': 500,
    });
    expect(firestoreProduct.price, Product.minimumPrice);
  });

  group('CartRepository and CartViewModel', () {
    test('adds items and calculates total price correctly', () async {
      final repository = CartRepositoryImpl();
      final container = ProviderContainer(
        overrides: [cartRepositoryProvider.overrideWithValue(repository)],
      );

      final viewModel = container.read(cartViewModelProvider.notifier);
      final product = Product.sampleProducts.first;

      // Initial state
      expect(container.read(cartViewModelProvider).items, isEmpty);
      expect(container.read(cartViewModelProvider).codes, hasLength(3));
      expect(container.read(cartViewModelProvider).total, 0.0);

      // Add to cart with quantity 2
      await viewModel.addToCart(
        product,
        quantity: 2,
        selectedColor: 0xFFA0624A,
      );
      var state = container.read(cartViewModelProvider);
      expect(state.items.length, 1);
      expect(state.items.first.quantity, 2);
      expect(state.items.first.totalPrice, product.price * 2);
      expect(state.total, product.price * 2);
      expect(viewModel.isInCart(product.id), isTrue);

      // Add same product and color again -> quantity increments
      await viewModel.addToCart(
        product,
        quantity: 1,
        selectedColor: 0xFFA0624A,
      );
      state = container.read(cartViewModelProvider);
      expect(state.items.length, 1);
      expect(state.items.first.quantity, 3);
      expect(state.total, product.price * 3);

      // Update quantity
      await viewModel.updateQuantity(state.items.first.id, 5);
      state = container.read(cartViewModelProvider);
      expect(state.items.first.quantity, 5);

      // Remove from cart
      await viewModel.removeFromCart(state.items.first.id);
      state = container.read(cartViewModelProvider);
      expect(state.items, isEmpty);
      expect(state.total, 0.0);
    });

    test(
      'keeps products in separate codes and supports creating more codes',
      () async {
        final repository = CartRepositoryImpl();
        final container = ProviderContainer(
          overrides: [cartRepositoryProvider.overrideWithValue(repository)],
        );
        addTearDown(container.dispose);
        final viewModel = container.read(cartViewModelProvider.notifier);
        final product = Product.sampleProducts.first;

        await viewModel.addToCart(product, quantity: 2);
        await viewModel.selectCode('code_2');
        await viewModel.addToCart(product, quantity: 1);
        await viewModel.selectCode('code_1');

        var state = container.read(cartViewModelProvider);
        expect(state.items, hasLength(2));
        expect(state.selectedCodeItems.single.quantity, 2);
        expect(state.subtotal, product.price * 2);

        final customCode = await viewModel.createCode('Bedroom');
        expect(customCode.name, 'Bedroom');
        expect(container.read(cartViewModelProvider).codes, hasLength(4));
        await viewModel.addToCart(product, codeId: customCode.id);
        state = container.read(cartViewModelProvider);
        expect(state.selectedCodeId, customCode.id);
        expect(state.selectedCodeItems.single.codeId, customCode.id);
        expect(state.selectedCodeItems.single.quantity, 1);
      },
    );

    test(
      'restores cart items, quantities, codes, and selection after restart',
      () async {
        final firstContainer = ProviderContainer();
        final product = Product.sampleProducts.first;
        final firstViewModel = firstContainer.read(
          cartViewModelProvider.notifier,
        );
        await firstViewModel.addToCart(product, quantity: 3);
        final bedroomCode = await firstViewModel.createCode('Bedroom');
        await firstViewModel.addToCart(
          product,
          quantity: 2,
          codeId: bedroomCode.id,
        );
        firstContainer.dispose();

        final restartedContainer = ProviderContainer();
        addTearDown(restartedContainer.dispose);
        final restartedViewModel = restartedContainer.read(
          cartViewModelProvider.notifier,
        );
        await restartedViewModel.initialized;

        final restored = restartedContainer.read(cartViewModelProvider);
        expect(restored.items, hasLength(2));
        expect(restored.items.map((item) => item.quantity), [3, 2]);
        expect(restored.codes.map((code) => code.name), contains('Bedroom'));
        expect(restored.selectedCodeId, bedroomCode.id);
      },
    );

    test('checkout removes only the ordered items from the cart', () async {
      final cartRepository = CartRepositoryImpl();
      final container = ProviderContainer(
        overrides: [
          cartRepositoryProvider.overrideWithValue(cartRepository),
          profileViewModelProvider.overrideWith(_TestProfileViewModel.new),
        ],
      );
      addTearDown(container.dispose);

      final products = Product.sampleProducts.take(2).toList();
      final cartViewModel = container.read(cartViewModelProvider.notifier);
      for (final product in products) {
        await cartViewModel.addToCart(product);
      }

      final cartItems = container.read(cartViewModelProvider).selectedCodeItems;
      final orderedItem = cartItems.first;
      await container
          .read(checkoutViewModelProvider.notifier)
          .confirmOrder(
            cartItems: [orderedItem],
            subtotal: orderedItem.totalPrice,
          );

      expect(
        container.read(cartViewModelProvider).items.map((item) => item.id),
        [cartItems.last.id],
      );
    });
  });

  group('ProductDetailScreen Add to Cart UI', () {
    testWidgets(
      'renders ProductDetailScreen with Add to Cart and adjusts quantity',
      (tester) async {
        final product = Product.sampleProducts.first;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(home: ProductDetailScreen(product: product)),
          ),
        );
        await tester.pumpAndSettle();

        // Verify product name and Add to Cart button are present
        expect(find.text(product.name), findsOneWidget);
        expect(find.text('Add to Cart'), findsOneWidget);
        expect(find.text('Total price'), findsOneWidget);
        expect(find.text('Quantity'), findsOneWidget);
        expect(find.text('Color'), findsOneWidget);
        expect(find.text('Description'), findsOneWidget);
        expect(find.text('₹1,600'), findsWidgets);

        // Initial quantity is 1
        expect(find.text('1'), findsOneWidget);

        // Scroll to '+' button to ensure visible and tap
        await tester.ensureVisible(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);

        // Tap 'Add to Cart' (in bottomNavigationBar)
        await tester.tap(find.text('Add to Cart'));
        await tester.pumpAndSettle();

        // No View Cart SnackBar popup appears
        expect(find.text('View Cart'), findsNothing);
      },
    );

    testWidgets('Adding an estimator product opens Cart with that product', (
      tester,
    ) async {
      final product = Product.estimatorProducts.firstWhere(
        (item) => item.id == 'basic-tv-unit',
      );
      final router = GoRouter(
        initialLocation: '/product',
        routes: [
          GoRoute(
            path: '/product',
            builder: (_, _) => ProductDetailScreen(product: product),
          ),
          GoRoute(path: AppRoutes.cart, builder: (_, _) => const CartScreen()),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cartRepositoryProvider.overrideWithValue(CartRepositoryImpl()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add to Cart'));
      await tester.tap(find.text('Add to Cart'));
      await tester.pumpAndSettle();

      expect(find.text('My Cart'), findsOneWidget);
      expect(find.text(product.name), findsOneWidget);
      expect(find.text(product.packageTitle), findsOneWidget);
    });

    testWidgets('CartScreen shows items and empty state', (tester) async {
      final container = ProviderContainer();
      final product = Product.sampleProducts.first;

      // Initially empty
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: CartScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Cart is Empty'), findsOneWidget);
      expect(find.text('Start Shopping'), findsOneWidget);

      // Add item to cart
      await container
          .read(cartViewModelProvider.notifier)
          .addToCart(product, quantity: 2);
      await tester.pumpAndSettle();

      // CartScreen shows the item, summary, and purchase action.
      expect(find.text('Your Cart is Empty'), findsNothing);
      expect(find.text(product.name), findsOneWidget);
      expect(find.text('Buy Now'), findsOneWidget);
      expect(find.text('Buy this item'), findsOneWidget);
      expect(find.text('Subtotal'), findsOneWidget);
      expect(find.text('Dynamic Cost (Delivery & Fitting)'), findsOneWidget);
      expect(find.text('Promo Discount'), findsOneWidget);
      expect(find.text('Total Amount'), findsOneWidget);
      expect(find.text('10% Add code'), findsOneWidget);
      expect(find.text('₹3,200'), findsOneWidget);
      expect(find.text('₹4,080'), findsOneWidget);
      final cartItem = container.read(cartViewModelProvider).items.first;
      final cartCard = find.byKey(ValueKey('cart-item-card-${cartItem.id}'));
      expect(tester.getSize(cartCard).height, lessThan(150));
      final quantityControl = find.byKey(
        ValueKey('cart-quantity-control-${cartItem.id}'),
      );
      expect(tester.getSize(quantityControl).height, 28);
      final deleteControl = find.byKey(
        ValueKey('cart-remove-button-${cartItem.id}'),
      );
      expect(tester.getSize(deleteControl), const Size(30, 30));
      expect(find.byTooltip('Remove item'), findsOneWidget);
    });

    testWidgets('buying one cart item checks out only that item', (
      tester,
    ) async {
      final cartRepository = CartRepositoryImpl();
      final container = ProviderContainer(
        overrides: [cartRepositoryProvider.overrideWithValue(cartRepository)],
      );
      addTearDown(container.dispose);

      final products = Product.sampleProducts.take(2).toList();
      final cartViewModel = container.read(cartViewModelProvider.notifier);
      for (final product in products) {
        await cartViewModel.addToCart(product);
      }

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/checkout',
            builder: (context, state) => CheckoutScreen(
              checkoutItems: state.extra is List<CartItem>
                  ? state.extra as List<CartItem>
                  : null,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buy this item').first);
      await tester.pumpAndSettle();

      expect(find.text('Order List (1 Items)'), findsOneWidget);
      expect(find.text(products.first.name), findsOneWidget);
      expect(find.text(products.last.name), findsNothing);
      expect(container.read(cartViewModelProvider).items, hasLength(2));
    });
  });
}
