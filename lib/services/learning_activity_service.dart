import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/learning_activity.dart';

class LearningActivityService {
  LearningActivityService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static int _eventSequence = 0;

  final FirebaseFirestore _firestore;

  static String newEventId(LearningActivityType type) {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '${type.key}_${timestamp}_${_eventSequence++}';
  }

  Future<bool> recordEvent({
    required String uid,
    required LearningActivityType type,
    required String eventId,
    DateTime? occurredAt,
  }) async {
    if (uid.isEmpty ||
        eventId.isEmpty ||
        eventId.length > 128 ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(eventId)) {
      throw ArgumentError(
        'A valid student ID and activity event ID are required.',
      );
    }

    final date = occurredAt ?? DateTime.now();
    final dateKey = learningActivityDateKey(date);
    final activity = _firestore
        .collection('users')
        .doc(uid)
        .collection('learningActivity')
        .doc(dateKey);
    final event = activity.collection('events').doc(eventId);

    return _firestore.runTransaction<bool>((transaction) async {
      final existingEvent = await transaction.get(event);
      if (existingEvent.exists) {
        return false;
      }
      final activitySnapshot = await transaction.get(activity);
      final current = activitySnapshot.data() ?? <String, dynamic>{};
      final counts = <String, int>{
        for (final activityType in LearningActivityType.values)
          activityType.key: _count(current, activityType.key),
      };
      counts[type.key] = counts[type.key]! + 1;
      final lastEventIds = <String, String>{
        for (final activityType in LearningActivityType.values)
          activityType.key: activityType == type
              ? eventId
              : (current['lastEventIds'] is Map
                    ? (current['lastEventIds'][activityType.key] as String?) ??
                          ''
                    : ''),
      };

      transaction.set(event, <String, dynamic>{
        'type': type.key,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(activity, <String, dynamic>{
        'date': dateKey,
        ...counts,
        'lastEventIds': lastEventIds,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  int _count(Map<String, dynamic> data, String key) {
    final count = data[key] ?? 0;
    if (count is! int || count < 0) {
      throw FormatException('Invalid stored learning activity count: $key');
    }
    return count;
  }
}
