class McqQuestion {
  const McqQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
}

class CodingTestCase {
  const CodingTestCase({
    required this.input,
    required this.expected,
    this.label = '',
  });

  final dynamic input;
  final dynamic expected;
  final String label;
}

class McqSkillTest {
  const McqSkillTest({
    required this.skill,
    required this.questions,
  });

  final String skill;
  final List<McqQuestion> questions;
}

const javascriptMcqs = <McqQuestion>[
  McqQuestion(
    question: 'Which value does `typeof []` return in JavaScript?',
    options: ['array', 'object', 'list', 'undefined'],
    correctIndex: 1,
  ),
  McqQuestion(
    question: 'Which operator compares value and type?',
    options: ['==', '=', '===', '!='],
    correctIndex: 2,
  ),
  McqQuestion(
    question: 'What does `Array.prototype.map()` return?',
    options: [
      'A new array',
      'The original array',
      'A boolean',
      'A single element',
    ],
    correctIndex: 0,
  ),
  McqQuestion(
    question: 'Which keyword declares a block-scoped variable?',
    options: ['var', 'let', 'define', 'static'],
    correctIndex: 1,
  ),
  McqQuestion(
    question: 'What is the result of `null == undefined`?',
    options: ['true', 'false', 'throws', 'undefined'],
    correctIndex: 0,
  ),
];

