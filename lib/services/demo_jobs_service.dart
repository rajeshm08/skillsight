import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/demo_job.dart';

class DemoJobsService {
  DemoJobsService({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<List<DemoJob>> loadOpenJobs() async {
    final jsonText = await _bundle.loadString('assets/data/jobs.json');
    final decoded = jsonDecode(jsonText);
    if (decoded is! List) {
      throw const FormatException('jobs.json was not a JSON list.');
    }
    final now = DateTime.now();
    return decoded
        .whereType<Map>()
        .map((item) => DemoJob.fromMap(Map<String, dynamic>.from(item)))
        .where((job) => job.deadline.isAfter(now))
        .toList();
  }
}
