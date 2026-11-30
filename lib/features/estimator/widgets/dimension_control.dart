import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

class DimensionControl extends StatelessWidget {
  const DimensionControl({
    super.key,
    required this.label,
    required this.controller,
    required this.onSwap,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onSwap;
  final ValueChanged<String> onChanged;

  Future<void> _showDimensionDialog(BuildContext context) async {
    final parts = controller.text.split(RegExp(r'\s*[×xX]\s*'));
    final heightFirst = label.trimLeft().toUpperCase().startsWith('H');
    final firstLabel = heightFirst ? 'Height' : 'Length';
    final secondLabel = heightFirst ? 'Length' : 'Height';
    final updatedValue = await showDialog<String>(
      context: context,
      builder: (_) => _DimensionEditDialog(
        firstValue: parts.isNotEmpty ? parts.first : '',
        secondValue: parts.length > 1 ? parts[1] : '',
        firstLabel: firstLabel,
        secondLabel: secondLabel,
      ),
    );
    if (updatedValue == null) return;
    controller.text = updatedValue;
    onChanged(updatedValue);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 5,
            left: 0,
            right: 0,
            bottom: 0,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: () => _showDimensionDialog(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFFCBD5E1),
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          controller.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.urbanist(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 20,
                        child: VerticalDivider(
                          width: 8,
                          thickness: 1,
                          color: Color(0xFFE2E8F0),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        height: 34,
                        child: IconButton(
                          tooltip: 'Swap dimensions',
                          onPressed: onSwap,
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.sync_rounded,
                            size: 18,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              color: Colors.white,
              child: Text(
                '($label)',
                style: GoogleFonts.urbanist(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DimensionEditDialog extends StatefulWidget {
  const _DimensionEditDialog({
    required this.firstValue,
    required this.secondValue,
    required this.firstLabel,
    required this.secondLabel,
  });

  final String firstValue;
  final String secondValue;
  final String firstLabel;
  final String secondLabel;

  @override
  State<_DimensionEditDialog> createState() => _DimensionEditDialogState();
}

class _DimensionEditDialogState extends State<_DimensionEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstController;
  late final TextEditingController _secondController;

  @override
  void initState() {
    super.initState();
    _firstController = TextEditingController(text: widget.firstValue);
    _secondController = TextEditingController(text: widget.secondValue);
  }

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const ValueKey('dimension-edit-dialog'),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        key: const ValueKey('dimension-edit-dialog-content'),
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'ENTER DIMENSIONS',
                  style: GoogleFonts.urbanist(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _dimensionInput(
                        key: ValueKey(
                          'dimension-${widget.firstLabel.toLowerCase()}-input',
                        ),
                        controller: _firstController,
                        label: widget.firstLabel,
                        autofocus: true,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 14,
                      ),
                      child: Text(
                        '×',
                        style: GoogleFonts.urbanist(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _dimensionInput(
                        key: ValueKey(
                          'dimension-${widget.secondLabel.toLowerCase()}-input',
                        ),
                        controller: _secondController,
                        label: widget.secondLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(72, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.urbanist(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      key: const ValueKey('dimension-save-button'),
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(84, 42),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: GoogleFonts.urbanist(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(
      context,
    ).pop('${_firstController.text.trim()} × ${_secondController.text.trim()}');
  }

  Widget _dimensionInput({
    required Key key,
    required TextEditingController controller,
    required String label,
    bool autofocus = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          key: key,
          controller: controller,
          autofocus: autofocus,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Enter $label' : null,
          style: GoogleFonts.urbanist(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            hintText: '8.5 ft',
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
                width: 1.2,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
                width: 1.2,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.urbanist(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
