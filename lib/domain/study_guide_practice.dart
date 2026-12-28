import 'dart:math';

class StudyGuideQuestion {
  const StudyGuideQuestion({
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;

  String get correctAnswer => options[answerIndex];
}

class StudyGuideTopic {
  const StudyGuideTopic({
    required this.title,
    required this.lesson,
    required this.example,
    required this.questions,
  });

  final String title;
  final String lesson;
  final String example;
  final List<StudyGuideQuestion> questions;
}

StudyGuideQuestion _question(
  String question,
  List<String> options,
  int answerIndex,
  String explanation,
) => StudyGuideQuestion(
  question: question,
  options: options,
  answerIndex: answerIndex,
  explanation: explanation,
);

final studyGuideTopicLessons = <String, List<StudyGuideTopic>>{
  'JavaScript': [
    StudyGuideTopic(
      title: 'Variables and types',
      lesson: 'Use const for values you will not reassign. Use let when a value must change. JavaScript has strings, numbers, booleans, and other types.',
      example: "const name = 'Mina';\nlet visits = 0;\nvisits += 1;",
      questions: [
        _question(
          'Which declaration cannot be reassigned?',
          ['const', 'let', 'var', 'function'],
          0,
          'A const binding cannot be assigned a new value.',
        ),
        _question(
          'What is the value of typeof 7?',
          ['number', 'integer', 'string', 'boolean'],
          0,
          'JavaScript reports numeric values with the type number.',
        ),
        _question(
          'Which operator compares both value and type?',
          ['===', '==', '=', '!=='],
          0,
          'The strict equality operator checks both value and type.',
        ),
        _question(
          'What does typeof null return in JavaScript?',
          ['object', 'null', 'undefined', 'number'],
          0,
          'This is a long-standing JavaScript quirk: typeof null is object.',
        ),
        _question(
          'Which syntax creates a template string?',
          [
            r'`Hello ${name}`',
            r'"Hello ${name}"',
            r"'Hello ${name}'",
            'Hello + {name}',
          ],
          0,
          r'Template strings use backticks and can interpolate with ${...}.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Functions and arrays',
      lesson: 'Functions group steps you can reuse. Array methods such as map and filter create useful results without changing what the task means.',
      example: 'const doubled = [1, 2].map((n) => n * 2);',
      questions: [
        _question(
          'What does map return?',
          [
            'A new array of transformed values',
            'The first matching value',
            'A boolean',
            'The original array only',
          ],
          0,
          'map calls its callback for each item and returns a new array.',
        ),
        _question(
          'Which method keeps items that pass a condition?',
          ['filter', 'map', 'join', 'push'],
          0,
          'filter returns a new array containing items whose callback is true.',
        ),
        _question(
          'What does this return: [2, 4].find(n => n > 2)?',
          ['4', '2', 'true', '[4]'],
          0,
          'find returns the first element that passes the condition.',
        ),
        _question(
          'Which syntax gives a default parameter?',
          [
            'function greet(name = "Sam") {}',
            'function greet(name := "Sam") {}',
            'function greet(name || "Sam") {}',
            'function greet(default name) {}',
          ],
          0,
          'A parameter can have a default value in its declaration.',
        ),
        _question(
          'What does [...items] create for an array?',
          ['A shallow copy', 'A sorted array', 'A frozen array', 'A string'],
          0,
          'The spread syntax copies the array elements into a new array.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Objects and async JavaScript',
      lesson: 'Objects store named values. Promises represent work that finishes later, and await lets an async function wait for that result.',
      example: 'const user = { name: "Sam" };\nconst name = user.name;\nconst response = await fetch("/api");',
      questions: [
        _question(
          'How do you read the name property?',
          ['user.name', 'user->name', 'user[name()]', 'name.user'],
          0,
          'Dot notation reads an object property by its key.',
        ),
        _question(
          'What keyword lets a function use await?',
          ['async', 'defer', 'promise', 'yield'],
          0,
          'An async function can use await to wait for a promise.',
        ),
        _question(
          'What does await do with a promise?',
          [
            'Waits for it to settle and gives its result',
            'Starts a new thread',
            'Turns it into a callback',
            'Cancels it',
          ],
          0,
          'await pauses that async function until the promise settles.',
        ),
        _question(
          'What does optional chaining user?.name do?',
          [
            'Reads name only if user is not nullish',
            'Creates name if missing',
            'Always throws when user is null',
            'Compares user and name',
          ],
          0,
          'Optional chaining safely stops when the receiver is null or undefined.',
        ),
        _question(
          'What is a Promise rejection commonly used for?',
          [
            'Reporting an asynchronous failure',
            'Declaring an object',
            'Repeating a loop',
            'Sorting an array',
          ],
          0,
          'A rejected promise represents a failed asynchronous operation.',
        ),
      ],
    ),
  ],
  'HTML & CSS': [
    StudyGuideTopic(
      title: 'Semantic HTML',
      lesson: 'Choose HTML elements for their meaning. Labels, headings, and alt text help people and assistive technology understand a page.',
      example:
          '<label for="email">Email</label>\n<input id="email" type="email">',
      questions: [
        _question(
          'Which element labels a main page section?',
          ['<main>', '<span>', '<b>', '<i>'],
          0,
          '<main> identifies the page’s primary content.',
        ),
        _question(
          'How should a label connect to an input?',
          [
            'Use matching for and id values',
            'Put both in a style attribute',
            'Use the input name as a class',
            'Add a title to the form',
          ],
          0,
          'A label’s for value should match the input id.',
        ),
        _question(
          'What should useful image alt text contain?',
          [
            'A concise description of the image purpose',
            'The image file path',
            'Every CSS rule',
            'A repeated caption only',
          ],
          0,
          'Alt text communicates the meaningful image content or purpose.',
        ),
        _question(
          'Which element is intended for a page navigation region?',
          ['<nav>', '<section>', '<aside>', '<footer>'],
          0,
          '<nav> marks a major navigation section.',
        ),
        _question(
          'Which element is the best choice for a clickable action?',
          ['<button>', '<div>', '<span>', '<label>'],
          0,
          '<button> provides built-in keyboard and action semantics.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'The box model and flexbox',
      lesson: 'Every element has content, padding, border, and margin. Flexbox lays out items along a row or column.',
      example: '.row { display: flex; gap: 1rem; }\n.card { box-sizing: border-box; padding: 1rem; }',
      questions: [
        _question(
          'Which box-model area is outside the border?',
          ['Margin', 'Padding', 'Content', 'Outline width'],
          0,
          'Margin is the space outside an element’s border.',
        ),
        _question(
          'Which property enables flex layout on a container?',
          ['display: flex', 'position: flex', 'layout: row', 'flex: display'],
          0,
          'Setting display to flex makes the element a flex container.',
        ),
        _question(
          'Which flex property aligns items on the main axis?',
          ['justify-content', 'align-content', 'font-align', 'item-position'],
          0,
          'justify-content distributes items along the main axis.',
        ),
        _question(
          'What does box-sizing: border-box do?',
          [
            'Includes padding and border in the declared size',
            'Removes the border',
            'Moves margin inside content',
            'Makes every box flexible',
          ],
          0,
          'With border-box, declared width includes content, padding, and border.',
        ),
        _question(
          'What does gap set in a flex container?',
          [
            'Space between items',
            'Space outside the container only',
            'Text line height',
            'Border thickness',
          ],
          0,
          'gap controls spacing between flex items.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Grid and responsive design',
      lesson: 'CSS Grid helps create rows and columns. Media queries change a layout when the available screen size changes.',
      example: '.cards { display: grid; grid-template-columns: repeat(2, 1fr); }\n@media (max-width: 600px) { .cards { grid-template-columns: 1fr; } }',
      questions: [
        _question(
          'Which property defines grid columns?',
          [
            'grid-template-columns',
            'grid-column-count',
            'column-layout',
            'grid-flow-columns',
          ],
          0,
          'grid-template-columns sets the grid’s column tracks.',
        ),
        _question(
          'What does 1fr mean in a grid track?',
          [
            'A share of available space',
            'One fixed pixel',
            'One font size',
            'One row',
          ],
          0,
          'fr units divide available grid space into proportions.',
        ),
        _question(
          'What does a media query test?',
          [
            'A device or viewport condition',
            'The HTML title',
            'A database value',
            'The current URL only',
          ],
          0,
          'Media queries apply styles when conditions such as viewport width match.',
        ),
        _question(
          'Which meta setting helps mobile pages use device width?',
          [
            'width=device-width',
            'scale=desktop',
            'viewport=full',
            'mobile=true',
          ],
          0,
          'The viewport meta tag commonly sets width=device-width.',
        ),
        _question(
          'What is a responsive layout designed to do?',
          [
            'Adapt to different screen sizes',
            'Use only fixed pixel widths',
            'Disable small screens',
            'Hide all navigation',
          ],
          0,
          'Responsive layouts adapt to the available viewport.',
        ),
      ],
    ),
  ],
  'Python': [
    StudyGuideTopic(
      title: 'Syntax and collections',
      lesson: 'Python uses indentation to group code. Lists keep ordered items, dictionaries map keys to values, and sets hold unique values.',
      example: 'names = ["Ari", "Bo"]\nuser = {"name": "Ari"}',
      questions: [
        _question(
          'Which collection stores key-value pairs?',
          ['dict', 'list', 'tuple', 'set'],
          0,
          'A dictionary maps keys to values.',
        ),
        _question(
          'Which collection is ordered and mutable?',
          ['list', 'tuple', 'frozenset', 'str only'],
          0,
          'A list preserves order and can be changed.',
        ),
        _question(
          'What does a set do with duplicate values?',
          [
            'Keeps only unique values',
            'Sorts them automatically',
            'Turns them into keys',
            'Raises an error',
          ],
          0,
          'A set stores unique elements.',
        ),
        _question(
          'What starts an indented code block in Python?',
          [':', '{', 'then', '=>'],
          0,
          'A colon introduces a suite such as an if or function body.',
        ),
        _question(
          'What does len([3, 4, 5]) return?',
          ['3', '2', '5', '[3, 4, 5]'],
          0,
          'len returns the number of items in the list.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Functions and modules',
      lesson: 'Functions package reusable steps. Parameters receive inputs, return sends a result back, and modules keep related code together.',
      example: 'def double(value):\n    return value * 2',
      questions: [
        _question(
          'Which keyword defines a function?',
          ['def', 'func', 'function', 'make'],
          0,
          'Python function definitions begin with def.',
        ),
        _question(
          'What does return do?',
          [
            'Sends a result back to the caller',
            'Prints a value only',
            'Repeats a function',
            'Imports a module',
          ],
          0,
          'return ends the function and provides its result.',
        ),
        _question(
          'How do you import the math module?',
          ['import math', 'include math', 'using math', 'require(math)'],
          0,
          'Python uses import to load a module.',
        ),
        _question(
          'What does a parameter name represent in a function definition?',
          [
            'A named input slot',
            'A fixed output',
            'A module path',
            'A loop condition',
          ],
          0,
          'A parameter receives a value when the function is called.',
        ),
        _question(
          'What does a function return when it has no return statement?',
          ['None', '0', 'False', 'An empty list'],
          0,
          'A Python function without an explicit return returns None.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Files and simple data processing',
      lesson: 'Use a with block to close files safely. The csv module can read rows so a program can summarize tabular data.',
      example: 'with open("data.txt", encoding="utf-8") as file:\n    text = file.read()',
      questions: [
        _question(
          'Why use with open(...) for a file?',
          [
            'It closes the file when the block ends',
            'It encrypts the file',
            'It sorts its lines',
            'It skips permissions',
          ],
          0,
          'The context manager closes the file even if an error occurs.',
        ),
        _question(
          'Which mode opens a file for reading text?',
          ['"r"', '"w"', '"a"', '"x"'],
          0,
          'The r mode opens an existing file for reading.',
        ),
        _question(
          'Which standard module reads CSV rows?',
          ['csv', 'json', 'math', 'pathlib'],
          0,
          'Python’s csv module reads and writes comma-separated data.',
        ),
        _question(
          'What does csv.DictReader provide for each row?',
          [
            'A mapping from column names to values',
            'A compiled function',
            'A database connection',
            'A sorted set',
          ],
          0,
          'DictReader uses the header row as keys for row mappings.',
        ),
        _question(
          'What is a good way to handle a file-not-found error?',
          [
            'Catch FileNotFoundError when recovery is needed',
            'Ignore every exception',
            'Convert the path to a number',
            'Retry forever',
          ],
          0,
          'Handle the specific exception when the program can recover or explain the issue.',
        ),
      ],
    ),
  ],
  'Flutter/Dart': [
    StudyGuideTopic(
      title: 'Dart syntax and collections',
      lesson: 'Dart variables can be final or changeable. Lists keep ordered values, and nullable types use a question mark.',
      example: 'final names = <String>["Ari", "Bo"];\nString? nickname;',
      questions: [
        _question(
          'Which declaration can be assigned only once?',
          ['final', 'var', 'late var', 'dynamic'],
          0,
          'A final variable is assigned once and cannot be reassigned.',
        ),
        _question(
          'What does String? mean in Dart?',
          [
            'A String value or null',
            'Only an empty String',
            'A list of Strings',
            'A String that must be final',
          ],
          0,
          'The question mark makes the type nullable.',
        ),
        _question(
          'Which collection keeps values in order?',
          ['List', 'Set', 'Map', 'Record key'],
          0,
          'A List is an ordered collection.',
        ),
        _question(
          'What does ?. do in an expression?',
          [
            'Accesses a member only when the receiver is not null',
            'Asserts a value is null',
            'Declares a nullable type',
            'Compares two types',
          ],
          0,
          'The null-aware access operator stops if its receiver is null.',
        ),
        _question(
          'How do you create an empty set of strings?',
          ['<String>{}', '<String>[]', 'String{}', 'Set<String>(){}'],
          0,
          'A set literal uses braces, with a type argument when needed.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Flutter widgets and layout',
      lesson: 'Flutter screens are widget trees. Row lays out children horizontally, and Expanded shares remaining space.',
      example: 'Row(children: [\n  const Icon(Icons.star),\n  Expanded(child: Text("Saved")),\n])',
      questions: [
        _question(
          'Which widget arranges children vertically?',
          ['Column', 'Row', 'Stack', 'Wrap only'],
          0,
          'Column lays out its children vertically.',
        ),
        _question(
          'What does Expanded do inside a Row or Column?',
          [
            'Uses available main-axis space',
            'Adds an app bar',
            'Makes a widget scrollable',
            'Removes constraints',
          ],
          0,
          'Expanded fills the remaining space along the flex layout’s main axis.',
        ),
        _question(
          'Which widget adds space around a child?',
          ['Padding', 'Scaffold', 'MaterialApp', 'IconTheme'],
          0,
          'Padding insets its child by the specified amounts.',
        ),
        _question(
          'What does a Scaffold commonly provide?',
          [
            'A standard screen structure such as app bar and body',
            'A database',
            'A Dart compiler',
            'A network request',
          ],
          0,
          'Scaffold provides common Material page structure.',
        ),
        _question(
          'When should a widget be const?',
          [
            'When it and its inputs are compile-time constant',
            'Whenever it has state',
            'Only inside a Row',
            'When it performs network work',
          ],
          0,
          'const can be used when the widget configuration is compile-time constant.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'State and navigation',
      lesson: 'State is data that can change and affect the UI. Navigator pushes a page and can later pop it.',
      example: 'setState(() => count++);\nNavigator.of(context).push(MaterialPageRoute(builder: (_) => const DetailsPage()));',
      questions: [
        _question(
          'What does setState tell a StatefulWidget to do?',
          [
            'Rebuild after its state changes',
            'Save to Firestore',
            'Open a browser tab',
            'Create a new isolate',
          ],
          0,
          'setState schedules a rebuild after the state is updated.',
        ),
        _question(
          'What does Navigator.pop(context) usually do?',
          [
            'Return to the previous route',
            'Push a route',
            'Rebuild every widget',
            'Close the app process',
          ],
          0,
          'pop removes the current route from the navigation stack.',
        ),
        _question(
          'Which widget owns mutable widget state?',
          ['StatefulWidget', 'StatelessWidget', 'Text', 'Icon'],
          0,
          'A StatefulWidget works with a State object that can change over time.',
        ),
        _question(
          'Why check mounted after an async wait before setState?',
          [
            'The State may have been removed from the tree',
            'It makes the request faster',
            'It clears the navigator',
            'It changes null safety',
          ],
          0,
          'A widget may be disposed while asynchronous work is running.',
        ),
        _question(
          'What does Navigator.push do?',
          [
            'Adds a route to the navigation stack',
            'Removes the current route',
            'Changes a theme',
            'Builds a widget twice',
          ],
          0,
          'push displays a new route above the current route.',
        ),
      ],
    ),
  ],
  'SQL': [
    StudyGuideTopic(
      title: 'SELECT and filtering',
      lesson: 'SELECT chooses columns. WHERE keeps rows that match a condition, and ORDER BY sorts the output.',
      example: 'SELECT name FROM users WHERE active = 1 ORDER BY name;',
      questions: [
        _question(
          'Which clause filters rows before grouping?',
          ['WHERE', 'ORDER BY', 'SELECT', 'LIMIT'],
          0,
          'WHERE filters individual rows.',
        ),
        _question(
          'How should SQL test for a missing value?',
          ['IS NULL', '= NULL', '== NULL', 'NULL()'],
          0,
          'SQL uses IS NULL because NULL is not compared with ordinary equality.',
        ),
        _question(
          'Which clause sorts query results?',
          ['ORDER BY', 'GROUP BY', 'HAVING', 'VALUES'],
          0,
          'ORDER BY sorts rows by one or more expressions.',
        ),
        _question(
          'What does LIMIT 5 do in SQLite?',
          [
            'Returns at most five rows',
            'Skips five columns',
            'Changes five values',
            'Creates five tables',
          ],
          0,
          'LIMIT caps the number of rows returned.',
        ),
        _question(
          'What does SELECT name, city choose?',
          [
            'The name and city columns',
            'Rows named name and city',
            'Two tables',
            'A new table',
          ],
          0,
          'The SELECT list identifies columns to return.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Joins',
      lesson: 'A join combines related rows from tables. Use a key shared by the tables to match records.',
      example: 'SELECT orders.id, customers.name\nFROM orders JOIN customers ON orders.customer_id = customers.id;',
      questions: [
        _question(
          'What does an INNER JOIN return?',
          [
            'Rows with matches on both sides',
            'Every left row regardless of a match',
            'Only unmatched rows',
            'One random row',
          ],
          0,
          'An inner join keeps pairs that satisfy the join condition.',
        ),
        _question(
          'What does a LEFT JOIN preserve?',
          [
            'All rows from the left table',
            'Only rows from the right table',
            'Only matching columns',
            'No unmatched rows',
          ],
          0,
          'A left join includes all left-table rows, with nulls where there is no right match.',
        ),
        _question(
          'What is the purpose of an ON clause in a join?',
          [
            'Defines how rows from tables match',
            'Sorts the result',
            'Renames the database',
            'Limits the result count',
          ],
          0,
          'ON provides the join condition linking records.',
        ),
        _question(
          'Which pair commonly links orders to customers?',
          [
            'orders.customer_id = customers.id',
            'orders.total = customers.name',
            'orders.id = customers.city',
            'orders.date = customers.id',
          ],
          0,
          'A foreign key such as customer_id commonly references customers.id.',
        ),
        _question(
          'What value may appear for a right-table column with no LEFT JOIN match?',
          ['NULL', '0 always', 'An empty table', 'The left key'],
          0,
          'Unmatched right-side columns are represented as NULL.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Grouping and aggregate queries',
      lesson: 'Aggregate functions summarize rows. GROUP BY makes one result group per key, while HAVING filters groups.',
      example: 'SELECT department, COUNT(*)\nFROM staff\nGROUP BY department\nHAVING COUNT(*) > 1;',
      questions: [
        _question(
          'Which function counts rows?',
          ['COUNT(*)', 'SUM(*)', 'ROW(*)', 'TOTAL ROWS'],
          0,
          'COUNT(*) counts rows in each result group.',
        ),
        _question(
          'Which clause creates groups for aggregate functions?',
          ['GROUP BY', 'ORDER BY', 'WHERE', 'LIMIT'],
          0,
          'GROUP BY partitions rows into groups for aggregation.',
        ),
        _question(
          'Which clause filters groups after aggregation?',
          ['HAVING', 'WHERE', 'FROM', 'VALUES'],
          0,
          'HAVING applies conditions to aggregated groups.',
        ),
        _question(
          'What does AVG(price) calculate?',
          [
            'The average price',
            'The largest price',
            'The number of prices',
            'The text length',
          ],
          0,
          'AVG computes the arithmetic mean of non-null values.',
        ),
        _question(
          'What does SUM(amount) return?',
          [
            'The total of amount values',
            'The average value',
            'The first row',
            'The number of groups',
          ],
          0,
          'SUM adds the non-null values in its group.',
        ),
      ],
    ),
  ],
  'Excel': [
    StudyGuideTopic(
      title: 'Tables and formatting',
      lesson: 'Tables keep related rows together and can expand as data is added. Clear formatting makes values easier to scan.',
      example: '=SUM(Table1[Amount])',
      questions: [
        _question(
          'What does an Excel table provide for a data range?',
          [
            'Headers and structured references',
            'A programming language',
            'A new workbook',
            'A database server',
          ],
          0,
          'Tables organize ranges and support structured column references.',
        ),
        _question(
          'Which symbol starts a formula in Excel?',
          ['=', '#', '@', ':'],
          0,
          'Excel formulas begin with an equals sign.',
        ),
        _question(
          'What does sorting A to Z do for text?',
          [
            'Orders values alphabetically',
            'Removes duplicates automatically',
            'Adds a formula',
            'Changes cell type',
          ],
          0,
          'A-to-Z sort orders text in ascending alphabetical order.',
        ),
        _question(
          'What is conditional formatting used for?',
          [
            'Format cells when rules match',
            'Change formulas into values',
            'Create a new sheet',
            'Import a database',
          ],
          0,
          'Conditional formatting changes appearance based on cell values or rules.',
        ),
        _question(
          'Why use a table header row?',
          [
            'It names each data column',
            'It locks all cells',
            'It hides formulas',
            'It sorts every sheet',
          ],
          0,
          'Headers identify the meaning of values in each column.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Lookup and conditional formulas',
      lesson: 'Formulas can look up related values or make a decision. A cell reference can move when a formula is copied.',
      example: '=IF(B2>=50,"Pass","Try again")',
      questions: [
        _question(
          'What does IF(test, a, b) return when test is true?',
          ['a', 'b', 'The test text', 'A cell address'],
          0,
          'IF returns its second argument when the logical test is true.',
        ),
        _question(
          'What does COUNTIF count?',
          [
            'Cells matching one condition',
            'All worksheets',
            'Only blank rows',
            'Formula errors only',
          ],
          0,
          'COUNTIF counts cells in a range that meet a criterion.',
        ),
        _question(
          r'What does $A$1 represent?',
          [
            'An absolute reference to column A and row 1',
            'A relative reference',
            'A named formula',
            'A sheet name',
          ],
          0,
          'Dollar signs lock both the column and row when copying a formula.',
        ),
        _question(
          'What is XLOOKUP commonly used for?',
          [
            'Find a matching value and return a related value',
            'Format a chart',
            'Count blank worksheets',
            'Sort a table',
          ],
          0,
          'XLOOKUP searches a range and returns a corresponding result.',
        ),
        _question(
          'What does IFERROR(value, fallback) do?',
          [
            'Returns fallback if value is an error',
            'Always returns an error',
            'Rounds value',
            'Counts errors in a sheet',
          ],
          0,
          'IFERROR substitutes its fallback when the expression evaluates to an error.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Pivot tables and charts',
      lesson: 'A PivotTable summarizes many rows by categories. A chart can show the summary in a visual form.',
      example: 'Rows: Department\nValues: Sum of Amount',
      questions: [
        _question(
          'What is a PivotTable mainly used for?',
          [
            'Summarizing and grouping data',
            'Writing application code',
            'Changing file permissions',
            'Creating a database key',
          ],
          0,
          'PivotTables group and aggregate data interactively.',
        ),
        _question(
          'Which field area groups categories in a PivotTable?',
          ['Rows', 'Values only', 'Formula bar', 'Name box'],
          0,
          'The Rows area lists categories down the PivotTable.',
        ),
        _question(
          'What does refreshing a PivotTable do?',
          [
            'Recalculates it from its source data',
            'Deletes the source data',
            'Changes all values to text',
            'Publishes a workbook',
          ],
          0,
          'Refresh updates the PivotTable using its current source data.',
        ),
        _question(
          'Which chart is useful for showing a trend over time?',
          ['Line chart', 'Pie chart only', 'Text box', 'Scatter label'],
          0,
          'Line charts are commonly used to show change over ordered time.',
        ),
        _question(
          'Why should chart labels be clear?',
          [
            'So readers can interpret the values and categories',
            'To change the source formulas',
            'To hide missing data',
            'To increase file size',
          ],
          0,
          'Labels explain what the chart’s axes and series represent.',
        ),
      ],
    ),
  ],
  'React': [
    StudyGuideTopic(
      title: 'Components and JSX',
      lesson: 'A React component is a function that returns UI. JSX lets you describe elements using JavaScript expressions.',
      example: 'function Greeting() {\n  return <h1>Hello</h1>;\n}',
      questions: [
        _question(
          'What does a function component return?',
          [
            'React UI such as JSX',
            'A CSS file only',
            'A database table',
            'A browser window',
          ],
          0,
          'A React component returns the UI it describes.',
        ),
        _question(
          'How do you include a JavaScript value in JSX?',
          ['{value}', '[value]', '(value)', '<value>'],
          0,
          'Curly braces embed a JavaScript expression in JSX.',
        ),
        _question(
          'Which attribute is used instead of class in JSX?',
          ['className', 'cssClass', 'class-name', 'styleClass'],
          0,
          'JSX uses className for the HTML class attribute.',
        ),
        _question(
          'Why should list elements have stable keys?',
          [
            'Help React identify items between renders',
            'Set their CSS color',
            'Make text bold',
            'Store user passwords',
          ],
          0,
          'Keys let React match list items as the list changes.',
        ),
        _question(
          'What is a component name conventionally written as?',
          [
            'PascalCase',
            'all lowercase',
            'snake_case only',
            'UPPER_SNAKE_CASE',
          ],
          0,
          'React component names begin with an uppercase letter.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Props and state',
      lesson: 'Props pass data into a component. State stores values that can change and cause the component to render again.',
      example: 'function Badge({ label }) {\n  return <span>{label}</span>;\n}',
      questions: [
        _question(
          'How should a component treat its props?',
          [
            'As read-only inputs',
            'As global mutable variables',
            'As DOM nodes',
            'As CSS selectors',
          ],
          0,
          'A component should not mutate the props it receives.',
        ),
        _question(
          'What does useState return?',
          [
            'The current state and a setter',
            'A promise and a timer',
            'A DOM node',
            'A route and a URL',
          ],
          0,
          'useState returns a state value and a function that updates it.',
        ),
        _question(
          'What happens after calling a state setter?',
          [
            'React schedules a render with the new state',
            'The page reloads automatically',
            'The component is deleted',
            'The browser closes',
          ],
          0,
          'Updating state tells React to render with the updated value.',
        ),
        _question(
          'Where should state live when two components need to share it?',
          [
            'In their closest common parent',
            'In a CSS file',
            'In each child separately',
            'In the HTML title',
          ],
          0,
          'Lifting shared state to the closest common parent allows both children to use it.',
        ),
        _question(
          'What is a controlled input value connected to?',
          [
            'React state',
            'A CSS class only',
            'The browser URL only',
            'A component key',
          ],
          0,
          'A controlled input receives its value from React state and updates through a handler.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Hooks and routing',
      lesson: 'Hooks add features such as state and effects to function components. Effects are for synchronizing with external systems.',
      example: 'useEffect(() => {\n  document.title = title;\n}, [title]);',
      questions: [
        _question(
          'Where should React hooks be called?',
          [
            'At the top level of a component or custom hook',
            'Inside any loop',
            'Only in event handlers',
            'Inside a CSS rule',
          ],
          0,
          'Hooks must be called in a consistent order at the top level.',
        ),
        _question(
          'What does an effect dependency array control?',
          [
            'When the effect is re-run',
            'Which component is the parent',
            'The JSX indentation',
            'The route name',
          ],
          0,
          'React compares dependencies to decide whether to rerun the effect.',
        ),
        _question(
          'What may an effect return for cleanup?',
          [
            'A cleanup function',
            'A JSX element',
            'A state tuple',
            'A route object',
          ],
          0,
          'The effect can return a function to clean up subscriptions or other work.',
        ),
        _question(
          'What is client-side routing used for?',
          [
            'Show different views for application URLs',
            'Style button borders',
            'Store component state in CSS',
            'Compile JSX',
          ],
          0,
          'A router maps application URLs to views without a full page navigation.',
        ),
        _question(
          'Why avoid using an effect for a value derived from props?',
          [
            'It can often be calculated during render without extra state',
            'Effects cannot read props',
            'Props are always strings',
            'It disables routing',
          ],
          0,
          'Derived values usually do not need duplicated state or an effect.',
        ),
      ],
    ),
  ],
  'Firebase': [
    StudyGuideTopic(
      title: 'Firebase project setup',
      lesson: 'A Firebase app connects your client to one configured Firebase project. Initialize it before using Firebase products.',
      example: 'await Firebase.initializeApp(\n  options: DefaultFirebaseOptions.currentPlatform,\n);',
      questions: [
        _question(
          'What does Firebase.initializeApp configure?',
          [
            'The Firebase app instance for a project',
            'A SQL table',
            'A Flutter route',
            'A browser cookie',
          ],
          0,
          'Initialization configures the Firebase app used by SDK products.',
        ),
        _question(
          'Where should client Firebase configuration come from?',
          [
            'The project-specific Firebase app options',
            'A user password',
            'A random project ID',
            'A Firestore document read at startup',
          ],
          0,
          'Use the options generated for the intended Firebase project and platform.',
        ),
        _question(
          'What is Firebase Emulator Suite useful for?',
          [
            'Local development and testing against emulated services',
            'Publishing an app store build',
            'Replacing authentication rules',
            'Generating UI designs',
          ],
          0,
          'The emulators provide local services for development and tests.',
        ),
        _question(
          'What does a Firebase project group?',
          [
            'Firebase apps and their configured services',
            'Only one user profile',
            'A single HTML page',
            'A Dart package',
          ],
          0,
          'A project is the container for configured Firebase apps and services.',
        ),
        _question(
          'When should product SDK calls happen?',
          [
            'After the Firebase app has been initialized',
            'Before the app starts',
            'Only after signing out',
            'Only from CSS',
          ],
          0,
          'Firebase product SDKs need an initialized app configuration.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Authentication',
      lesson: 'Authentication identifies the signed-in user. Use the authenticated user ID to connect private data to its owner.',
      example: 'final user = FirebaseAuth.instance.currentUser;\nfinal uid = user?.uid;',
      questions: [
        _question(
          'What does Firebase Authentication provide?',
          [
            'A signed-in identity',
            'Firestore query indexes',
            'A CSS theme',
            'A project deadline',
          ],
          0,
          'Authentication handles user identity and sign-in state.',
        ),
        _question(
          'What is uid used for?',
          [
            'Identifying a user account',
            'Storing an email password',
            'Sorting collections',
            'Creating a UI widget',
          ],
          0,
          'A UID is the unique identifier for a Firebase Authentication user.',
        ),
        _question(
          'Why should an app not store a user password in Firestore?',
          [
            'Authentication manages credentials; apps should not expose passwords',
            'Firestore cannot store strings',
            'Passwords cannot be typed',
            'It prevents queries',
          ],
          0,
          'Use Firebase Authentication for credentials rather than storing passwords in app data.',
        ),
        _question(
          'What does an auth-state stream help the UI observe?',
          [
            'Sign-in and sign-out changes',
            'CSS layout changes',
            'SQL query plans',
            'Image dimensions',
          ],
          0,
          'Auth-state listeners notify the app as the current user changes.',
        ),
        _question(
          'What should happen to user-owned data access after sign-out?',
          [
            'The app should no longer act as that signed-in user',
            'The app should reuse the old token forever',
            'All data becomes public',
            'The UID changes automatically',
          ],
          0,
          'After sign-out there is no current authenticated user for private access.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Firestore data and rules',
      lesson: 'Firestore stores documents in collections. Security rules decide which requests are allowed; they do not filter query results.',
      example:
          "match /users/{uid} {\n  allow read: if request.auth.uid == uid;\n}",
      questions: [
        _question(
          'What is a Firestore document?',
          [
            'A record stored in a collection',
            'A query index only',
            'A Flutter widget',
            'A security token',
          ],
          0,
          'Documents hold fields and belong to collections.',
        ),
        _question(
          'What do Firestore security rules decide?',
          [
            'Whether a request is allowed',
            'Which matching rows to hide from a query',
            'How a widget is laid out',
            'How a chart is sorted',
          ],
          0,
          'Rules authorize or deny requests rather than filtering query results.',
        ),
        _question(
          'How can a rule restrict a user document to its owner?',
          [
            'Compare request.auth.uid with the document uid',
            'Check the screen width',
            'Check a CSS class',
            'Use a public URL',
          ],
          0,
          'Comparing the authenticated UID with the document path UID enforces ownership.',
        ),
        _question(
          'What is a collection group query?',
          [
            'A query across collections with the same name',
            'A query that changes rules',
            'A group of Flutter widgets',
            'A local cache clear',
          ],
          0,
          'Collection group queries search across subcollections sharing a collection ID.',
        ),
        _question(
          'What happens when a Firestore query could return a forbidden document?',
          [
            'The query is denied rather than filtered by rules',
            'The forbidden row is silently removed',
            'The document becomes public',
            'The query changes its sort order',
          ],
          0,
          'Rules are not filters, so a query must be structured to satisfy its authorization constraints.',
        ),
      ],
    ),
  ],
  'Git': [
    StudyGuideTopic(
      title: 'Repository and commits',
      lesson: 'Git records snapshots of your work. Stage the changes you want, then commit them with a clear message.',
      example: 'git add src/app.dart\ngit commit -m "Add profile screen"',
      questions: [
        _question(
          'What does git status show?',
          [
            'Working tree and staging changes',
            'Remote passwords',
            'The app UI',
            'A merged database',
          ],
          0,
          'git status summarizes changes and the current branch.',
        ),
        _question(
          'What does git add do?',
          [
            'Stages changes for the next commit',
            'Uploads changes to a server',
            'Deletes a branch',
            'Creates a merge',
          ],
          0,
          'git add places selected changes in the staging area.',
        ),
        _question(
          'What does a commit record?',
          [
            'A snapshot of staged changes',
            'Every remote branch automatically',
            'A running application',
            'An untracked file only',
          ],
          0,
          'A commit records the staged snapshot and metadata.',
        ),
        _question(
          'Why write a clear commit message?',
          [
            'Explain the change represented by the commit',
            'Set the author password',
            'Rename the repository',
            'Run the app',
          ],
          0,
          'A descriptive message helps people understand the purpose of a commit.',
        ),
        _question(
          'What does git diff show by default?',
          [
            'Unstaged changes compared with the index',
            'All remote secrets',
            'A list of websites',
            'The current screen',
          ],
          0,
          'git diff displays changes that are not staged by default.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Branches',
      lesson: 'A branch is a movable name for a line of work. Create one to develop a change separately from another branch.',
      example: 'git switch -c add-search',
      questions: [
        _question(
          'What is a Git branch?',
          [
            'A movable reference to a commit',
            'A copy of every file in a new folder',
            'A remote server',
            'A commit message',
          ],
          0,
          'A branch name points to a commit and moves as commits are added.',
        ),
        _question(
          'What does git switch -c feature create?',
          [
            'Creates and switches to a branch',
            'Deletes feature',
            'Pushes all changes',
            'Stages every file',
          ],
          0,
          'The -c option creates a branch and switches to it.',
        ),
        _question(
          'Why use a feature branch?',
          [
            'Isolate work from another line of development',
            'Encrypt a commit',
            'Replace a remote',
            'Avoid all testing',
          ],
          0,
          'A separate branch keeps feature work isolated until it is integrated.',
        ),
        _question(
          'What is HEAD commonly pointing to?',
          [
            'The currently checked-out commit or branch',
            'The newest file alphabetically',
            'The remote URL',
            'A Git hook',
          ],
          0,
          'HEAD identifies the current checkout, commonly the current branch.',
        ),
        _question(
          'What is a remote-tracking branch?',
          [
            'A local reference to a branch last observed on a remote',
            'A branch on the current screen',
            'A local commit with no parent',
            'A deleted file',
          ],
          0,
          'Remote-tracking refs record the state of remote branches locally.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Pull requests and merging',
      lesson: 'A merge combines work from branches. Review changes and resolve conflicts when both branches changed the same area.',
      example: 'git switch main\ngit merge add-search',
      questions: [
        _question(
          'What does git merge combine?',
          [
            'Changes from another branch into the current branch',
            'Two remote URLs',
            'Files into one directory',
            'Commit messages into a tag',
          ],
          0,
          'A merge integrates the other branch’s history into the current branch.',
        ),
        _question(
          'What is a merge conflict?',
          [
            'Git cannot automatically combine overlapping changes',
            'A missing Git username',
            'A failed CSS selector',
            'A remote login prompt',
          ],
          0,
          'Conflicts occur when Git cannot safely decide how to combine changes.',
        ),
        _question(
          'What is a pull request commonly used for?',
          [
            'Propose and review changes before merging',
            'Replace local commits',
            'Install a compiler',
            'Change a file encoding',
          ],
          0,
          'A pull request provides a place to review proposed branch changes.',
        ),
        _question(
          'After editing a conflict, what should you do?',
          [
            'Check the result, stage the resolution, and complete the merge',
            'Delete the repository',
            'Ignore the conflict markers',
            'Create an unrelated branch',
          ],
          0,
          'Review the resolved files, stage them, and finish the merge operation.',
        ),
        _question(
          'What does git fetch do?',
          [
            'Downloads remote updates without merging them into the current branch',
            'Deletes local changes',
            'Creates a pull request',
            'Commits staged files',
          ],
          0,
          'fetch updates remote-tracking refs but does not merge into your current branch.',
        ),
      ],
    ),
  ],
  'Java': [
    StudyGuideTopic(
      title: 'Syntax and types',
      lesson: 'Java is statically typed, so variables have declared types. Statements in a block are enclosed in braces.',
      example: 'int count = 3;\nString name = "Ari";',
      questions: [
        _question(
          'Which type stores a whole number primitive?',
          ['int', 'String', 'ArrayList', 'Scanner'],
          0,
          'int is a Java primitive integer type.',
        ),
        _question(
          'How does a Java statement usually end?',
          [';', ':', ',', '.'],
          0,
          'Most Java statements end with a semicolon.',
        ),
        _question(
          'Which keyword declares a class?',
          ['class', 'type', 'struct', 'object'],
          0,
          'Java class declarations use the class keyword.',
        ),
        _question(
          'What does static mean for a field?',
          [
            'It belongs to the class rather than each instance',
            'It cannot be read',
            'It is always null',
            'It is a local variable',
          ],
          0,
          'A static field is associated with the class itself.',
        ),
        _question(
          'What does String represent?',
          [
            'A sequence of text characters',
            'A whole number',
            'A loop',
            'A package',
          ],
          0,
          'String is Java’s reference type for text.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Classes and objects',
      lesson: 'A class defines fields and methods. An object is an instance created from that class.',
      example: 'class Counter {\n  int value;\n  Counter(int value) { this.value = value; }\n}',
      questions: [
        _question(
          'What is an object?',
          [
            'An instance of a class',
            'A source file extension',
            'A primitive type only',
            'A package name',
          ],
          0,
          'An object is created as an instance of a class.',
        ),
        _question(
          'What is a constructor used for?',
          [
            'Initializing a new object',
            'Sorting a list',
            'Importing a package',
            'Catching an exception',
          ],
          0,
          'A constructor runs when an object is created and can initialize it.',
        ),
        _question(
          'What does private access commonly use in Java?',
          [
            'A private modifier',
            'A leading hashtag',
            'A CSS selector',
            'A final loop',
          ],
          0,
          'The private modifier restricts access to the declaring class.',
        ),
        _question(
          'What does this refer to in an instance method?',
          [
            'The current object',
            'The parent package',
            'The Java runtime',
            'A static import',
          ],
          0,
          'this refers to the current instance.',
        ),
        _question(
          'Why encapsulate fields?',
          [
            'Control access to an object’s internal state',
            'Make all fields global',
            'Avoid creating classes',
            'Disable constructors',
          ],
          0,
          'Encapsulation protects state and exposes intentional operations.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Collections and exceptions',
      lesson: 'Collections hold groups of values. Exceptions report problems; catch a specific exception when your code can handle it.',
      example: 'List<String> names = new ArrayList<>();\ntry { names.get(0); } catch (IndexOutOfBoundsException e) { }',
      questions: [
        _question(
          'Which interface represents an ordered collection that allows duplicates?',
          ['List', 'Set', 'Map', 'Thread'],
          0,
          'List is ordered and can contain duplicate elements.',
        ),
        _question(
          'What does a Map store?',
          [
            'Key-value mappings',
            'Only sorted numbers',
            'A single exception',
            'A class constructor',
          ],
          0,
          'A Map associates keys with values.',
        ),
        _question(
          'What does catch do?',
          [
            'Handles a matching thrown exception',
            'Declares a class',
            'Creates a new package',
            'Repeats a loop',
          ],
          0,
          'A catch block handles exceptions of its declared type.',
        ),
        _question(
          'What does finally usually do?',
          [
            'Runs cleanup code after try/catch processing',
            'Runs only if no exception exists',
            'Declares a method',
            'Sorts a collection',
          ],
          0,
          'finally is commonly used for cleanup that should run either way.',
        ),
        _question(
          'What does a generic type such as List<String> express?',
          [
            'The list is intended to hold String values',
            'The list is sorted',
            'The list is immutable',
            'The list has one item',
          ],
          0,
          'The type parameter describes the element type checked by the compiler.',
        ),
      ],
    ),
  ],
  'Figma': [
    StudyGuideTopic(
      title: 'Frames and components',
      lesson: 'Frames organize screen layouts. Components are reusable design elements that can have instances.',
      example: 'Component: Button\nInstance: Header button',
      questions: [
        _question(
          'What is a Figma frame commonly used for?',
          [
            'Organizing a screen or design area',
            'Running JavaScript',
            'Writing a database query',
            'Publishing a website',
          ],
          0,
          'Frames provide a canvas and layout container for design content.',
        ),
        _question(
          'What does a component provide?',
          [
            'A reusable design element',
            'A spreadsheet formula',
            'A network request',
            'A git branch',
          ],
          0,
          'Components allow a design element to be reused through instances.',
        ),
        _question(
          'What is an instance?',
          [
            'A reusable component placed in a design',
            'A new font family',
            'A prototype link only',
            'A file export format',
          ],
          0,
          'An instance is a placed copy connected to its main component.',
        ),
        _question(
          'What can a component variant represent?',
          [
            'A related state or option of a component',
            'A separate project password',
            'A new page URL',
            'A vector file type',
          ],
          0,
          'Variants group related component options such as sizes or states.',
        ),
        _question(
          'Why name layers clearly?',
          [
            'Make the design easier to understand and maintain',
            'Change the color profile',
            'Create a prototype automatically',
            'Compress the image',
          ],
          0,
          'Clear names help collaborators find and understand design elements.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Auto layout',
      lesson: 'Auto layout arranges items with spacing and padding. It helps a group adapt when its content changes.',
      example: 'Direction: Horizontal\nGap: 8 px\nPadding: 16 px',
      questions: [
        _question(
          'What does auto layout help manage?',
          [
            'Spacing and arrangement of child layers',
            'User passwords',
            'Database indexes',
            'Code compilation',
          ],
          0,
          'Auto layout controls how child layers are positioned and spaced.',
        ),
        _question(
          'What is padding in a button frame?',
          [
            'Space between its content and its edges',
            'Space between pages',
            'Text line count',
            'The corner radius',
          ],
          0,
          'Padding is the inset between the content and the frame boundary.',
        ),
        _question(
          'What can happen when text grows in an auto-layout frame?',
          [
            'The frame can resize based on its sizing settings',
            'The file is deleted',
            'The frame becomes a component automatically',
            'The text turns into a vector',
          ],
          0,
          'Auto layout sizing can adapt the frame to its content.',
        ),
        _question(
          'What does item spacing control?',
          [
            'Distance between children',
            'Distance from the canvas',
            'Font weight',
            'Export resolution',
          ],
          0,
          'Item spacing sets the gap between child layers.',
        ),
        _question(
          'Why use consistent spacing values?',
          [
            'Create a more predictable layout rhythm',
            'Force every layer to overlap',
            'Disable resizing',
            'Change prototype navigation',
          ],
          0,
          'Consistent spacing makes layouts easier to scan and maintain.',
        ),
      ],
    ),
    StudyGuideTopic(
      title: 'Prototyping',
      lesson: 'A prototype connects screens and actions so people can try a design flow before the product is built.',
      example: 'Trigger: On click\nAction: Navigate to Home',
      questions: [
        _question(
          'What is a prototype used for?',
          [
            'Trying interactions and screen flows',
            'Storing source code',
            'Building Firestore rules',
            'Compressing a font',
          ],
          0,
          'Prototypes demonstrate how a design flow may behave.',
        ),
        _question(
          'What does an interaction connection link?',
          [
            'A trigger and a destination or action',
            'Two font files',
            'A frame and a database',
            'A layer and an Excel formula',
          ],
          0,
          'Prototype connections define what happens after a user trigger.',
        ),
        _question(
          'What is an overlay useful for?',
          [
            'Showing a temporary panel above the current screen',
            'Replacing every component',
            'Changing the file type',
            'Sorting the layers',
          ],
          0,
          'Overlays can represent menus, dialogs, and other temporary UI.',
        ),
        _question(
          'Why test a prototype with users?',
          [
            'Learn whether the flow is understandable',
            'Guarantee the final code has no bugs',
            'Generate a component library',
            'Change the design file owner',
          ],
          0,
          'User feedback can reveal confusing steps before implementation.',
        ),
        _question(
          'What should a prototype transition communicate?',
          [
            'How the interface moves from one state to another',
            'The file password',
            'A design token ID',
            'The frame export format',
          ],
          0,
          'Transitions illustrate how one screen or state changes to another.',
        ),
      ],
    ),
  ],
};

List<StudyGuideQuestion> validateAndShuffleStudyQuestions(
  Object? value, {
  Random? random,
  Iterable<String> recentlyAsked = const <String>[],
}) {
  if (value is! List) {
    return <StudyGuideQuestion>[];
  }
  final rng = random ?? Random();
  final questions = <StudyGuideQuestion>[];
  final seenQuestions = recentlyAsked.map(_normalizeQuestion).toSet();
  for (final item in value) {
    if (item is! Map) {
      continue;
    }
    final question = item['question'];
    final rawOptions = item['options'];
    final answerIndex = item['answerIndex'];
    final explanation = item['explanation'];
    if (question is! String ||
        question.trim().isEmpty ||
        rawOptions is! List ||
        rawOptions.length != 4 ||
        answerIndex is! int ||
        answerIndex < 0 ||
        answerIndex >= 4 ||
        explanation is! String ||
        explanation.trim().isEmpty ||
        rawOptions.any(
          (option) => option is! String || option.trim().isEmpty,
        )) {
      continue;
    }
    final options = rawOptions
        .cast<String>()
        .map((option) => option.trim())
        .toList();
    if (options.map((option) => option.toLowerCase()).toSet().length != 4) {
      continue;
    }
    if (!seenQuestions.add(_normalizeQuestion(question))) {
      continue;
    }
    final correct = options[answerIndex];
    options.shuffle(rng);
    questions.add(
      StudyGuideQuestion(
        question: question.trim(),
        options: List<String>.unmodifiable(options),
        answerIndex: options.indexOf(correct),
        explanation: explanation.trim(),
      ),
    );
    if (questions.length == 5) {
      break;
    }
  }
  return questions;
}

List<StudyGuideQuestion> fallbackStudyQuestions(
  String skill, {
  required Iterable<String> recentlyAsked,
  Random? random,
}) {
  final bank =
      studyGuideTopicLessons[skill]
          ?.expand((topic) => topic.questions)
          .toList() ??
      <StudyGuideQuestion>[];
  final recent = recentlyAsked.map(_normalizeQuestion).toSet();
  var candidates = bank
      .where(
        (question) => !recent.contains(_normalizeQuestion(question.question)),
      )
      .toList();
  final rng = random ?? Random();
  if (candidates.length < 5) {
    candidates = List<StudyGuideQuestion>.from(bank);
  }
  candidates.shuffle(rng);
  return candidates
      .take(5)
      .map((question) => _shuffleStudyQuestion(question, rng))
      .toList();
}

String _normalizeQuestion(String question) =>
    question.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

StudyGuideQuestion _shuffleStudyQuestion(
  StudyGuideQuestion question,
  Random random,
) {
  final options = List<String>.from(question.options);
  final correct = question.correctAnswer;
  options.shuffle(random);
  return StudyGuideQuestion(
    question: question.question,
    options: List<String>.unmodifiable(options),
    answerIndex: options.indexOf(correct),
    explanation: question.explanation,
  );
}
