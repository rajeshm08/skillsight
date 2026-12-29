import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/skills.dart';
import '../domain/achievement_proof.dart';
import '../domain/growth_timeline.dart';
import '../domain/project_viva.dart';
import '../domain/skill_passport.dart';
import '../models/app_user.dart';
import '../models/test_result.dart';

class SkillPassportService {
  SkillPassportService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static bool isValidPassportId(String id) =>
      RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(id);

  Future<({String id, List<String> sections})?> findExistingPassport(
    String ownerUid,
  ) async {
    _requireOwner(ownerUid);
    final passports = await _ownerPassports(ownerUid).limit(1).get();
    if (passports.docs.isEmpty) {
      return null;
    }
    final document = passports.docs.first;
    final sections = _validatedSections(document.data()['sections']);
    return (id: document.id, sections: List<String>.unmodifiable(sections));
  }

  Future<String> createPassport({
    required String ownerUid,
    required Iterable<String> selectedSections,
  }) async {
    _requireOwner(ownerUid);
    final sections = selectedSections.toSet().toList()
      ..sort((first, second) => first.compareTo(second));
    if (sections.isEmpty ||
        sections.any((section) => !skillPassportSections.contains(section))) {
      throw const FormatException(
        'Choose at least one valid passport section.',
      );
    }

    final profile = await _firestore.collection('users').doc(ownerUid).get();
    final profileData = profile.data();
    final rawName = profileData?['name'];
    if (profileData?['role'] != 'student' ||
        rawName is! String ||
        rawName.trim().isEmpty ||
        rawName.length > 100) {
      throw StateError('A student profile with a name is required to share.');
    }

    final items = <SkillPassportItem>[];
    if (sections.contains('skills')) {
      items.addAll(await _verifiedSkillItems(ownerUid, profileData!));
    }
    if (sections.contains('projects')) {
      items.addAll(await _explainedProjectItems(ownerUid, profileData!));
    }
    if (sections.contains('achievements')) {
      items.addAll(await _achievementItems(ownerUid));
    }
    if (sections.contains('growth')) {
      items.addAll(await _growthItems(ownerUid));
    }

    final publicReference = _firestore.collection('publicPassports').doc();
    final ownerReference = _ownerPassports(ownerUid).doc(publicReference.id);
    final createBatch = _firestore.batch()
      ..set(
        publicReference,
        PublicSkillPassport(name: rawName, sections: sections).toMap(),
      )
      ..set(ownerReference, <String, dynamic>{'sections': sections});
    await createBatch.commit();

    try {
      for (var start = 0; start < items.length; start += 400) {
        final batch = _firestore.batch();
        final end = (start + 400).clamp(0, items.length);
        for (final item in items.sublist(start, end)) {
          batch.set(publicReference.collection('items').doc(), item.toMap());
        }
        await batch.commit();
      }
    } catch (error) {
      await _deletePassport(ownerUid, publicReference.id);
      rethrow;
    }
    return publicReference.id;
  }

  Future<void> stopSharing({
    required String ownerUid,
    required String passportId,
  }) async {
    _requireOwner(ownerUid);
    if (!isValidPassportId(passportId)) {
      throw const FormatException('Invalid Skill Passport link.');
    }
    await _deletePassport(ownerUid, passportId);
  }

  Future<SkillPassportSnapshot?> getPublicPassport(String passportId) async {
    if (!isValidPassportId(passportId)) {
      return null;
    }
    final reference = _firestore.collection('publicPassports').doc(passportId);
    final snapshot = await reference.get();
    final data = snapshot.data();
    if (data == null) {
      return null;
    }
    final passport = PublicSkillPassport.fromMap(data);
    final items = await reference
        .collection('items')
        .where('section', whereIn: passport.sections)
        .get();
    return SkillPassportSnapshot(
      passport: passport,
      items: items.docs
          .map((document) => SkillPassportItem.fromMap(document.data()))
          .toList(),
    );
  }

  Future<List<SkillPassportItem>> _verifiedSkillItems(
    String ownerUid,
    Map<String, dynamic> profile,
  ) async {
    final rawVerified = profile['verifiedSkills'];
    if (rawVerified is! Map) {
      return const [];
    }
    final resultSnapshot = await _firestore
        .collection('testResults')
        .where('uid', isEqualTo: ownerUid)
        .get();
    final resultsById = {
      for (final result in resultSnapshot.docs) result.id: result,
    };
    final items = <SkillPassportItem>[];
    for (final entry in rawVerified.entries) {
      final skill = skillDisplayName(entry.key.toString());
      final resultId = skillResultDocumentId(ownerUid, skill);
      final resultDocument = resultsById[resultId];
      if (resultDocument == null) {
        throw StateError(
          'The saved $skill verification result is unavailable to share.',
        );
      }
      final result = TestResult.fromMap(resultDocument.data(), resultId);
      final verified = entry.value;
      if (verified is! Map ||
          result.skill != skill ||
          result.total != verified['score'] ||
          result.level != verified['level'] ||
          result.method != verified['method']) {
        throw StateError(
          'The saved $skill verification data does not match your profile.',
        );
      }
      items.add(
        SkillPassportItem(
          section: 'skills',
          sourceId: resultId,
          skill: skill,
          score: result.total,
          level: result.level,
          method: result.method,
        ),
      );
    }
    return items;
  }

