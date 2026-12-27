import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/github_projects.dart';
import 'package:skillsight/models/app_user.dart';

void main() {
  group('parseGitHubUsername', () {
    test('accepts a username or GitHub profile URL', () {
      expect(parseGitHubUsername('octocat'), 'octocat');
      expect(parseGitHubUsername('https://github.com/octocat/'), 'octocat');
      expect(parseGitHubUsername('www.github.com/octocat'), 'octocat');
    });

    test('rejects invalid usernames and non-profile URLs', () {
      expect(() => parseGitHubUsername('bad/name'), throwsFormatException);
      expect(
        () => parseGitHubUsername('https://example.com/octocat'),
        throwsFormatException,
      );
      expect(
        () => parseGitHubUsername('https://github.com/octocat/repo'),
        throwsFormatException,
      );
    });
  });

  test('maps repository fields and skips forks', () {
    final repositories = parseGitHubRepositories([
      {
        'name': 'sample-app',
        'description': 'A sample app.',
        'language': 'Dart',
        'html_url': 'https://github.com/octocat/sample-app',
        'fork': false,
      },
      {
        'name': 'upstream-copy',
        'description': 'A fork.',
        'language': 'Dart',
        'html_url': 'https://github.com/octocat/upstream-copy',
        'fork': true,
      },
    ]);
    final project = repositories.single.toUserProject();

    expect(project.title, 'sample-app');
    expect(project.desc, 'A sample app.\nLanguage: Dart');
    expect(project.link, 'https://github.com/octocat/sample-app');
    expect(project.source, 'github');
    expect(UserProject.fromMap(project.toMap()).source, 'github');
  });

  test('merges imports without duplicating project links', () {
    const existing = <UserProject>[
      UserProject(
        title: 'Existing',
        desc: 'Manually added.',
        link: 'https://github.com/OctoCat/Starter/',
      ),
    ];
    const duplicate = GitHubRepository(
      name: 'starter',
      description: 'Imported duplicate.',
      language: 'Dart',
      url: 'https://github.com/octocat/starter',
      isFork: false,
    );
    const newRepository = GitHubRepository(
      name: 'new-project',
      description: 'New repository.',
      language: 'Python',
      url: 'https://github.com/octocat/new-project',
      isFork: false,
    );

    final merged = mergeGitHubRepositories(existing, [
      duplicate,
      newRepository,
      duplicate,
    ]);

    expect(merged, hasLength(2));
    expect(merged.first.title, 'Existing');
    expect(merged.last.title, 'new-project');
    expect(merged.last.source, 'github');
  });
}
