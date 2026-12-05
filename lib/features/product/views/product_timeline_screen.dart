import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/models/product.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';
import '../repositories/product_repository.dart';

class ProductTimelineScreen extends ConsumerStatefulWidget {
  const ProductTimelineScreen({required this.product, super.key});

  final Product product;

  @override
  ConsumerState<ProductTimelineScreen> createState() =>
      _ProductTimelineScreenState();
}

class _ProductTimelineScreenState extends ConsumerState<ProductTimelineScreen> {
  late List<TimelineStep> _steps;
  double _zoomScale = 1.0;

  @override
  void initState() {
    super.initState();
    _initSteps();
  }

  void _initSteps() {
    if (widget.product.timeline.isNotEmpty) {
      _steps = List<TimelineStep>.from(widget.product.timeline);
    } else {
      // Default initial steps for demonstration/starter timeline
      _steps = [
        const TimelineStep(
          id: 'step_1',
          title: 'Design & Wood Cutting',
          description: 'Precision cutting of raw materials & board sizing.',
          numberOfDays: 1,
          numberOfWorkers: 2,
          stepOrder: 1,
        ),
        const TimelineStep(
          id: 'step_2',
          title: 'Framework & Assembly',
          description: 'Building outer frame, joinery & structural alignment.',
          numberOfDays: 3,
          numberOfWorkers: 3,
          stepOrder: 2,
        ),
        const TimelineStep(
          id: 'step_3',
          title: 'Lamination & Polishing Finish',
          description:
              'Applying surface laminate, edge banding & final polish.',
          numberOfDays: 5,
          numberOfWorkers: 2,
          stepOrder: 3,
        ),
      ];
    }
  }

  int get _totalDays => _steps.fold(0, (sum, step) => sum + step.numberOfDays);

  int get _totalWorkers =>
      _steps.fold(0, (sum, step) => sum + step.numberOfWorkers);

