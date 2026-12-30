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
            {'type': 'blob', 'path': 'lib/main.dart', 'size': 110},
            {'type': 'blob', 'path': 'lib/generated/plugin.dart', 'size': 90},
            {'type': 'blob', 'path': 'lib/model.g.dart', 'size': 70},
            {'type': 'blob', 'path': 'lib/firebase_options.dart', 'size': 70},
            {'type': 'blob', 'path': 'lib/build_config.dart', 'size': 70},
            {'type': 'blob', 'path': 'docs/src/example.dart', 'size': 80},
            {'type': 'blob', 'path': 'main.py', 'size': 80},
            {'type': 'blob', 'path': 'src/app.js', 'size': 120},
            {'type': 'blob', 'path': 'README.md', 'size': 200},
            {'type': 'blob', 'path': 'vendor/library.js', 'size': 400},
            {'type': 'blob', 'path': 'test/unit.dart', 'size': 80},
            {'type': 'blob', 'path': 'integration_test/app.dart', 'size': 80},
            {'type': 'blob', 'path': 'test_driver/driver.dart', 'size': 80},
            {'type': 'blob', 'path': 'tool/generate.dart', 'size': 80},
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
          'lib/main.dart',
          'src/app.js',
          'src/style.css',
        ]);
        expect(selected, hasLength(maxVivaSourceFiles));
      },
    );

    test('falls back to other source only when app source is unavailable', () {
      final selected = selectVivaSourceFiles({
        'tree': [
          {'type': 'blob', 'path': 'test/helper.py', 'size': 40},
          {'type': 'blob', 'path': 'config/settings.dart', 'size': 40},
          {'type': 'blob', 'path': 'main.py', 'size': 80},
        ],
      });

      expect(selected.map((file) => file.path), ['main.py']);
    });

    test('uses exact source lines for how and why questions', () {
      const source = GitHubSourceFile(
        path: 'lib/main.dart',
        content: 'one\ntwo\nthree\nfour\nfive\nsix\nseven',
      );

      final questions = parseProjectVivaQuestions(
        [
          {
            'focus': 'data_flow',
            'path': 'lib/main.dart',
            'startLine': 1,
            'endLine': 2,
            'question': 'How does this data move through the function?',
          },
          {
            'focus': 'design_choice',
            'path': 'lib/main.dart',
            'startLine': 3,
            'endLine': 3,
            'question': 'Why is this branch chosen for the empty case?',
          },
          {
            'focus': 'edge_case',
            'path': 'lib/main.dart',
            'startLine': 5,
            'endLine': 7,
            'question': 'How does this handle an unexpected input?',
          },
        ],
        [source],
      );

      expect(questions, hasLength(3));
      expect(questions.first.codeSnippet, 'one\ntwo');
      expect(questions.last.codeSnippet, 'five\nsix\nseven');
    });

    test('rejects questions asking for literal or label recall', () {
      final source = GitHubSourceFile(
        path: 'lib/main.dart',
        content: List<String>.filled(16, 'line').join('\n'),
      );
      final response = [
        {
          'focus': 'data_flow',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'How would you recall the literal string in this code?',
        },
        {
          'focus': 'design_choice',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 16,
          'question': 'How does the data flow through this code?',
        },
        {
          'focus': 'edge_case',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'Why was this design choice made?',
        },
      ];

      expect(
        () => parseProjectVivaQuestions(response, [source]),
        throwsFormatException,
      );
    });

    test('requires data-flow, design-choice, and edge-case questions', () {
      const source = GitHubSourceFile(
        path: 'lib/main.dart',
        content: 'return value;',
      );
      final response = [
        {
          'focus': 'data_flow',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'How does this value reach the caller?',
        },
        {
          'focus': 'data_flow',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'Why does this value reach the caller?',
        },
        {
          'focus': 'edge_case',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'How does this behave for an empty input?',
        },
      ];

      expect(
        () => parseProjectVivaQuestions(response, [source]),
        throwsFormatException,
      );
    });

    test('rejects excerpts longer than 15 lines', () {
      final source = GitHubSourceFile(
        path: 'lib/main.dart',
        content: List<String>.filled(16, 'line').join('\n'),
      );
      final response = [
        {
          'focus': 'data_flow',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 16,
          'question': 'How does data flow through this code?',
        },
        {
          'focus': 'design_choice',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'Why is this design useful?',
        },
        {
          'focus': 'edge_case',
          'path': 'lib/main.dart',
          'startLine': 1,
          'endLine': 1,
          'question': 'How does this handle an empty input?',
        },
      ];

      expect(
        () => parseProjectVivaQuestions(response, [source]),
        throwsFormatException,
      );
    });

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
