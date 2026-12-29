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
    if (segments.any(
          (segment) => segment.isEmpty || segment == '.' || segment == '..',
        ) ||
        segments.any((segment) => excludedDirectories.contains(segment)) ||
        !extensions.contains(extension)) {
      continue;
    }
    candidates.add(VivaSourceCandidate(path: path, size: size));
  }
  candidates.sort((first, second) {
    final depth = first.path
        .split('/')
        .length
        .compareTo(second.path.split('/').length);
    return depth == 0 ? first.path.compareTo(second.path) : depth;
  });
  return candidates.take(maxVivaSourceFiles).toList();
}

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
