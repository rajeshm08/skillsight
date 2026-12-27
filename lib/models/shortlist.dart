import 'package:cloud_firestore/cloud_firestore.dart';

class Shortlist {
  const Shortlist({
    required this.documentId,
    required this.hrId,
    required this.studentId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String documentId;
  final String hrId;
  final String studentId;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Shortlist.fromMap(
    Map<String, dynamic>? map,
    String documentId,
  ) {
    final data = map ?? <String, dynamic>{};
    return Shortlist(
      documentId: documentId,
      hrId: data['hrId'] is String ? data['hrId'] as String : '',
      studentId:
          data['studentId'] is String ? data['studentId'] as String : '',
      status:
          data['status'] is String ? data['status'] as String : 'Shortlisted',
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
