import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';

enum CompletionFilter { all, completed, pending }
enum TaskSortOption { dueDateAsc, dueDateDesc, priorityHighFirst, newest }

/// Holds the live list of tasks plus search/filter/sort state, and exposes
/// a derived [visibleTasks] list ready for the UI to render.
class TaskProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  StreamSubscription<List<TaskModel>>? _subscription;

  List<TaskModel> _allTasks = [];
  bool _isLoading = true;

  String _searchQuery = '';
  TaskPriority? _priorityFilter; // null = any priority
  CompletionFilter _completionFilter = CompletionFilter.all;
  TaskSortOption _sortOption = TaskSortOption.dueDateAsc;

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  TaskPriority? get priorityFilter => _priorityFilter;
  CompletionFilter get completionFilter => _completionFilter;
  TaskSortOption get sortOption => _sortOption;

  int get pendingCount => _allTasks.where((t) => !t.isCompleted).length;
  int get completedCount => _allTasks.where((t) => t.isCompleted).length;

  /// Starts listening to the current user's tasks in real time.
  void listenToTasks(String userId) {
    _isLoading = true;
    notifyListeners();
    _subscription?.cancel();
    _subscription = _firestoreService.streamTasks(userId).listen((tasks) {
      _allTasks = tasks;
      _isLoading = false;
      notifyListeners();
    });
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    _priorityFilter = priority;
    notifyListeners();
  }

  void setCompletionFilter(CompletionFilter filter) {
    _completionFilter = filter;
    notifyListeners();
  }

  void setSortOption(TaskSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _priorityFilter = null;
    _completionFilter = CompletionFilter.all;
    notifyListeners();
  }

  /// Applies search, filter and sort on top of the raw task list.
  List<TaskModel> get visibleTasks {
    var result = _allTasks.where((task) {
      final matchesSearch = _searchQuery.isEmpty ||
          task.title.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesPriority =
          _priorityFilter == null || task.priority == _priorityFilter;

      final matchesCompletion = switch (_completionFilter) {
        CompletionFilter.all => true,
        CompletionFilter.completed => task.isCompleted,
        CompletionFilter.pending => !task.isCompleted,
      };

      return matchesSearch && matchesPriority && matchesCompletion;
    }).toList();

    result.sort((a, b) {
      switch (_sortOption) {
        case TaskSortOption.dueDateAsc:
          return a.dueDate.compareTo(b.dueDate);
        case TaskSortOption.dueDateDesc:
          return b.dueDate.compareTo(a.dueDate);
        case TaskSortOption.priorityHighFirst:
          return b.priority.index.compareTo(a.priority.index);
        case TaskSortOption.newest:
          return b.createdAt.compareTo(a.createdAt);
      }
    });

    return result;
  }

  final NotificationService _notificationService = NotificationService();

  /// Adds a task, then schedules a local reminder (bonus feature) for it
  /// once we know the Firestore-generated id.
  Future<void> addTask(TaskModel task) async {
    final id = await _firestoreService.addTask(task);
    await _notificationService.scheduleTaskReminder(task.withId(id));
  }

  /// Updates a task and re-syncs its reminder (cancel old, schedule new
  /// unless it's already marked complete).
  Future<void> updateTask(TaskModel task) async {
    await _firestoreService.updateTask(task);
    await _notificationService.cancelReminder(task.id);
    if (!task.isCompleted) {
      await _notificationService.scheduleTaskReminder(task);
    }
  }

  Future<void> deleteTask(String taskId) async {
    await _firestoreService.deleteTask(taskId);
    await _notificationService.cancelReminder(taskId);
  }

  /// Toggles completion; cancels the reminder when completing a task and
  /// reschedules it when un-completing one.
  Future<void> toggleComplete(TaskModel task) async {
    await _firestoreService.toggleTaskCompletion(task);
    if (!task.isCompleted) {
      await _notificationService.cancelReminder(task.id);
    } else {
      await _notificationService.scheduleTaskReminder(task.toggleComplete());
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
