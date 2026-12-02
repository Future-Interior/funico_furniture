import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funica/features/estimator/views/add_estimator_product_screen.dart';
import 'package:funica/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:funica/shared/enums/user_role.dart';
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
    expect(find.byTooltip('Manage existing products'), findsOneWidget);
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
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Image add karein'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save item'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save item'), findsOneWidget);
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