  Future<List<SkillPassportItem>> _explainedProjectItems(
    String ownerUid,
    Map<String, dynamic> profile,
  ) async {
    final rawProjects = profile['projects'];
    final importedLinks = <String>{};
    if (rawProjects is List) {
      for (final rawProject in rawProjects.whereType<Map>()) {
        final project = UserProject.fromMap(
          Map<String, dynamic>.from(rawProject),
        );
        if (project.source == 'github' && project.link.isNotEmpty) {
          importedLinks.add(project.link);
        }
      }
    }
    if (importedLinks.isEmpty) {
      return const [];
    }
    final snapshot = await _firestore
        .collection('projectVivas')
        .doc(ownerUid)
        .collection('attempts')
        .get();
    final bestByLink = <String, SkillPassportItem>{};
    for (final document in snapshot.docs) {
      final data = document.data();
      final link = data['projectLink'];
      final score = data['score'];
      if (link is! String || score is! int || score < 0 || score > 100) {
        throw const FormatException(
          'Project Viva history contains invalid data.',
        );
      }
      if (score < projectVivaBadgeThreshold || !importedLinks.contains(link)) {
        continue;
      }
      final current = bestByLink[link];
      if (current == null || score > current.score!) {
        bestByLink[link] = SkillPassportItem(
          section: 'projects',
          sourceId: document.id,
          link: link,
          score: score,
        );
      }
    }
    return bestByLink.values.toList();
  }

  Future<List<SkillPassportItem>> _achievementItems(String ownerUid) async {
    final snapshot = await _firestore
        .collection('achievementProofs')
        .doc(ownerUid)
        .collection('items')
        .get();
    return snapshot.docs.map((document) {
      final proof = AchievementProof.fromMap(document.id, document.data());
      return SkillPassportItem(
        section: 'achievements',
        sourceId: proof.id,
        name: proof.name,
        date: proof.date,
      );
    }).toList();
  }

  Future<List<SkillPassportItem>> _growthItems(String ownerUid) async {
    final snapshot = await _firestore
        .collection('skillGrowth')
        .doc(ownerUid)
        .collection('attempts')
        .get();
    return snapshot.docs.map((document) {
      final attempt = GrowthAttempt.fromMap(document.data());
      return SkillPassportItem(
        section: 'growth',
        sourceId: document.id,
        skill: attempt.skill,
        score: attempt.score,
        date: attempt.date,
      );
    }).toList();
  }

  Future<void> _deletePassport(String ownerUid, String passportId) async {
    final reference = _firestore.collection('publicPassports').doc(passportId);
    final ownerDocument = await _ownerPassports(ownerUid).doc(passportId).get();
    if (!ownerDocument.exists) {
      throw StateError('The Skill Passport share is no longer active.');
    }
    final sections = _validatedSections(ownerDocument.data()?['sections']);
    final items = await reference
        .collection('items')
        .where('section', whereIn: sections)
        .get();
    for (var start = 0; start < items.docs.length; start += 400) {
      final batch = _firestore.batch();
      final end = (start + 400).clamp(0, items.docs.length);
      for (final item in items.docs.sublist(start, end)) {
        batch.delete(item.reference);
      }
      await batch.commit();
    }
    final batch = _firestore.batch()
      ..delete(reference)
      ..delete(_ownerPassports(ownerUid).doc(passportId));
    await batch.commit();
  }

  void _requireOwner(String ownerUid) {
    if (_auth.currentUser?.uid != ownerUid) {
      throw StateError(
        'Only the student who owns this passport can manage it.',
      );
    }
  }

  List<String> _validatedSections(Object? value) {
    if (value is! List ||
        value.isEmpty ||
        value.any(
          (section) =>
              section is! String || !skillPassportSections.contains(section),
        ) ||
        value.toSet().length != value.length) {
      throw const FormatException('Saved Skill Passport sections are invalid.');
    }
    return value.cast<String>();
  }

  CollectionReference<Map<String, dynamic>> _ownerPassports(String ownerUid) =>
      _firestore
          .collection('publicPassportOwners')
          .doc(ownerUid)
          .collection('passports');
}
