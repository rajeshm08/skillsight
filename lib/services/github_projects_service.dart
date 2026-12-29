import 'dart:async';
import 'dart:convert';

import '../domain/github_projects.dart';
import '../domain/project_viva.dart';
import '../models/app_user.dart';
import 'github_projects_fetch_stub.dart'
    if (dart.library.js_interop) 'github_projects_fetch_web.dart'
    as platform;

enum GitHubProjectsError {
  invalidUsername,
  notFound,
  rateLimited,
  network,
  invalidResponse,
  requestFailed,
  noSourceFiles,
  noSafeSourceFiles,
  invalidRepositoryLink,
}

class GitHubProjectsException implements Exception {
  const GitHubProjectsException(this.kind, {this.statusCode, this.cause});

  final GitHubProjectsError kind;
  final int? statusCode;
  final Object? cause;

  String get userMessage => switch (kind) {
    GitHubProjectsError.invalidUsername =>
      'Enter a valid GitHub username or profile URL.',
    GitHubProjectsError.notFound => 'GitHub user not found.',
    GitHubProjectsError.rateLimited =>
      'GitHub API rate limit reached. Try again later.',
    GitHubProjectsError.network =>
      'Unable to reach GitHub. Check your connection and try again.',
    GitHubProjectsError.invalidResponse =>
      'GitHub returned an unexpected response. Try again.',
    GitHubProjectsError.requestFailed =>
      'GitHub request failed${statusCode == null ? '' : ' (HTTP $statusCode)'}. Try again.',
    GitHubProjectsError.noSourceFiles =>
      'This repository has no small supported source files.',
    GitHubProjectsError.noSafeSourceFiles =>
      'No source files could be shared safely with the AI service.',
    GitHubProjectsError.invalidRepositoryLink =>
      'This project does not have a valid imported GitHub repository link.',
  };

  @override
  String toString() => userMessage;
}

class GitHubProjectsService {
  const GitHubProjectsService();

  Future<List<GitHubRepository>> fetchPublicRepositories(
    String usernameOrUrl,
  ) async {
    late final String username;
    try {
      username = parseGitHubUsername(usernameOrUrl);
    } on FormatException {
      throw const GitHubProjectsException(GitHubProjectsError.invalidUsername);
    }

    final url = Uri.https(
      'api.github.com',
      '/users/$username/repos',
      <String, String>{'per_page': '100', 'sort': 'updated'},
    );
    late final (int, String) response;
    try {
      response = await platform.fetchGitHub(url);
    } on Object catch (error) {
      throw GitHubProjectsException(GitHubProjectsError.network, cause: error);
    }

    final (statusCode, body) = response;
    if (statusCode == 404) {
      throw const GitHubProjectsException(GitHubProjectsError.notFound);
    }
    if (statusCode == 403 || statusCode == 429) {
      throw const GitHubProjectsException(GitHubProjectsError.rateLimited);
    }
    if (statusCode < 200 || statusCode >= 300) {
      throw GitHubProjectsException(
        GitHubProjectsError.requestFailed,
        statusCode: statusCode,
      );
    }

    late final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }
    try {
      return parseGitHubRepositories(decoded);
    } on FormatException {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }
  }

  Future<List<GitHubSourceFile>> fetchProjectSourceFiles(
    UserProject project,
  ) async {
    if (project.source != 'github') {
      throw const GitHubProjectsException(
        GitHubProjectsError.invalidRepositoryLink,
      );
    }
    late final GitHubRepositoryPath repository;
    try {
      repository = parseGitHubRepositoryLink(project.link);
    } on FormatException {
      throw const GitHubProjectsException(
        GitHubProjectsError.invalidRepositoryLink,
      );
    }

    final repositorySegments = [
      'repos',
      repository.owner,
      repository.repository,
    ];
    final repositoryData = await _fetchVivaJson(_apiUri(repositorySegments));
    if (repositoryData is! Map || repositoryData['default_branch'] is! String) {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }
    final branch = (repositoryData['default_branch'] as String).trim();
    if (branch.isEmpty) {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }

    final treeData = await _fetchVivaJson(
      _apiUri(
        [...repositorySegments, 'git', 'trees', branch],
        <String, String>{'recursive': '1'},
      ),
    );
    late final List<VivaSourceCandidate> candidates;
    try {
      candidates = selectVivaSourceFiles(treeData);
    } on FormatException {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }
    if (candidates.isEmpty) {
      throw const GitHubProjectsException(GitHubProjectsError.noSourceFiles);
    }

    final files = <GitHubSourceFile>[];
    for (final candidate in candidates) {
      final fileData = await _fetchVivaJson(
        _apiUri(
          [...repositorySegments, 'contents', ...candidate.path.split('/')],
          <String, String>{'ref': branch},
        ),
      );
      if (fileData is! Map) {
        throw const GitHubProjectsException(
          GitHubProjectsError.invalidResponse,
        );
      }
      late final GitHubSourceFile sourceFile;
      try {
        sourceFile = GitHubSourceFile.fromContentApi(
          candidate.path,
          Map<String, dynamic>.from(fileData),
        );
      } on FormatException {
        throw const GitHubProjectsException(
          GitHubProjectsError.invalidResponse,
        );
      }
      if (!containsPotentialSecret(sourceFile.content)) {
        files.add(sourceFile);
      }
    }
    if (files.isEmpty) {
      throw const GitHubProjectsException(
        GitHubProjectsError.noSafeSourceFiles,
      );
    }
    return files;
  }

  Future<Object?> _fetchVivaJson(Uri url) async {
    late final (int, String) response;
    try {
      response = await platform
          .fetchGitHub(url)
          .timeout(const Duration(seconds: 15));
    } on Object catch (error) {
      throw GitHubProjectsException(GitHubProjectsError.network, cause: error);
    }
    final (statusCode, body) = response;
    if (statusCode == 404) {
      throw const GitHubProjectsException(GitHubProjectsError.notFound);
    }
    if (statusCode == 403 || statusCode == 429) {
      throw const GitHubProjectsException(GitHubProjectsError.rateLimited);
    }
    if (statusCode < 200 || statusCode >= 300) {
      throw GitHubProjectsException(
        GitHubProjectsError.requestFailed,
        statusCode: statusCode,
      );
    }
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const GitHubProjectsException(GitHubProjectsError.invalidResponse);
    }
  }

  Uri _apiUri(
    List<String> pathSegments, [
    Map<String, String>? queryParameters,
  ]) => Uri(
    scheme: 'https',
    host: 'api.github.com',
    pathSegments: pathSegments,
    queryParameters: queryParameters,
  );
}
