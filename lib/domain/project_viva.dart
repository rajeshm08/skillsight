import 'dart:convert';

const projectVivaBadgeThreshold = 70;
const maxVivaSourceFiles = 3;
const maxVivaSourceFileBytes = 12000;

bool earnsProjectVivaBadge(int score) => score >= projectVivaBadgeThreshold;

typedef GitHubRepositoryPath = ({String owner, String repository});

GitHubRepositoryPath parseGitHubRepositoryLink(String value) {
  final uri = Uri.tryParse(value.trim());
  final segments = uri?.pathSegments
      .where((segment) => segment.isNotEmpty)
      .toList();
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.toLowerCase() != 'github.com' ||
      uri.hasQuery ||
      uri.hasFragment ||
      segments == null ||
      segments.length != 2) {
    throw const FormatException('Enter a public GitHub repository URL.');
  }

  final owner = segments[0];
  final repository = segments[1].replaceFirst(RegExp(r'\.git$'), '');
  const namePattern = r'^[A-Za-z0-9_.-]+$';
  if (!RegExp(namePattern).hasMatch(owner) ||
      !RegExp(namePattern).hasMatch(repository)) {
    throw const FormatException('Enter a public GitHub repository URL.');
  }
  return (owner: owner, repository: repository);
}

class VivaSourceCandidate {
  const VivaSourceCandidate({required this.path, required this.size});

  final String path;
  final int size;
}

class GitHubSourceFile {
  const GitHubSourceFile({required this.path, required this.content});

  final String path;
  final String content;

  factory GitHubSourceFile.fromContentApi(
    String path,
    Map<String, dynamic> data,
  ) {
    final encoding = data['encoding'];
    final rawContent = data['content'];
    if (encoding != 'base64' || rawContent is! String) {
      throw const FormatException('GitHub returned invalid source content.');
    }
    final bytes = base64.decode(rawContent.replaceAll(RegExp(r'\s+'), ''));
    if (bytes.isEmpty || bytes.length > maxVivaSourceFileBytes) {
      throw const FormatException(
        'GitHub returned an unsupported source file.',
      );
    }
    return GitHubSourceFile(path: path, content: utf8.decode(bytes));
  }
}

class ProjectVivaQuestion {
  const ProjectVivaQuestion({
    required this.sourcePath,
    required this.startLine,
    required this.endLine,
    required this.question,
    required this.codeSnippet,
  });

  final String sourcePath;
  final int startLine;
  final int endLine;
  final String question;
  final String codeSnippet;
}

List<VivaSourceCandidate> selectVivaSourceFiles(Object? response) {
  if (response is! Map || response['tree'] is! List) {
    throw const FormatException('GitHub returned an invalid source tree.');
  }
  const extensions = {
    '.c',
    '.cc',
    '.cpp',
    '.css',
    '.dart',
    '.go',
    '.html',
    '.java',
    '.js',
    '.jsx',
    '.php',
    '.py',
    '.rb',
    '.rs',
    '.sql',
    '.swift',
    '.ts',
    '.tsx',
    '.vue',
  };
  const excludedDirectories = {
    '.git',
    'build',
    'dist',
    'node_modules',
    'vendor',
    'test',
    'tests',
    'integration_test',
    'test_driver',
    'tool',
    'generated',
    'config',
    'configs',
  };
  const appSourceDirectories = {
    'app',
    'backend',
    'client',
    'components',
    'frontend',
    'lib',
    'pages',
    'server',
    'source',
    'sources',
    'src',
  };
  final candidates = <VivaSourceCandidate>[];
  for (final item in response['tree'] as List) {
    if (item is! Map || item['type'] != 'blob') {
      continue;
    }
    final path = item['path'];
    final size = item['size'];
    if (path is! String ||
        size is! int ||
        size < 1 ||
        size > maxVivaSourceFileBytes ||
        path.startsWith('/') ||
        path.contains('\\')) {
      continue;
    }
    final segments = path.split('/');
    final lowerPath = path.toLowerCase();
    final extensionIndex = lowerPath.lastIndexOf('.');
    if (extensionIndex < 0) {
      continue;
    }
    final extension = lowerPath.substring(extensionIndex);
    final fileName = segments.last.toLowerCase();
    if (segments.any(
          (segment) => segment.isEmpty || segment == '.' || segment == '..',
        ) ||
        segments.any(
          (segment) =>
              segment.startsWith('.') ||
              excludedDirectories.contains(segment.toLowerCase()),
        ) ||
        _isGeneratedOrConfigFile(fileName) ||
        !extensions.contains(extension)) {
      continue;
    }
    candidates.add(VivaSourceCandidate(path: path, size: size));
  }
  candidates.sort((first, second) {
    final firstIsAppSource = _isAppSourcePath(first.path, appSourceDirectories);
    final secondIsAppSource = _isAppSourcePath(
      second.path,
      appSourceDirectories,
    );
    if (firstIsAppSource != secondIsAppSource) {
      return firstIsAppSource ? -1 : 1;
    }
    final depth = first.path
        .split('/')
        .length
        .compareTo(second.path.split('/').length);
    return depth == 0 ? first.path.compareTo(second.path) : depth;
  });
  return candidates.take(maxVivaSourceFiles).toList();
}

