import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';

/// Model class representing a single Study Task.
///
/// OOP notes:
/// - Fields are private (`_` prefix) -> encapsulation. Access is only
///   possible through getters, and mutation only through explicit methods
///   (e.g. [markComplete], [copyWith]) so the object always stays valid.
/// - [TaskModel.newTask] is a named constructor used when creating a task
///   that has not been saved to Firestore yet (no id assigned).
/// - [TaskModel.fromMap] / [toMap] handle (de)serialization to Firestore.
class TaskModel {
  final String _id;
  final String _title;
  final String _description;
  final String _subject;
  final DateTime _dueDate;
  final TaskPriority _priority;
  final bool _isCompleted;
  final String _userId;
  final DateTime _createdAt;

  // Default (main) constructor.
  TaskModel({
    required String id,
    required String title,
    required String description,
    required String subject,
    required DateTime dueDate,
    required TaskPriority priority,
    required String userId,
    bool isCompleted = false,
    DateTime? createdAt,
  })  : _id = id,
        _title = title,
        _description = description,
        _subject = subject,
        _dueDate = dueDate,
        _priority = priority,
        _userId = userId,
        _isCompleted = isCompleted,
        _createdAt = createdAt ?? DateTime.now();

  /// Named constructor for creating a brand-new task before it has a
  /// Firestore-generated id (the id is temporarily empty and gets replaced
  /// by [FirestoreService] on save).
  TaskModel.newTask({
    required String title,
    required String description,
    required String subject,
    required DateTime dueDate,
    required TaskPriority priority,
    required String userId,
  })  : _id = '',
        _title = title,
        _description = description,
        _subject = subject,
        _dueDate = dueDate,
        _priority = priority,
        _userId = userId,
        _isCompleted = false,
        _createdAt = DateTime.now();

  // ----- Getters (read-only public access -> encapsulation) -----
  String get id => _id;
  String get title => _title;
  String get description => _description;
  String get subject => _subject;
  DateTime get dueDate => _dueDate;
  TaskPriority get priority => _priority;
  bool get isCompleted => _isCompleted;
  String get userId => _userId;
  DateTime get createdAt => _createdAt;

  bool get isOverdue => !_isCompleted && _dueDate.isBefore(DateTime.now());

  /// Builds a Firestore-ready map from this task.
  Map<String, dynamic> toMap() {
    return {
      'title': _title,
      'description': _description,
      'subject': _subject,
      'dueDate': Timestamp.fromDate(_dueDate),
      'priority': _priority.name,
      'isCompleted': _isCompleted,
      'userId': _userId,
      'createdAt': Timestamp.fromDate(_createdAt),
    };
  }

  /// Builds a [TaskModel] from a Firestore document map.
  factory TaskModel.fromMap(String id, Map<String, dynamic> map) {
    return TaskModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      subject: map['subject'] ?? '',
      dueDate: (map['dueDate'] as Timestamp).toDate(),
      priority: TaskPriorityX.fromString(map['priority'] ?? 'medium'),
      isCompleted: map['isCompleted'] ?? false,
      userId: map['userId'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory TaskModel.fromSnapshot(DocumentSnapshot doc) {
    return TaskModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  /// Returns a new task with updated fields (immutability pattern).
  TaskModel copyWith({
    String? title,
    String? description,
    String? subject,
    DateTime? dueDate,
    TaskPriority? priority,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: _id,
      title: title ?? _title,
      description: description ?? _description,
      subject: subject ?? _subject,
      dueDate: dueDate ?? _dueDate,
      priority: priority ?? _priority,
      isCompleted: isCompleted ?? _isCompleted,
      userId: _userId,
      createdAt: _createdAt,
    );
  }

  /// Convenience method to flip completion status.
  TaskModel toggleComplete() => copyWith(isCompleted: !_isCompleted);

  /// Returns a copy of this task with a Firestore-assigned [newId].
  /// Used right after [FirestoreService.addTask] returns the new doc id,
  /// e.g. to schedule a local notification tied to that id.
  TaskModel withId(String newId) {
    return TaskModel(
      id: newId,
      title: _title,
      description: _description,
      subject: _subject,
      dueDate: _dueDate,
      priority: _priority,
      userId: _userId,
      isCompleted: _isCompleted,
      createdAt: _createdAt,
    );
  }
}
