import 'dart:convert';

import '../domain/github_projects.dart';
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
}
