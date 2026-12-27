import '../models/app_user.dart';

String parseGitHubUsername(String input) {
  final value = input.trim();
  if (value.isEmpty) {
    throw const FormatException(
      'Enter a GitHub username or github.com profile URL.',
    );
  }

  final startsWithGitHubHost = RegExp(
    r'^(?:www\.)?github\.com(?:/|$)',
    caseSensitive: false,
  ).hasMatch(value);
  final isUrl = value.contains('://') || startsWithGitHubHost;
  final username = isUrl ? _usernameFromProfileUrl(value) : value;
  if (!RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?$')
      .hasMatch(username)) {
    throw const FormatException(
      'Enter a GitHub username or github.com profile URL.',
    );
  }
  return username;
}

String _usernameFromProfileUrl(String value) {
  final url = Uri.tryParse(value.contains('://') ? value : 'https://$value');
  if (url == null ||
      (url.scheme != 'https' && url.scheme != 'http') ||
      !const {
        'github.com',
        'www.github.com',
      }.contains(url.host.toLowerCase())) {
    throw const FormatException(
      'Enter a GitHub username or github.com profile URL.',
    );
  }
  final segments = url.pathSegments.where((segment) => segment.isNotEmpty);
  final path = segments.toList();
  if (path.length != 1) {
    throw const FormatException(
      'Enter a GitHub username or github.com profile URL.',
    );
  }
  return path.single;
}

class GitHubRepository {
  const GitHubRepository({
    required this.name,
    required this.description,
    required this.language,
    required this.url,
    required this.isFork,
  });

  final String name;
  final String description;
  final String language;
  final String url;
  final bool isFork;

  factory GitHubRepository.fromMap(Map<String, dynamic> map) {
    final name = map['name'];
    final url = map['html_url'];
    if (name is! String ||
        name.trim().isEmpty ||
        url is! String ||
        !_isGitHubRepositoryUrl(url)) {
      throw const FormatException('GitHub returned an invalid repository.');
    }
    return GitHubRepository(
      name: name.trim(),
      description: map['description'] is String
          ? (map['description'] as String).trim()
          : '',
      language: map['language'] is String
          ? (map['language'] as String).trim()
          : '',
      url: url.trim(),
      isFork: map['fork'] == true,
    );
  }

  UserProject toUserProject() {
    final details = <String>[
      if (description.isNotEmpty) description,
      if (language.isNotEmpty) 'Language: $language',
    ];
    return UserProject(
      title: name,
      desc: details.join('\n'),
      link: url,
      source: 'github',
    );
  }
}

List<GitHubRepository> parseGitHubRepositories(Object? value) {
  if (value is! List) {
    throw const FormatException('GitHub returned an invalid repository list.');
  }
  return value
      .map((repository) {
        if (repository is! Map) {
          throw const FormatException('GitHub returned an invalid repository.');
        }
        return GitHubRepository.fromMap(Map<String, dynamic>.from(repository));
      })
      .where((repository) => !repository.isFork)
      .toList();
}

List<UserProject> mergeGitHubRepositories(
  List<UserProject> existing,
  Iterable<GitHubRepository> selected,
) {
  final projects = List<UserProject>.from(existing);
  final links = existing
      .map((project) => _normalizeProjectLink(project.link))
      .toSet();
  for (final repository in selected) {
    final project = repository.toUserProject();
    if (!repository.isFork && links.add(_normalizeProjectLink(project.link))) {
      projects.add(project);
    }
  }
  return projects;
}

String _normalizeProjectLink(String value) {
  final link = value.trim();
  final uri = Uri.tryParse(link);
  if (uri == null || !uri.hasAuthority) {
    return link.toLowerCase();
  }
  final path = uri.path.replaceAll(RegExp(r'/+$'), '').toLowerCase();
  return uri
      .replace(
        scheme: uri.scheme.toLowerCase(),
        host: uri.host.toLowerCase(),
        path: path,
        fragment: '',
      )
      .toString();
}

bool _isGitHubRepositoryUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == 'github.com' &&
      uri.pathSegments.where((segment) => segment.isNotEmpty).length >= 2;
}
