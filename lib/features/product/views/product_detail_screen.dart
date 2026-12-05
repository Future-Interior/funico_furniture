import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/product.dart';
import '../../../shared/widgets/product_card.dart';
import '../../estimator/viewmodels/estimator_viewmodel.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../wishlist/viewmodels/wishlist_viewmodel.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({required this.product, super.key});

  final Product product;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  late final PageController _pageController;
  int _selectedImage = 0;
  int _selectedColorIndex = 0;
  int _quantity = 1;
  bool _isDescriptionExpanded = false;

  static const List<int> _defaultColors = [
    0xFFA0624A, // Brown
    0xFF5C6F84, // Slate
    0xFF9C27B0, // Purple
    0xFF0FB5A6, // Teal
    0xFF4A148C, // Indigo
    0xFF2962FF, // Royal Blue
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<String> get _images {
    final images = widget.product.images.isNotEmpty
        ? widget.product.images
        : [widget.product.image];
    return images.toSet().toList();
  }

  List<int> get _colors {
    if (widget.product.colors.isNotEmpty) {
      return widget.product.colors;
    }
    return _defaultColors;
  }

  String get _description {
    if (widget.product.description.isNotEmpty) {
      return widget.product.description;
    }
    return 'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.';
  }

  String get _soldCountText {
    if (widget.product.soldCount >= 1000) {
      final k = widget.product.soldCount / 1000;
      final formatted = k.toStringAsFixed(k.truncateToDouble() == k ? 0 : 1);
      return '${formatted}k sold';
    }
    if (widget.product.soldCount > 0) {
      return '${widget.product.soldCount} sold';
    }
    return '1.5k sold';
  }

  String get _reviewsText {
    final rating = widget.product.rating > 0
        ? widget.product.rating.toStringAsFixed(1)
        : '4.7';
    final reviewsCount = widget.product.soldCount > 0
        ? widget.product.soldCount
        : 4529;
    final formattedReviews = reviewsCount >= 1000
        ? '${(reviewsCount ~/ 1000)},${(reviewsCount % 1000).toString().padLeft(3, '0')}'
        : '$reviewsCount';
    return '$rating ($formattedReviews reviews)';
  }

  Future<void> _handleAddToCart(BuildContext context) async {
    final colorsList = _colors;
    final selectedColor =
        colorsList.isNotEmpty && _selectedColorIndex < colorsList.length
        ? colorsList[_selectedColorIndex]
        : null;

    try {
      await ProviderScope.containerOf(context, listen: false)
          .read(cartViewModelProvider.notifier)
          .addToCart(
            widget.product,
            quantity: _quantity,
            selectedColor: selectedColor,
          );
    } catch (error, stackTrace) {
      debugPrint('Failed to add product to cart: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this item to your cart.')),
      );
      return;
    }

    if (!context.mounted) return;
    try {
      context.push(AppRoutes.cart);
    } catch (_) {
      // Graceful fallback when GoRouter is absent in widget tests
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final wishlist = ref.watch(wishlistViewModelProvider);
    final isFavorite = wishlist.contains(product.id);
    final images = _images;
    final colorsList = _colors;
    final description = _description;
    final estimatorSofaProducts = product.category.toLowerCase() == 'sofa'
        ? ref.watch(
            estimatorViewModelProvider.select(
              (state) => state.estimatorProducts,
            ),
          )
        : const <Product>[];
    final sofaOptions =
        (estimatorSofaProducts.isEmpty
                ? Product.estimatorProducts
                : estimatorSofaProducts)
            .where((option) => option.category.trim().toLowerCase() == 'sofa')
            .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Image Hero Carousel
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: double.infinity,
                      height: 330,
                      color: AppColors.card,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: images.length,
                        onPageChanged: (index) {
                          setState(() => _selectedImage = index);
                        },
                        itemBuilder: (context, index) => GestureDetector(
                          onTap: () => _showImageViewer(index),
                          child: _buildImage(images[index], fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Page Indicator Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      images.length > 1 ? images.length : 3,
                      (index) {
                        final isSelected = images.length > 1
                            ? index == _selectedImage
                            : index == 0;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: isSelected ? 24 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Title and Favorite Icon
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 24,
                              ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFavorite
                              ? AppColors.error
                              : AppColors.textPrimary,
                          size: 26,
                        ),
                        tooltip: 'Favorite',
                        onPressed: () => ref
                            .read(wishlistViewModelProvider.notifier)
                            .toggle(product),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (product.packageTitle.isNotEmpty) ...[
                    Text(
                      product.packageTitle,
                      key: const ValueKey('product-package-title'),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  // Sold Count Badge & Rating
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          _soldCountText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _reviewsText,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Timeline Button Tile
                  InkWell(
                    key: const ValueKey('product-timeline-button'),
                    onTap: () => context.push(
                      AppRoutes.productTimeline,
                      extra: widget.product,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.access_time_filled_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Timeline',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.product.timeline.isNotEmpty
                                      ? 'Step-by-step production timeline (${widget.product.timeline.length} steps)'
                                      : 'View step-by-step production timeline & days',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isDescriptionExpanded = !_isDescriptionExpanded;
                      });
                    },
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(
                            text: _isDescriptionExpanded
                                ? description
                                : (description.length > 115
                                      ? '${description.substring(0, 115)}... '
                                      : description),
                          ),
                          if (description.length > 115)
                            TextSpan(
                              text: _isDescriptionExpanded
                                  ? ' view less'
                                  : 'view more...',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Color Swatches
                  const Text(
                    'Color',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: colorsList.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final colorVal = colorsList[index];
                        final isSelected = index == _selectedColorIndex;
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: 'Select color ${index + 1}',
                          child: InkWell(
                            onTap: () {
                              setState(() => _selectedColorIndex = index);
                            },
                            borderRadius: BorderRadius.circular(22),
                            splashColor: Color(colorVal)
                                .withValues(alpha: 0.35),
                            child: AnimatedContainer(
                              key: ValueKey('color-swatch-$index'),
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.textPrimary
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Color(colorVal),
                                  shape: BoxShape.circle,
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: Color(colorVal)
                                                .withValues(alpha: 0.45),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: isSelected
                                    ? const Center(
                                        child: Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Quantity
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.remove, size: 18),
                              color: _quantity > 1
                                  ? AppColors.textPrimary
                                  : AppColors.textHint,
                              onPressed: _quantity > 1
                                  ? () => setState(() => _quantity--)
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                '$_quantity',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.add, size: 18),
                              color: AppColors.textPrimary,
                              onPressed: () => setState(() => _quantity++),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (product.category.toLowerCase() == 'sofa' &&
                      sofaOptions.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      'Sofa options',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      key: const ValueKey('sofa-options-list'),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sofaOptions.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 18,
                            childAspectRatio: 0.68,
                          ),
                      itemBuilder: (context, index) {
                        final option = sofaOptions[index];
                        return ProductCard(
                          key: ValueKey('sofa-option-${option.id}'),
                          product: option,
                          onTap: () => context.push(
                            AppRoutes.productDetails,
                            extra: option,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total price',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.inRupees(product.price * _quantity),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _handleAddToCart(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.shopping_bag_rounded, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Add to Cart',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String image, {BoxFit fit = BoxFit.cover}) {
    const fallback = Center(
      child: Icon(Icons.chair_outlined, size: 72, color: AppColors.textHint),
    );
    if (image.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: image,
        fit: fit,
        fadeInDuration: Duration.zero,
        memCacheWidth: 1200,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      );
    }
    return Image.asset(image, fit: fit, errorBuilder: (_, _, _) => fallback);
  }

  void _showImageViewer(int initialIndex) {
    final images = _images;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            PageView.builder(
              controller: PageController(initialPage: initialIndex),
              itemCount: images.length,
              itemBuilder: (context, index) => Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: _buildImage(images[index], fit: BoxFit.contain),
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              tooltip: 'Close image',
            ),
          ],
        ),
      ),
    );
  }
}
