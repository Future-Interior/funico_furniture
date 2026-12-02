import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/product.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';
import '../models/estimator_model.dart';
import '../models/estimator_room_categories.dart';
import '../repositories/estimator_repository.dart';

class AddEstimatorProductScreen extends ConsumerStatefulWidget {
  const AddEstimatorProductScreen({
    super.key,
    this.initialPackageId,
    this.initialRoomCategory,
    this.initialCategory,
  });

  final String? initialPackageId;
  final String? initialRoomCategory;
  final String? initialCategory;

  @override
  ConsumerState<AddEstimatorProductScreen> createState() =>
      _AddEstimatorProductScreenState();
}

class _AddEstimatorProductScreenState
    extends ConsumerState<AddEstimatorProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _materialController = TextEditingController();
  final _dimensionsController = TextEditingController();
  final _imagePicker = ImagePicker();
  final List<_ProductImageDraft> _images = [];

  String _packageId = PackageConfig.allPackages.first.id;
  String? _category;
  bool _isSaving = false;
  String? _errorMessage;

  List<String> get _categories {
    final categories =
        Product.estimatorProducts
            .where(
              (product) =>
                  product.packageId.toLowerCase() == _packageId.toLowerCase(),
            )
            .map((product) => product.category)
            .toSet()
            .toList()
          ..sort();
    final roomCategory = widget.initialRoomCategory;
    if (roomCategory == null) return categories;
    final roomCategories = categories
        .where(
          (category) =>
              EstimatorRoomCategories.roomForCategory(category) == roomCategory,
        )
        .toList();
    return roomCategories.isEmpty ? categories : roomCategories;
  }

  PackageConfig get _selectedPackage => PackageConfig.allPackages.firstWhere(
    (package) => package.id == _packageId,
    orElse: () => PackageConfig.allPackages.first,
  );

  @override
  void initState() {
    super.initState();
    final requestedPackageId = widget.initialPackageId;
    if (requestedPackageId != null &&
        PackageConfig.allPackages.any(
          (package) => package.id == requestedPackageId,
        )) {
      _packageId = requestedPackageId;
    }
    final categories = _categories;
    _category = categories.contains(widget.initialCategory)
        ? widget.initialCategory
        : categories.isEmpty
        ? null
        : categories.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _materialController.dispose();
    _dimensionsController.dispose();
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final usedLabels = _images
          .map((image) => image.labelController.text.trim().toLowerCase())
          .toSet();
      final defaultLabels = ['1BHK', '2BHK', '3BHK'];
      final nextLabel = defaultLabels.where(
        (label) => !usedLabels.contains(label.toLowerCase()),
      );
      setState(() {
        _images.add(
          _ProductImageDraft(
            file: file,
            bytes: bytes,
            label: nextLabel.isNotEmpty
                ? nextLabel.first
                : 'Design ${_images.length + 1}',
          ),
        );
        _errorMessage = null;
      });
    } catch (error, stackTrace) {
      debugPrint('Could not select estimator product image: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Image select nahi ho paayi. Dobara try karein.',
      );
    }
  }

  void _removeImage(_ProductImageDraft image) {
    setState(() {
      _images.remove(image);
      image.dispose();
    });
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (_images.isEmpty) {
      setState(() => _errorMessage = 'Kam se kam ek product image add karein.');
      return;
    }
    final labels = _images
        .map((image) => image.labelController.text.trim().toLowerCase())
        .toList();
    if (labels.any((label) => label.isEmpty) ||
        labels.toSet().length != labels.length) {
      setState(
        () => _errorMessage = 'Har image ka alag, non-empty label dein.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final product = Product(
        id: '',
        name: _nameController.text.trim(),
        category: _category!,
        price: double.parse(_priceController.text.trim()),
        image: '',
        description: _descriptionController.text.trim(),
        material: _materialController.text.trim(),
        dimensions: _dimensionsController.text.trim(),
        packageId: _selectedPackage.id,
        packageTitle: _selectedPackage.title,
      );
      final uploads = <EstimatorProductImageUpload>[];
      for (final image in _images) {
        uploads.add(
          EstimatorProductImageUpload(
            fileName: image.file.name,
            label: image.labelController.text.trim(),
            bytes: image.bytes,
          ),
        );
      }

      await ref
          .read(estimatorRepositoryProvider)
          .createEstimatorProduct(product: product, images: uploads);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Item add ho gaya.')));
      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      debugPrint('Could not save estimator product: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Item save nahi hua. Internet aur Firebase permissions check karein.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileViewModelProvider);
    final role = profileState.userProfile?.role;
    if (role == null && profileState.isLoading) {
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

    final categories = _categories;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Add Item',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Manage existing products',
            onPressed: () => context.push(AppRoutes.manageItems),
            icon: const Icon(Icons.inventory_2_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  _sectionCard(
                    title: 'Product images',
                    icon: Icons.photo_library_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Har image ko 1BHK, 2BHK, 3BHK ya apna label dein.',
                          style: GoogleFonts.urbanist(
                            color: const Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final image in _images) ...[
                          _imageTile(image),
                          const SizedBox(height: 10),
                        ],
                        OutlinedButton.icon(
                          onPressed: _isSaving ? null : _pickImage,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: const Text('Image add karein'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: const Color(0xFFFFF8F3),
                            side: const BorderSide(color: Color(0xFFE9B99D)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Package aur category',
                    icon: Icons.category_outlined,
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          key: const ValueKey('product-package'),
                          initialValue: _packageId,
                          isExpanded: true,
                          decoration: _inputDecoration('Package'),
                          items: PackageConfig.allPackages
                              .map(
                                (package) => DropdownMenuItem(
                                  value: package.id,
                                  child: Text(package.title),
                                ),
                              )
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _packageId = value;
                                    _category = null;
                                  });
                                },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          key: ValueKey('product-category-$_packageId'),
                          initialValue: _category,
                          isExpanded: true,
                          decoration: _inputDecoration('Product category'),
                          items: categories
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Text(category),
                                ),
                              )
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (value) => setState(() => _category = value),
                          validator: (value) =>
                              value == null ? 'Category select karein' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Product details',
                    icon: Icons.inventory_2_outlined,
                    child: Column(
                      children: [
                        _textField(
                          controller: _nameController,
                          label: 'Product name',
                          prefixIcon: Icons.chair_alt_outlined,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Product name enter karein'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _priceController,
                          label: 'Price (₹)',
                          prefixIcon: Icons.currency_rupee_rounded,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (value) {
                            final price = double.tryParse(value?.trim() ?? '');
                            if (price == null || price < Product.minimumPrice) {
                              return 'Price kam se kam ₹${Product.minimumPrice.toInt()} honi chahiye';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _descriptionController,
                          label: 'Description',
                          prefixIcon: Icons.description_outlined,
                          maxLines: 3,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Description enter karein'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _materialController,
                          label: 'Material (optional)',
                          prefixIcon: Icons.texture_outlined,
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _dimensionsController,
                          label: 'Dimensions (optional)',
                          prefixIcon: Icons.straighten_rounded,
                        ),
                      ],
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0EE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF5C4BE)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFB91C1C),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFFB91C1C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProduct,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: AppColors.primary.withValues(alpha: 0.25),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.cloud_upload_outlined),
                                const SizedBox(width: 9),
                                Text(
                                  'Save item',
                                  style: GoogleFonts.urbanist(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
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
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECE2DA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.urbanist(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    IconData? prefixIcon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isSaving,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: _inputDecoration(label, prefixIcon: prefixIcon),
    );
  }

  InputDecoration _inputDecoration(String label, {IconData? prefixIcon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, color: AppColors.textHint, size: 20),
      filled: true,
      fillColor: const Color(0xFFFFFCFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  Widget _imageTile(_ProductImageDraft image) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFA),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECE2DA)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              image.bytes,
              width: 62,
              height: 62,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: image.labelController,
              enabled: !_isSaving,
              decoration: _inputDecoration('Image label'),
            ),
          ),
          IconButton(
            tooltip: 'Remove image',
            onPressed: _isSaving ? null : () => _removeImage(image),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.error,
              backgroundColor: const Color(0xFFFFF0EE),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _ProductImageDraft {
  _ProductImageDraft({
    required this.file,
    required this.bytes,
    required String label,
  }) : labelController = TextEditingController(text: label);

  final XFile file;
  final Uint8List bytes;
  final TextEditingController labelController;

  void dispose() => labelController.dispose();
}
