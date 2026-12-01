import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/models/product.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';
import '../models/estimator_model.dart';
import '../repositories/estimator_repository.dart';

class AddEstimatorProductScreen extends ConsumerStatefulWidget {
  const AddEstimatorProductScreen({super.key});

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
    return categories;
  }

  PackageConfig get _selectedPackage => PackageConfig.allPackages.firstWhere(
    (package) => package.id == _packageId,
    orElse: () => PackageConfig.allPackages.first,
  );

  @override
  void initState() {
    super.initState();
    final categories = _categories;
    _category = categories.isEmpty ? null : categories.first;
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Item',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _sectionCard(
                    title: 'Package aur category',
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _packageId,
                          decoration: const InputDecoration(
                            labelText: 'Package',
                            border: OutlineInputBorder(),
                          ),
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
                          decoration: const InputDecoration(
                            labelText: 'Product category',
                            border: OutlineInputBorder(),
                          ),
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
                    child: Column(
                      children: [
                        _textField(
                          controller: _nameController,
                          label: 'Product name',
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Product name enter karein'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _priceController,
                          label: 'Price (₹)',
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
                        ),
                        const SizedBox(height: 14),
                        _textField(
                          controller: _dimensionsController,
                          label: 'Dimensions (optional)',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Product images',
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
                        ),
                      ],
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w600,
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
                          : const Text('Save item'),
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

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.urbanist(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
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
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _imageTile(_ProductImageDraft image) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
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
              decoration: const InputDecoration(
                labelText: 'Image label',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove image',
            onPressed: _isSaving ? null : () => _removeImage(image),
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