bool _isAppSourcePath(String path, Set<String> sourceDirectories) {
  final segments = path.split('/');
  final sourceIndex = segments.indexWhere(
    (segment) => sourceDirectories.contains(segment.toLowerCase()),
  );
  const nonAppAncestors = {
    'docs',
    'documentation',
    'examples',
    'sample',
    'samples',
    'storybook',
    'website',
  };
  return sourceIndex >= 0 &&
      sourceIndex <= 2 &&
      !segments
          .take(sourceIndex)
          .any((segment) => nonAppAncestors.contains(segment.toLowerCase()));
}

bool _isGeneratedOrConfigFile(String fileName) {
  if (fileName == 'analysis_options.dart' ||
      fileName == 'firebase_options.dart' ||
      fileName.startsWith('tsconfig.') ||
      fileName.startsWith('jsconfig.') ||
      fileName.contains('generated')) {
    return true;
  }
  return RegExp(r'(?:\.g|\.freezed|\.mocks|\.gr|\.generated)\.[^.]+$')
          .hasMatch(fileName) ||
      RegExp(r'(^|[._-])(config|configuration|settings)([._-]|$)')
          .hasMatch(fileName);
}

List<ProjectVivaQuestion> parseProjectVivaQuestions(
  Object? response,
  Iterable<GitHubSourceFile> sourceFiles,
) {
  if (response is! List || response.length != 3) {
    throw const FormatException('AI did not return exactly 3 viva questions.');
  }
  const requiredFocuses = {'data_flow', 'design_choice', 'edge_case'};
  final seenFocuses = <String>{};
  final filesByPath = <String, GitHubSourceFile>{
    for (final file in sourceFiles) file.path: file,
  };
  final questions = <ProjectVivaQuestion>[];
  for (final item in response) {
    if (item is! Map ||
        item['path'] is! String ||
        item['startLine'] is! int ||
        item['endLine'] is! int ||
        item['focus'] is! String ||
        item['question'] is! String) {
      throw const FormatException(
        'AI returned invalid project viva questions.',
      );
    }
    final path = (item['path'] as String).trim();
    final startLine = item['startLine'] as int;
    final endLine = item['endLine'] as int;
    final focus = item['focus'] as String;
    final question = (item['question'] as String).trim();
    final file = filesByPath[path];
    if (file == null ||
        !requiredFocuses.contains(focus) ||
        !seenFocuses.add(focus) ||
        startLine < 1 ||
        endLine < startLine ||
        endLine - startLine + 1 > 15 ||
        question.length > 300 ||
        !_isHowOrWhyQuestion(question) ||
        _asksForRecall(question)) {
      throw const FormatException(
        'AI returned invalid project viva questions.',
      );
    }
    final lines = file.content.replaceAll('\r\n', '\n').split('\n');
    if (endLine > lines.length) {
      throw const FormatException(
        'AI returned invalid source line references.',
      );
    }
    final snippet = lines.sublist(startLine - 1, endLine).join('\n').trim();
    if (snippet.isEmpty) {
      throw const FormatException('AI returned an empty source excerpt.');
    }
    questions.add(
      ProjectVivaQuestion(
        sourcePath: path,
        startLine: startLine,
        endLine: endLine,
        question: question,
        codeSnippet: snippet,
      ),
    );
  }
  if (seenFocuses.length != requiredFocuses.length) {
    throw const FormatException('AI omitted a required project viva focus.');
  }
  return questions;
}

bool _isHowOrWhyQuestion(String question) =>
    RegExp(r'^(how|why)\b', caseSensitive: false).hasMatch(question);

bool _asksForRecall(String question) => RegExp(
  r'\b(literal string|button label|file name|filename|exact (string|text|message)|recall|what (string|message|text)|which (string|message|text))\b',
  caseSensitive: false,
).hasMatch(question);

bool containsPotentialSecret(String source) {
  const patterns = [
    r'-----BEGIN [A-Z ]*PRIVATE KEY-----',
    r'\bAKIA[0-9A-Z]{16}\b',
    r'\bgh[pousr]_[A-Za-z0-9]{30,}\b',
    r'\bAIza[0-9A-Za-z_-]{30,}\b',
    r'''(api[_-]?key|access[_-]?token|password|secret)\s*[:=]\s*["'][^"']{8,}["']''',
  ];
  return patterns.any(
    (pattern) => RegExp(pattern, caseSensitive: false).hasMatch(source),
  );
}

List<Map<String, String>> vivaSourcePayload(
  Iterable<GitHubSourceFile> files,
) => files
    .map((file) => <String, String>{'path': file.path, 'content': file.content})
    .toList();
