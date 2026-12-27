import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/project.dart';

class ProjectService {
  ProjectService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _projects =>
      _firestore.collection('projects');

  Stream<List<Project>> watchOpenProjects() {
    return _projects.snapshots().map((snapshot) {
      final now = DateTime.now();
      final projects =
          snapshot.docs
              .map((document) {
                final project = Project.tryFromMap(
                  document.data(),
                  document.id,
                );
                if (project == null) {
                  debugPrint(
                    'Skipping legacy project ${document.id}: missing a valid title or deadline.',
                  );
                }
                return project;
              })
              .whereType<Project>()
              .where((project) => project.deadline.isAfter(now))
              .toList()
            ..sort((a, b) => a.deadline.compareTo(b.deadline));
      return projects;
    });
  }

  Stream<List<Project>> watchHrProjects() {
    final uid = _requireUid();
    return _projects.where('hrId', isEqualTo: uid).snapshots().map((snapshot) {
      final projects =
          snapshot.docs
              .map((document) => Project.fromMap(document.data(), document.id))
              .toList()
            ..sort((a, b) => b.deadline.compareTo(a.deadline));
      return projects;
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchInterest(
    String projectId,
  ) {
    final uid = _requireUid();
    return _projects
        .doc(projectId)
        .collection('interests')
        .doc(uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchInterestedStudents(
    String projectId,
  ) {
    return _projects
        .doc(projectId)
        .collection('interests')
        .where('studentVisible', isEqualTo: true)
        .snapshots();
  }

  Future<void> createProject({
    required String title,
    required String description,
    required List<String> requiredSkills,
    required DateTime deadline,
  }) async {
    final uid = _requireUid();
    final cleanTitle = title.trim();
    final cleanDescription = description.trim();
    final skills = requiredSkills
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty)
        .toSet()
        .toList();
    if (cleanTitle.isEmpty ||
        cleanDescription.isEmpty ||
        skills.isEmpty ||
        !deadline.isAfter(DateTime.now())) {
      throw ArgumentError(
        'Project details and a future deadline are required.',
      );
    }
    await _projects.add(<String, dynamic>{
      'hrId': uid,
      'title': cleanTitle,
      'description': cleanDescription,
      'requiredSkills': skills,
      'deadline': Timestamp.fromDate(deadline),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> expressInterest(String projectId) async {
    final uid = _requireUid();
    final user = await _firestore.collection('users').doc(uid).get();
    if (user.data()?['hrVisible'] != true) {
      throw StateError('Turn on HR visibility in Profile to express interest.');
    }
    await _projects.doc(projectId).collection('interests').doc(uid).set({
      'studentId': uid,
      'studentVisible': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> withdrawInterest(String projectId) async {
    final uid = _requireUid();
    final reference = _projects.doc(projectId).collection('interests').doc(uid);
    final interest = await reference.get();
    if (interest.exists) {
      await reference.delete();
    }
  }

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'You must be signed in to access projects.',
      );
    }
    return uid;
  }
}