const mcqSkillTests = <McqSkillTest>[
  McqSkillTest(
    skill: 'HTML & CSS',
    questions: [
      McqQuestion(
        question: 'Which HTML element represents the main content?',
        options: ['header', 'main', 'aside', 'nav'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which attribute gives an image alternative text?',
        options: ['title', 'src', 'alt', 'href'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which CSS property controls text color?',
        options: ['font-color', 'text', 'color', 'foreground'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which display value uses the Flexbox layout model?',
        options: ['block', 'grid', 'flex', 'inline'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which CSS unit is relative to the root font size?',
        options: ['em', 'rem', 'vh', 'px'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which selector targets an element with id="app"?',
        options: ['.app', '#app', 'app', '*app'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which property adds space inside a border?',
        options: ['margin', 'padding', 'gap', 'outline'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which HTML element creates an unordered list?',
        options: ['ol', 'ul', 'li', 'dl'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which media query matches viewport widths of 600px or less?',
        options: [
          '@media (min-width: 1200px)',
          '@media (max-width: 600px)',
          '@media print',
          '@supports',
        ],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which CSS property controls stacking order?',
        options: ['position', 'z-index', 'order', 'display'],
        correctIndex: 1,
      ),
    ],
  ),
  McqSkillTest(
    skill: 'Python',
    questions: [
      McqQuestion(
        question: 'Which keyword defines a function?',
        options: ['function', 'def', 'func', 'define'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which built-in type is an ordered, mutable sequence?',
        options: ['tuple', 'set', 'list', 'dict'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which literal creates an empty dictionary in Python?',
        options: ['[]', '{}', '()', '<>'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which keyword handles an exception?',
        options: ['catch', 'except', 'error', 'rescue'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which operator checks equality?',
        options: ['=', '==', '!=', '==='],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which built-in reads a line from input?',
        options: ['read()', 'scan()', 'input()', 'getline()'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which method adds one item to a list?',
        options: ['push()', 'append()', 'add()', 'insertItem()'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which keyword creates a loop over a sequence?',
        options: ['repeat', 'foreach', 'for', 'loop'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which module is standard for JSON?',
        options: ['json', 'xml', 'data', 'parse'],
        correctIndex: 0,
      ),
      McqQuestion(
        question: 'What is the result of len([1, 2, 3])?',
        options: ['2', '3', '4', 'Error'],
        correctIndex: 1,
      ),
    ],
  ),
  McqSkillTest(
    skill: 'Flutter/Dart',
    questions: [
      McqQuestion(
        question: 'Which keyword prevents reassignment when a value is initialized at runtime?',
        options: ['var', 'const', 'final', 'static'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which widget lays out children vertically?',
        options: ['Row', 'Stack', 'Column', 'GridView'],
        correctIndex: 2,
      ),
      McqQuestion(
        question:
            'Which widget base class provides build() without a State object?',
        options: [
          'StatelessWidget',
          'StatefulWidget',
          'State',
          'InheritedWidget',
        ],
        correctIndex: 0,
      ),
      McqQuestion(
        question: 'Which State method schedules a rebuild after state changes?',
        options: ['setState', 'update', 'rebuild', 'refresh'],
        correctIndex: 0,
      ),
      McqQuestion(
        question: 'Which Dart core collection stores unique elements rather than key-value entries?',
        options: ['List', 'Map', 'Set', 'Queue'],
        correctIndex: 2,
      ),
      McqQuestion(
        question:
            'Which widget requires a padding value when wrapping a child?',
        options: ['Container', 'Padding', 'SizedBox', 'Align'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which API pushes a route onto Flutter’s imperative navigation stack?',
        options: [
          'Navigator.push',
          'RouteSettings',
          'MaterialPageRoute',
          'Navigator.pop',
        ],
        correctIndex: 0,
      ),
      McqQuestion(
        question: 'Which type annotation keeps a variable integer-typed while allowing null?',
        options: ['int', 'int?', 'final', 'dynamic!'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which widget is used for a scrollable list?',
        options: ['Column', 'ListView', 'Stack', 'Wrap'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which callback handles a button press?',
        options: ['onPressed', 'onTapUp', 'onClick', 'onAction'],
        correctIndex: 0,
      ),
    ],
  ),
  McqSkillTest(
    skill: 'SQL',
    questions: [
      McqQuestion(
        question: 'Which SQL query statement retrieves rows from a table?',
        options: ['GET', 'SELECT', 'READ', 'FETCH'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which clause filters rows?',
        options: ['ORDER BY', 'WHERE', 'GROUP BY', 'HAVING'],
        correctIndex: 1,
      ),
      McqQuestion(
        question:
            'Which join returns only rows with matching keys from both tables?',
        options: ['LEFT JOIN', 'RIGHT JOIN', 'INNER JOIN', 'CROSS JOIN'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which function counts rows?',
        options: ['SUM()', 'AVG()', 'COUNT()', 'MAX()'],
        correctIndex: 2,
      ),
      McqQuestion(
        question: 'Which clause groups rows?',
        options: ['WHERE', 'GROUP BY', 'ORDER BY', 'LIMIT'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which keyword removes duplicate rows?',
        options: ['UNIQUE', 'DISTINCT', 'ONLY', 'DEDUP'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which clause sorts results?',
        options: ['ORDER BY', 'SORT', 'WHERE', 'GROUP BY'],
        correctIndex: 0,
      ),
      McqQuestion(
        question: 'Which constraint uniquely identifies a row?',
        options: ['FOREIGN KEY', 'PRIMARY KEY', 'CHECK', 'NOT NULL'],
        correctIndex: 1,
      ),
      McqQuestion(
        question: 'Which statement adds rows?',
        options: ['INSERT', 'ADD', 'CREATE', 'UPDAT'],
        correctIndex: 0,
      ),
      McqQuestion(
        question:
            'In PostgreSQL and SQLite, which clause limits returned rows?',
        options: ['TOP', 'LIMIT', 'ROWS', 'FIRST'],
        correctIndex: 1,
      ),
    ],
  ),
];

const javascriptCodingProblem = '''
function solve(input) receives an array of integers and returns the second
largest distinct value, or null if none.
''';

const javascriptStaticExplainQuestions = <String>[
  'How does your solution find the second-largest distinct value?',
  'What should the function return when the input has fewer than two distinct values, and why?',
];

const javascriptCodingStarter = '''
function solve(input) {
  // Write your solution here.
}
''';

const javascriptTestCases = <CodingTestCase>[
  CodingTestCase(input: [], expected: null, label: 'Empty input'),
  CodingTestCase(input: [5], expected: null, label: 'Single value'),
  CodingTestCase(input: [5, 5], expected: null, label: 'Duplicate values'),
  CodingTestCase(input: [5, 4, 3], expected: 4, label: 'Ordered values'),
  CodingTestCase(input: [-1, -5, -2], expected: -2, label: 'Negative numbers'),
  CodingTestCase(
    input: [10, 9, 10, 8],
    expected: 9,
    label: 'Duplicate maximum',
  ),
];
