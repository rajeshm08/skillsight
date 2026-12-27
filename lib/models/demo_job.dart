class DemoJob {
  const DemoJob({
    required this.id,
    required this.title,
    required this.role,
    required this.company,
    required this.location,
    required this.type,
    required this.stipendOrSalary,
    required this.requiredSkills,
    required this.description,
    required this.applyUrl,
    required this.deadline,
    required this.isDemo,
  });

  final String id;
  final String title;
  final String role;
  final String company;
  final String location;
  final String type;
  final String stipendOrSalary;
  final List<String> requiredSkills;
  final String description;
  final String applyUrl;
  final DateTime deadline;
  final bool isDemo;

  factory DemoJob.fromMap(Map<String, dynamic>? map) {
    final data = map ?? <String, dynamic>{};
    final rawSkills = data['requiredSkills'];
    return DemoJob(
      id: _string(data['id']),
      title: _string(data['title']),
      role: _string(data['role']),
      company: _string(data['company']),
      location: _string(data['location']),
      type: _string(data['type'], fallback: 'job'),
      stipendOrSalary: _string(data['stipendOrSalary']),
      requiredSkills: rawSkills is List
          ? rawSkills.whereType<String>().toList()
          : <String>[],
      description: _string(data['description']),
      applyUrl: _string(data['applyUrl']),
      deadline: _date(data['deadline']),
      isDemo: data['isDemo'] == true,
    );
  }

  static String _string(dynamic value, {String fallback = ''}) {
    return value is String && value.isNotEmpty ? value : fallback;
  }

  static DateTime _date(dynamic value) {
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }
}
