import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/product.dart';
import '../../../shared/widgets/inline_search_bar.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';
import '../models/estimator_model.dart';
import '../models/estimator_room_categories.dart';
import '../repositories/estimator_repository.dart';
import '../viewmodels/estimator_viewmodel.dart';
import '../../wishlist/viewmodels/wishlist_viewmodel.dart';

class AddEstimatorProductCatalogScreen extends ConsumerStatefulWidget {
  const AddEstimatorProductCatalogScreen({super.key});

  @override
  ConsumerState<AddEstimatorProductCatalogScreen> createState() =>
      _AddEstimatorProductCatalogScreenState();
}

class _AddEstimatorProductCatalogScreenState
    extends ConsumerState<AddEstimatorProductCatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _isSearchOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearchOpen) {
        _searchController.clear();
        _query = '';
        _isSearchOpen = false;
      } else {
        _isSearchOpen = true;
      }
    });
  }

  Future<void> _editProduct(Product product) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _EditCatalogProductDialog(
        product: product,
        onSave: (updatedProduct) => _saveProduct(dialogContext, updatedProduct),
      ),
    );
  }

  Future<bool> _saveProduct(BuildContext dialogContext, Product product) async {
    try {
      await ref
          .read(estimatorRepositoryProvider)
          .updateEstimatorProduct(product);
      if (!mounted || !dialogContext.mounted) return false;
      Navigator.of(dialogContext).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Product details updated.')));
      return true;
    } catch (error, stackTrace) {
      debugPrint('Could not update estimator product: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Product could not be updated. Check Firebase permissions and try again.',
          ),
        ),
      );
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final profile = ref.watch(profileViewModelProvider);
    final role = profile.userProfile?.role;
    if (role == null && profile.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (role?.isStaff != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Item')),
        body: const Center(
          child: Text('Is screen ko kholne ki permission nahi hai.'),
        ),
      );
    }

    final state = ref.watch(estimatorViewModelProvider);
    final packages = state.packages.isNotEmpty
        ? state.packages
        : PackageConfig.allPackages;
    final products = state.estimatorProducts.isNotEmpty
        ? state.estimatorProducts
        : Product.estimatorProducts;
    final query = _query.trim().toLowerCase();
    final visiblePackages = packages.where((package) {
      if (query.isEmpty) return true;
      return package.title.toLowerCase().contains(query) ||
          products.any(
            (product) =>
                product.packageId.toLowerCase() == package.id.toLowerCase() &&
                _matchesQuery(product, query),
          );
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Add Item',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
              size: 24,
              color: AppColors.textPrimary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            tooltip: _isSearchOpen ? 'Close search' : 'Search',
            onPressed: _toggleSearch,
          ),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 24,
                  color: AppColors.textPrimary,
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 38),
            tooltip: 'More Options',
            color: AppColors.surface,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            onSelected: (value) {
              switch (value) {
                case 'cart':
                  context.go(AppRoutes.cart);
                case 'wishlist':
                  context.push(AppRoutes.wishlist);
                case 'orders':
                  context.push(AppRoutes.orders);
                case 'help':
                  context.push(AppRoutes.helpCenter);
                case 'profile':
                  context.push(AppRoutes.profile);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'cart',
                child: Row(
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text('My Cart'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'wishlist',
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text('Wishlist'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'orders',
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text('Orders'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'help',
                child: Row(
                  children: [
                    Icon(
                      Icons.help_outline_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text('Help Center'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text('Profile'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                if (_isSearchOpen)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: InlineSearchBar(
                      key: const ValueKey('add-item-catalog-search'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      hintText: 'Search name, category or package',
                      autofocus: true,
                    ),
                  ),
                Expanded(
                  child: visiblePackages.isEmpty
                      ? Center(
                          child: Text(
                            'No matching products found.',
                            style: GoogleFonts.urbanist(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                              child: Text(
                                'Choose a package to view its rooms and products.',
                                style: GoogleFonts.urbanist(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            for (final package in visiblePackages)
                              _packageTile(
                                context,
                                package,
                                products,
                                query: query,
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('add-item-form-button'),
        tooltip: 'Add item',
        onPressed: () => context.push(AppRoutes.addItemForm),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.add_rounded, size: 32),
      ),
    );
  }

  Widget _packageTile(
    BuildContext context,
    PackageConfig package,
    List<Product> products, {
    required String query,
  }) {
    final packageMatches = package.title.toLowerCase().contains(query);
    final packageProducts = products
        .where(
          (product) =>
              product.packageId.toLowerCase() == package.id.toLowerCase(),
        )
        .where(
          (product) =>
              query.isEmpty || packageMatches || _matchesQuery(product, query),
        )
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ExpansionTile(
        key: ValueKey('catalog-package-${package.id}'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        leading: const CircleAvatar(
          backgroundColor: AppColors.accentLight,
          child: Icon(Icons.home_work_outlined, color: AppColors.primary),
        ),
        title: Text(
          package.title,
          style: GoogleFonts.urbanist(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${packageProducts.length} items',
          style: GoogleFonts.urbanist(color: AppColors.textSecondary),
        ),
        children: [
          for (final room in EstimatorRoomCategories.rooms)
            _roomTile(
              context,
              package,
              room,
              packageProducts,
              query: query,
              packageMatches: packageMatches,
            ),
        ],
      ),
    );
  }

  Widget _roomTile(
    BuildContext context,
    PackageConfig package,
    String room,
    List<Product> packageProducts, {
    required String query,
    required bool packageMatches,
  }) {
    final roomProducts = packageProducts
        .where(
          (product) =>
              EstimatorRoomCategories.roomForCategory(product.category) == room,
        )
        .where(
          (product) =>
              query.isEmpty || packageMatches || _matchesQuery(product, query),
        )
        .toList();

    return Card(
      margin: const EdgeInsets.only(top: 6),
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ExpansionTile(
        key: ValueKey('catalog-room-${package.id}-$room'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        title: Text(
          room,
          style: GoogleFonts.urbanist(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${roomProducts.length} items',
          style: GoogleFonts.urbanist(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        children: [
          if (roomProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'No items in this room yet.',
                  style: GoogleFonts.urbanist(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            for (final product in roomProducts) _productTile(product),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: ValueKey('catalog-add-${package.id}-$room'),
              onPressed: () => context.push(
                AppRoutes.addItemForm,
                extra: {
                  'packageId': package.id,
                  'roomCategory': room,
                  'category': _suggestedCategory(roomProducts),
                },
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add item'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _suggestedCategory(List<Product> products) {
    return products.isEmpty ? null : products.first.category;
  }

  bool _matchesQuery(Product product, String query) {
    return product.name.toLowerCase().contains(query) ||
        product.category.toLowerCase().contains(query) ||
        product.packageTitle.toLowerCase().contains(query);
  }

  Widget _productTile(Product product) {
    final wishlist = ref.watch(wishlistViewModelProvider);
    final isFavorite = wishlist.contains(product.id);
    return ListTile(
      key: ValueKey('catalog-product-${product.id}'),
      onTap: () => _editProduct(product),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _productImage(product),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () => ref
                      .read(wishlistViewModelProvider.notifier)
                      .toggle(product),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      size: 12,
                      color: isFavorite
                          ? AppColors.error
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      title: Text(
        product.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.urbanist(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        product.category,
        style: GoogleFonts.urbanist(color: AppColors.textSecondary),
      ),
      trailing: Text(
        '₹${product.price.toStringAsFixed(product.price.truncateToDouble() == product.price ? 0 : 2)}',
        style: GoogleFonts.urbanist(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _productImage(Product product) {
    if (product.image.isEmpty) {
      return const ColoredBox(
        color: AppColors.accentLight,
        child: Icon(Icons.chair_alt_outlined, color: AppColors.primary),
      );
    }
    if (product.image.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: product.image,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    }
    return Image.asset(
      product.image,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.accentLight,
        child: Icon(Icons.chair_alt_outlined, color: AppColors.primary),
      ),
    );
  }
}

class _EditCatalogProductDialog extends StatefulWidget {
  const _EditCatalogProductDialog({
    required this.product,
    required this.onSave,
  });

  final Product product;
  final Future<bool> Function(Product product) onSave;

  @override
  State<_EditCatalogProductDialog> createState() =>
      _EditCatalogProductDialogState();
}

class _EditCatalogProductDialogState extends State<_EditCatalogProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _lengthController;
  late final TextEditingController _heightController;
  late final TextEditingController _materialController;
  late final TextEditingController _otherDetailsController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final dimensions = widget.product.dimensions.replaceFirst(
      RegExp(r'^\([^)]*\)\s*'),
      '',
    );
    final dimensionParts = dimensions.split(RegExp(r'\s*[×xX]\s*'));
    _nameController = TextEditingController(text: widget.product.name);
    _priceController = TextEditingController(
      text: _formatProductPrice(widget.product.price),
    );
    _descriptionController = TextEditingController(
      text: widget.product.description,
    );
    _lengthController = TextEditingController(
      text: dimensionParts.isEmpty ? '' : dimensionParts.first.trim(),
    );
    _heightController = TextEditingController(
      text: dimensionParts.length < 2 ? '' : dimensionParts[1].trim(),
    );
    _materialController = TextEditingController(text: widget.product.material);
    _otherDetailsController = TextEditingController(
      text: widget.product.otherDetails,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _lengthController.dispose();
    _heightController.dispose();
    _materialController.dispose();
    _otherDetailsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final length = _lengthController.text.trim();
    final height = _heightController.text.trim();
    final dimensions = length.isEmpty && height.isEmpty
        ? ''
        : '(L × H) $length × $height';
    final saved = await widget.onSave(
      widget.product.copyWith(
        name: _nameController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        description: _descriptionController.text.trim(),
        dimensions: dimensions,
        material: _materialController.text.trim(),
        otherDetails: _otherDetailsController.text.trim(),
      ),
    );
    if (mounted && !saved) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Edit product details',
        style: GoogleFonts.urbanist(fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        key: const ValueKey('catalog-edit-product-image'),
                        width: 80,
                        height: 80,
                        child: _productImagePreview(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.urbanist(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.product.category} · ${widget.product.packageTitle}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.urbanist(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-name'),
                  controller: _nameController,
                  enabled: !_isSaving,
                  decoration: _catalogEditInputDecoration('Product name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Product name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-price'),
                  controller: _priceController,
                  enabled: !_isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _catalogEditInputDecoration('Price (₹)'),
                  validator: (value) {
                    final price = double.tryParse(value?.trim() ?? '');
                    if (price == null || price < Product.minimumPrice) {
                      return 'Enter a price of at least ₹${Product.minimumPrice.toInt()}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-description'),
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: _catalogEditInputDecoration('Description'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-length'),
                  controller: _lengthController,
                  enabled: !_isSaving,
                  decoration: _catalogEditInputDecoration('Length'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-height'),
                  controller: _heightController,
                  enabled: !_isSaving,
                  decoration: _catalogEditInputDecoration('Height'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-material'),
                  controller: _materialController,
                  enabled: !_isSaving,
                  decoration: _catalogEditInputDecoration('Material'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('catalog-edit-product-other-details'),
                  controller: _otherDetailsController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: _catalogEditInputDecoration('Other details'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save changes'),
        ),
      ],
    );
  }

  Widget _productImagePreview() {
    final image = widget.product.image.isNotEmpty
        ? widget.product.image
        : widget.product.images.isNotEmpty
        ? widget.product.images.first
        : '';
    if (image.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: image,
        fit: BoxFit.cover,
        placeholder: (_, _) => _productImagePlaceholder(),
        errorWidget: (_, _, _) => _productImagePlaceholder(),
      );
    }
    if (image.isNotEmpty) {
      return Image.asset(
        image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _productImagePlaceholder(),
      );
    }
    return _productImagePlaceholder();
  }

  Widget _productImagePlaceholder() {
    return const ColoredBox(
      color: AppColors.accentLight,
      child: Icon(Icons.chair_alt_outlined, color: AppColors.primary, size: 32),
    );
  }
}

InputDecoration _catalogEditInputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: const Color(0xFFFFFCFA),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

String _formatProductPrice(double price) => price == price.roundToDouble()
    ? price.toInt().toString()
    : price.toStringAsFixed(2);
