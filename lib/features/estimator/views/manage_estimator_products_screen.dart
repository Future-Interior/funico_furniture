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
import '../repositories/estimator_repository.dart';
import '../viewmodels/estimator_viewmodel.dart';

class ManageEstimatorProductsScreen extends ConsumerStatefulWidget {
  const ManageEstimatorProductsScreen({super.key});

  @override
  ConsumerState<ManageEstimatorProductsScreen> createState() =>
      _ManageEstimatorProductsScreenState();
}

class _ManageEstimatorProductsScreenState
    extends ConsumerState<ManageEstimatorProductsScreen> {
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
      builder: (dialogContext) => _EditEstimatorProductDialog(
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
    final profile = ref.watch(profileViewModelProvider);
    final role = profile.userProfile?.role;
    if (role == null && profile.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (role?.isStaff != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage Products')),
        body: const Center(
          child: Text('Is screen ko kholne ki permission nahi hai.'),
        ),
      );
    }

    final products = ref.watch(estimatorViewModelProvider).estimatorProducts;
    final query = _query.trim().toLowerCase();
    final filteredProducts = products.where((product) {
      if (query.isEmpty) return true;
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.packageTitle.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Manage Products',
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
                      key: const ValueKey('manage-product-search'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      hintText: 'Search name, category or package',
                      autofocus: true,
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    _isSearchOpen ? 14 : 16,
                    18,
                    8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Catalog items',
                          style: GoogleFonts.urbanist(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${filteredProducts.length} items',
                        style: GoogleFonts.urbanist(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredProducts.isEmpty
                      ? Center(
                          child: Text(
                            query.isEmpty
                                ? 'No products available.'
                                : 'No matching products found.',
                            style: GoogleFonts.urbanist(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filteredProducts.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _productTile(filteredProducts[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _productTile(Product product) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE2DA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 70,
              height: 70,
              child: _productImage(product),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${product.packageTitle} · ${product.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${_formatPrice(product.price)}',
                  style: GoogleFonts.urbanist(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (product.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    product.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.urbanist(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Edit ${product.name}',
            onPressed: () => _editProduct(product),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.primary,
              backgroundColor: AppColors.accentLight,
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }

  Widget _productImage(Product product) {
    final image = product.image.isNotEmpty
        ? product.image
        : product.images.isNotEmpty
        ? product.images.first
        : '';
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: image,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => _imagePlaceholder(),
        placeholder: (_, _) => _imagePlaceholder(),
      );
    }
    if (image.isNotEmpty) {
      return Image.asset(
        image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _imagePlaceholder(),
      );
    }
    return _imagePlaceholder();
  }

  Widget _imagePlaceholder() {
    return const ColoredBox(
      color: Color(0xFFFFF4EC),
      child: Icon(Icons.chair_alt_outlined, color: AppColors.primary, size: 28),
    );
  }

  String _formatPrice(double price) => price == price.roundToDouble()
      ? price.toInt().toString()
      : price.toStringAsFixed(2);
}

class _EditEstimatorProductDialog extends StatefulWidget {
  const _EditEstimatorProductDialog({
    required this.product,
    required this.onSave,
  });

  final Product product;
  final Future<bool> Function(Product product) onSave;

  @override
  State<_EditEstimatorProductDialog> createState() =>
      _EditEstimatorProductDialogState();
}

class _EditEstimatorProductDialogState
    extends State<_EditEstimatorProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _priceController = TextEditingController(
      text: _formatProductPrice(widget.product.price),
    );
    _descriptionController = TextEditingController(
      text: widget.product.description,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final saved = await widget.onSave(
      widget.product.copyWith(
        name: _nameController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        description: _descriptionController.text.trim(),
      ),
    );
    if (mounted && !saved) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Edit product',
        style: GoogleFonts.urbanist(fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('edit-product-name'),
                  controller: _nameController,
                  enabled: !_isSaving,
                  decoration: _editProductInputDecoration('Product name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Product name is required'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('edit-product-price'),
                  controller: _priceController,
                  enabled: !_isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _editProductInputDecoration('Price (₹)'),
                  validator: (value) {
                    final price = double.tryParse(value?.trim() ?? '');
                    if (price == null || price < Product.minimumPrice) {
                      return 'Enter a price of at least ₹${Product.minimumPrice.toInt()}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('edit-product-description'),
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 4,
                  decoration: _editProductInputDecoration('Description'),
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
}

InputDecoration _editProductInputDecoration(String label) {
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
