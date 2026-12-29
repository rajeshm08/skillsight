import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/github_projects.dart';
import 'package:skillsight/domain/project_viva.dart';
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

  group('Project Viva source selection', () {
    test('awards Explained only at the selected minimum score', () {
      expect(earnsProjectVivaBadge(69), isFalse);
      expect(earnsProjectVivaBadge(70), isTrue);
    });

    test('accepts public repository links only', () {
      expect(
        parseGitHubRepositoryLink('https://github.com/octocat/hello-world'),
        (owner: 'octocat', repository: 'hello-world'),
      );
      expect(
        parseGitHubRepositoryLink('https://github.com/octocat/hello-world.git'),
        (owner: 'octocat', repository: 'hello-world'),
      );
      expect(
        () => parseGitHubRepositoryLink(
          'https://github.com/octocat/hello-world/tree/main',
        ),
        throwsFormatException,
      );
      expect(
        () =>
            parseGitHubRepositoryLink('http://github.com/octocat/hello-world'),
        throwsFormatException,
      );
    });

    test(
      'selects at most three small source files and skips generated files',
      () {
        final selected = selectVivaSourceFiles({
          'tree': [
            {'type': 'blob', 'path': 'main.py', 'size': 80},
            {'type': 'blob', 'path': 'src/app.js', 'size': 120},
            {'type': 'blob', 'path': 'README.md', 'size': 200},
            {'type': 'blob', 'path': 'vendor/library.js', 'size': 400},
            {
              'type': 'blob',
              'path': 'too-large.dart',
              'size': maxVivaSourceFileBytes + 1,
            },
            {'type': 'blob', 'path': 'src/view.html', 'size': 100},
            {'type': 'blob', 'path': 'src/style.css', 'size': 100},
            {'type': 'tree', 'path': 'src', 'size': 0},
          ],
        });

        expect(selected.map((file) => file.path), [
          'main.py',
          'src/app.js',
          'src/style.css',
        ]);
        expect(selected, hasLength(maxVivaSourceFiles));
      },
    );

    test('decodes source and identifies obvious embedded credentials', () {
      const source = 'def add(a, b):\\n    return a + b\\n';
      final file = GitHubSourceFile.fromContentApi('app.py', {
        'encoding': 'base64',
        'content': base64Encode(utf8.encode(source)),
      });

      expect(file.content, source);
      expect(
        containsPotentialSecret('api_key = "long-secret-value-123"'),
        isTrue,
      );
      expect(containsPotentialSecret(source), isFalse);
    });
  });
}
