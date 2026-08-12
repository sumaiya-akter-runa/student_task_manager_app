import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

/// Single screen used for BOTH creating a new task and editing an existing
/// one. If [existingTask] is null -> "Add Task" mode, otherwise "Edit Task".
class AddEditTaskScreen extends StatefulWidget {
  final TaskModel? existingTask;

  const AddEditTaskScreen({super.key, this.existingTask});

  bool get isEditing => existingTask != null;

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _subjectController;

  late DateTime _dueDate;
  late TaskPriority _priority;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(text: task?.description ?? '');
    _subjectController = TextEditingController(text: task?.subject ?? '');
    _dueDate = task?.dueDate ?? DateTime.now().add(const Duration(days: 1));
    _priority = task?.priority ?? TaskPriority.medium;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final taskProvider = context.read<TaskProvider>();
    final uid = context.read<AuthProvider>().uid;

    try {
      if (widget.isEditing) {
        final updated = widget.existingTask!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          subject: _subjectController.text.trim(),
          dueDate: _dueDate,
          priority: _priority,
        );
        await taskProvider.updateTask(updated);
      } else {
        final newTask = TaskModel.newTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          subject: _subjectController.text.trim(),
          dueDate: _dueDate,
          priority: _priority,
          userId: uid ?? '',
        );
        await taskProvider.addTask(newTask);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(widget.isEditing ? 'Task updated!' : 'Task added!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save task: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Task' : 'Add Task'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomTextField(
                  controller: _titleController,
                  label: 'Task Title',
                  icon: Icons.title_rounded,
                  validator: (v) =>
                      Validators.validateNotEmpty(v, fieldName: 'Title'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _subjectController,
                  label: 'Subject',
                  icon: Icons.menu_book_rounded,
                  validator: (v) =>
                      Validators.validateNotEmpty(v, fieldName: 'Subject'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _descriptionController,
                  label: 'Description',
                  icon: Icons.description_outlined,
                  maxLines: 4,
                  validator: (v) =>
                      Validators.validateNotEmpty(v, fieldName: 'Description'),
                ),
                const SizedBox(height: 20),
                Text('Due Date', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDueDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).inputDecorationTheme.fillColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined),
                        const SizedBox(width: 12),
                        Text(DateFormat('EEEE, MMM d, yyyy').format(_dueDate)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Priority', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  children: TaskPriority.values.map((p) {
                    final isSelected = _priority == p;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(p.label),
                          selected: isSelected,
                          selectedColor: p.color.withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: isSelected ? p.color : null,
                            fontWeight: isSelected ? FontWeight.w600 : null,
                          ),
                          onSelected: (_) => setState(() => _priority = p),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 32),
                CustomButton(
                  label: widget.isEditing ? 'Update Task' : 'Add Task',
                  isLoading: _isSaving,
                  onPressed: _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
