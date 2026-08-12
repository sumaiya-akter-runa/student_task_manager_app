import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../utils/constants.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/task_card.dart';
import 'add_edit_task_screen.dart';

/// Shows the user's tasks with search, priority/status filters, sorting,
/// and pull-to-refresh (bonus feature).
class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) {
      // Re-attaching the stream forces a fresh read from Firestore.
      context.read<TaskProvider>().listenToTasks(uid);
    }
    await Future.delayed(const Duration(milliseconds: 600));
  }

  void _confirmDelete(BuildContext context, TaskModel task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<TaskProvider>().deleteTask(task.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Task deleted')),
              );
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          PopupMenuButton<TaskSortOption>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: (value) =>
                context.read<TaskProvider>().setSortOption(value),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: TaskSortOption.dueDateAsc,
                child: Text('Due Date (Earliest)'),
              ),
              PopupMenuItem(
                value: TaskSortOption.dueDateDesc,
                child: Text('Due Date (Latest)'),
              ),
              PopupMenuItem(
                value: TaskSortOption.priorityHighFirst,
                child: Text('Priority (High First)'),
              ),
              PopupMenuItem(
                value: TaskSortOption.newest,
                child: Text('Recently Added'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) =>
                  context.read<TaskProvider>().setSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'Search by title...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context.read<TaskProvider>().setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _FilterChip(
                  label: 'All',
                  selected: taskProvider.completionFilter == CompletionFilter.all,
                  onTap: () => context
                      .read<TaskProvider>()
                      .setCompletionFilter(CompletionFilter.all),
                ),
                _FilterChip(
                  label: 'Pending',
                  selected:
                      taskProvider.completionFilter == CompletionFilter.pending,
                  onTap: () => context
                      .read<TaskProvider>()
                      .setCompletionFilter(CompletionFilter.pending),
                ),
                _FilterChip(
                  label: 'Completed',
                  selected:
                      taskProvider.completionFilter == CompletionFilter.completed,
                  onTap: () => context
                      .read<TaskProvider>()
                      .setCompletionFilter(CompletionFilter.completed),
                ),
                const SizedBox(width: 8),
                Container(width: 1, color: Colors.grey.shade300),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Low',
                  color: AppColors.lowPriority,
                  selected: taskProvider.priorityFilter == TaskPriority.low,
                  onTap: () => context.read<TaskProvider>().setPriorityFilter(
                      taskProvider.priorityFilter == TaskPriority.low
                          ? null
                          : TaskPriority.low),
                ),
                _FilterChip(
                  label: 'Medium',
                  color: AppColors.mediumPriority,
                  selected: taskProvider.priorityFilter == TaskPriority.medium,
                  onTap: () => context.read<TaskProvider>().setPriorityFilter(
                      taskProvider.priorityFilter == TaskPriority.medium
                          ? null
                          : TaskPriority.medium),
                ),
                _FilterChip(
                  label: 'High',
                  color: AppColors.highPriority,
                  selected: taskProvider.priorityFilter == TaskPriority.high,
                  onTap: () => context.read<TaskProvider>().setPriorityFilter(
                      taskProvider.priorityFilter == TaskPriority.high
                          ? null
                          : TaskPriority.high),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: taskProvider.isLoading
                ? const LoadingIndicator()
                : taskProvider.visibleTasks.isEmpty
                    ? RefreshIndicator(
                        onRefresh: _handleRefresh,
                        child: ListView(
                          children: const [
                            SizedBox(height: 40),
                            EmptyState(
                              icon: Icons.task_alt_rounded,
                              title: 'No tasks found',
                              subtitle:
                                  'Try adjusting your search/filters, or\nadd a new task using the + button.',
                              useLottie: true,
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _handleRefresh,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 8, bottom: 90),
                          itemCount: taskProvider.visibleTasks.length,
                          itemBuilder: (context, index) {
                            final task = taskProvider.visibleTasks[index];
                            return TaskCard(
                              task: task,
                              onToggleComplete: () =>
                                  context.read<TaskProvider>().toggleComplete(task),
                              onTap: () => Navigator.push(
                                context,
                                fadeScaleRoute(
                                    AddEditTaskScreen(existingTask: task)),
                              ),
                              onDelete: () => _confirmDelete(context, task),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: chipColor.withOpacity(0.2),
        checkmarkColor: chipColor,
        labelStyle: TextStyle(
          color: selected ? chipColor : null,
          fontWeight: selected ? FontWeight.w600 : null,
        ),
      ),
    );
  }
}
