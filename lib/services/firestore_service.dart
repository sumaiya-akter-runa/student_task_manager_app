import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

/// Handles all Cloud Firestore (and Firebase Storage) reads/writes.
/// Keeping data access here decouples the UI/providers from Firestore's API.
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _firestore.collection(FirestoreCollections.tasks);

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection(FirestoreCollections.users);

  /// Real-time stream of the current user's tasks, newest first.
  Stream<List<TaskModel>> streamTasks(String userId) {
    return _tasksRef
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Adds a task and returns the Firestore-generated document id.
  Future<String> addTask(TaskModel task) async {
    final docRef = await _tasksRef.add(task.toMap());
    return docRef.id;
  }

  Future<void> updateTask(TaskModel task) async {
    await _tasksRef.doc(task.id).update(task.toMap());
  }

  Future<void> deleteTask(String taskId) async {
    await _tasksRef.doc(taskId).delete();
  }

  Future<void> toggleTaskCompletion(TaskModel task) async {
    await _tasksRef.doc(task.id).update({'isCompleted': !task.isCompleted});
  }

  // ----- Profile -----

  Future<void> updateUserName(String uid, String name) async {
    await _usersRef.doc(uid).update({'name': name});
  }

  Future<String> uploadProfileImage(String uid, File imageFile) async {
    final ref = _storage.ref().child('profile_images/$uid.jpg');
    await ref.putFile(imageFile);
    final url = await ref.getDownloadURL();
    await _usersRef.doc(uid).update({'photoUrl': url});
    return url;
  }

  Stream<UserModel> streamUser(String uid) {
    return _usersRef.doc(uid).snapshots().map(
        (doc) => UserModel.fromMap(doc.data() ?? {'uid': uid, 'name': '', 'email': ''}));
  }
}