  @override
  Widget build(BuildContext context) {
    final userProfile = ref.watch(
      profileViewModelProvider.select((s) => s.userProfile),
    );
    final canEdit = userProfile?.role.isStaff == true;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '${widget.product.name} Timeline',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          // Zoom controls
          IconButton(
            icon: const Icon(
              Icons.zoom_out_rounded,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Zoom Out',
            onPressed: () {
              setState(() {
                _zoomScale = (_zoomScale - 0.15).clamp(0.6, 1.4);
              });
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.zoom_in_rounded,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Zoom In',
            onPressed: () {
              setState(() {
                _zoomScale = (_zoomScale + 0.15).clamp(0.6, 1.4);
              });
            },
          ),
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
              tooltip: 'Edit Timeline',
              onPressed: () => _openEditTimelineModal(context),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Summary Header Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _buildSummaryCard(),
            ),

            const SizedBox(height: 8),

            // Timeline Tree Content
            Expanded(
              child: _steps.isEmpty
                  ? _buildEmptyState()
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Transform.scale(
                        scale: _zoomScale,
                        alignment: Alignment.topCenter,
                        child: _buildTimelineTree(),
                      ),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _openEditTimelineModal(context),
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.edit_rounded, color: Colors.white),
              label: const Text(
                'Edit Timeline',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.calendar_today_rounded,
            label: 'Total Days',
            value: 'Day $_totalDays',
            color: AppColors.primary,
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          _buildStatItem(
            icon: Icons.format_list_bulleted_rounded,
            label: 'Total Steps',
            value: '${_steps.length}',
            color: Colors.orange,
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          _buildStatItem(
            icon: Icons.group_rounded,
            label: 'Workers Req.',
            value: '$_totalWorkers',
            color: Colors.teal,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.timeline_rounded, size: 64, color: AppColors.textHint),
          SizedBox(height: 12),
          Text(
            'No timeline steps defined yet.',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineTree() {
    int runningStartDay = 1;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _steps.length,
      itemBuilder: (context, index) {
        final step = _steps[index];
        final startDay = runningStartDay;
        final endDay = runningStartDay + step.numberOfDays - 1;
        runningStartDay = endDay + 1;

        final isLast = index == _steps.length - 1;
        final dayLabel = startDay == endDay
            ? 'Day $startDay'
            : 'Day $startDay - Day $endDay';

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Node & Connecting Line
            Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 3,
                    height: 90,
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
              ],
            ),
            const SizedBox(width: 14),

            // Right Step Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Day Badge & Worker Count
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            dayLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.engineering_rounded,
                                size: 14,
                                color: Colors.teal,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${step.numberOfWorkers} Workers',
                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Step Title
                    Text(
                      step.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (step.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        step.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),

                    // Step Meta
                    Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 14,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Duration: ${step.numberOfDays} Day${step.numberOfDays > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textHint,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openEditTimelineModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditTimelineModal(
        initialSteps: _steps,
        onSave: (updatedSteps) async {
          setState(() {
            _steps = updatedSteps;
          });
          try {
            await ref
                .read(productRepositoryProvider)
                .updateProductTimeline(widget.product.id, updatedSteps);

            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(
                  content: Text('Timeline updated successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } catch (e) {
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text('Failed to save timeline: $e'),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

class _EditTimelineModal extends StatefulWidget {
  const _EditTimelineModal({required this.initialSteps, required this.onSave});

  final List<TimelineStep> initialSteps;
  final ValueChanged<List<TimelineStep>> onSave;

  @override
  State<_EditTimelineModal> createState() => _EditTimelineModalState();
}

class _EditTimelineModalState extends State<_EditTimelineModal> {
  late List<TimelineStep> _editableSteps;

  @override
  void initState() {
    super.initState();
    _editableSteps = List<TimelineStep>.from(widget.initialSteps);
  }

  void _addNewStep() {
    setState(() {
      _editableSteps.add(
        TimelineStep(
          id: 'step_${DateTime.now().millisecondsSinceEpoch}',
          title: 'New Production Step',
          description: '',
          numberOfDays: 1,
          numberOfWorkers: 1,
          stepOrder: _editableSteps.length + 1,
        ),
      );
    });
  }

  void _removeStep(int index) {
    setState(() {
      _editableSteps.removeAt(index);
      for (int i = 0; i < _editableSteps.length; i++) {
        _editableSteps[i] = _editableSteps[i].copyWith(stepOrder: i + 1);
      }
    });
  }

  void _editStepDialog(int index) {
    final step = _editableSteps[index];
    final titleController = TextEditingController(text: step.title);
    final descController = TextEditingController(text: step.description);
    int nod = step.numberOfDays;
    int workers = step.numberOfWorkers;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Edit Step ${index + 1}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Step Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Days (NOD):',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: nod > 1
                                ? () => setDialogState(() => nod--)
                                : null,
                          ),
                          Text(
                            '$nod',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setDialogState(() => nod++),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Workers:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: workers > 1
                                ? () => setDialogState(() => workers--)
                                : null,
                          ),
                          Text(
                            '$workers',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setDialogState(() => workers++),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _editableSteps[index] = step.copyWith(
                      title: titleController.text.trim().isNotEmpty
                          ? titleController.text.trim()
                          : 'Step ${index + 1}',
                      description: descController.text.trim(),
                      numberOfDays: nod,
                      numberOfWorkers: workers,
                    );
                  });
                  Navigator.of(ctx).pop();
                },
                child: const Text('Save Step'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Edit Product Timeline',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
                tooltip: 'Add Step',
                onPressed: _addNewStep,
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: _editableSteps.isEmpty
                ? const Center(child: Text('Tap + to add your first step.'))
                : ReorderableListView.builder(
                    itemCount: _editableSteps.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) newIndex--;
                        final step = _editableSteps.removeAt(oldIndex);
                        _editableSteps.insert(newIndex, step);
                        for (int i = 0; i < _editableSteps.length; i++) {
                          _editableSteps[i] = _editableSteps[i].copyWith(
                            stepOrder: i + 1,
                          );
                        }
                      });
                    },
                    itemBuilder: (context, index) {
                      final step = _editableSteps[index];
                      return Container(
                        key: ValueKey(step.id),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.drag_handle_rounded,
                              color: AppColors.textHint,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${index + 1}. ${step.title}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${step.numberOfDays} Days • ${step.numberOfWorkers} Workers',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              onPressed: () => _editStepDialog(index),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              onPressed: () => _removeStep(index),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onSave(_editableSteps);
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Save Timeline',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
