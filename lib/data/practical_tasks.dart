enum PracticalTaskKind { htmlCss, sql, python, javascript }

class PracticalTestCase {
  const PracticalTestCase({
    required this.input,
    required this.expected,
    this.label = '',
  });

  final Map<String, dynamic> input;
  final dynamic expected;
  final String label;
}

class HtmlCssCheck {
  const HtmlCssCheck({
    required this.label,
    required this.selector,
    this.textContains,
    this.styleProperty,
    this.expectedStyle,
  });

  final String label;
  final String selector;
  final String? textContains;
  final String? styleProperty;
  final String? expectedStyle;
}

class PracticalSkillTask {
  const PracticalSkillTask({
    required this.id,
    required this.title,
    required this.instructions,
    required this.kind,
    required this.starterCode,
    this.starterCss = '',
    this.setupSql = const [],
    this.entryPoint = '',
    this.pythonCases = const [],
    this.javascriptCases = const [],
    this.expectedColumns = const [],
    this.expectedRows = const [],
    this.htmlChecks = const [],
  });

  final String id;
  final String title;
  final String instructions;
  final PracticalTaskKind kind;
  final String starterCode;
  final String starterCss;
  final List<String> setupSql;
  final String entryPoint;
  final List<PracticalTestCase> pythonCases;
  final List<PracticalTestCase> javascriptCases;
  final List<String> expectedColumns;
  final List<List<dynamic>> expectedRows;
  final List<HtmlCssCheck> htmlChecks;
}

const practicalTaskSets = <String, List<PracticalSkillTask>>{
  'HTML & CSS': [
    PracticalSkillTask(
      id: 'profile-card',
      title: 'Fix the profile card layout',
      instructions: 'The card heading is not semantic, and the card items are not arranged with Flexbox. Fix both issues.',
      kind: PracticalTaskKind.htmlCss,
      starterCode: '''
<main>
  <article class="profile-card">
    <p>Student profile</p>
    <button type="button">View profile</button>
  </article>
</main>
''',
      starterCss: '''
.profile-card {
  padding: 16px;
  display: block;
}
''',
      htmlChecks: [
        HtmlCssCheck(
          label: 'A main heading labels the card',
          selector: 'main > h1',
          textContains: 'Student profile',
        ),
        HtmlCssCheck(
          label: 'The card uses Flexbox',
          selector: '.profile-card',
          styleProperty: 'display',
          expectedStyle: 'flex',
        ),
        HtmlCssCheck(
          label: 'The card has spacing between its items',
          selector: '.profile-card',
          styleProperty: 'gap',
          expectedStyle: '12px',
        ),
      ],
    ),
    PracticalSkillTask(
      id: 'role-filter',
      title: 'Fix the role filter',
      instructions: 'The role label points to the wrong control id, and the filter is missing its grid layout. Fix both issues.',
      kind: PracticalTaskKind.htmlCss,
      starterCode: '''
<section class="filters">
  <label for="role-filter">Role</label>
  <select id="role">
    <option>Developer</option>
  </select>
  <button class="apply" type="button">Apply filters</button>
</section>
''',
      starterCss: '''
.filters {
  gap: 8px;
}
''',
      htmlChecks: [
        HtmlCssCheck(
          label: 'The role label is associated with its control',
          selector: 'label[for="role"]',
          textContains: 'Role',
        ),
        HtmlCssCheck(
          label: 'The action button has a clear label',
          selector: 'button.apply',
          textContains: 'Apply filters',
        ),
        HtmlCssCheck(
          label: 'The filter uses CSS Grid',
          selector: '.filters',
          styleProperty: 'display',
          expectedStyle: 'grid',
        ),
      ],
    ),
  ],
  'SQL': [
    PracticalSkillTask(
      id: 'active-employees',
      title: 'Find active employees',
      instructions:
          'Return the names of active employees in alphabetical order.',
      kind: PracticalTaskKind.sql,
      starterCode: 'SELECT name FROM employees WHERE active = 0 ORDER BY name;',
      setupSql: [
        'CREATE TABLE employees (id INTEGER, name TEXT, department TEXT, active INTEGER);',
        "INSERT INTO employees VALUES (1, 'Ana', 'Engineering', 1);",
        "INSERT INTO employees VALUES (2, 'Ben', 'Support', 0);",
        "INSERT INTO employees VALUES (3, 'Cara', 'Engineering', 1);",
        "INSERT INTO employees VALUES (4, 'Dee', 'Design', 1);",
      ],
      expectedColumns: ['name'],
      expectedRows: [
        ['Ana'],
        ['Cara'],
        ['Dee'],
      ],
    ),
    PracticalSkillTask(
      id: 'customer-totals',
      title: 'Fix customer order totals',
      instructions: 'The query joins orders to the wrong customer key. Fix the join and return each customer total in name order.',
      kind: PracticalTaskKind.sql,
      starterCode: '''
SELECT c.name, SUM(o.amount) AS total_spent
FROM customers c
JOIN orders o ON o.id = c.id
GROUP BY c.id, c.name
ORDER BY c.name;
''',
      setupSql: [
        'CREATE TABLE customers (id INTEGER, name TEXT);',
        'CREATE TABLE orders (id INTEGER, customer_id INTEGER, amount INTEGER);',
        "INSERT INTO customers VALUES (1, 'Ana');",
        "INSERT INTO customers VALUES (2, 'Ben');",
        "INSERT INTO customers VALUES (3, 'Cy');",
        'INSERT INTO orders VALUES (1, 1, 30);',
        'INSERT INTO orders VALUES (2, 1, 20);',
        'INSERT INTO orders VALUES (3, 2, 15);',
      ],
      expectedColumns: ['name', 'total_spent'],
      expectedRows: [
        ['Ana', 50],
        ['Ben', 15],
      ],
    ),
  ],
  'Python': [
    PracticalSkillTask(
      id: 'normalize-names',
      title: 'Normalize a list of names',
      instructions: 'This function title-cases names but leaves surrounding whitespace. Fix the normalization bug.',
      kind: PracticalTaskKind.python,
      starterCode: '''
def normalize_names(names):
    return [name.title() for name in names]
''',
      entryPoint: 'normalize_names',
      pythonCases: [
        PracticalTestCase(
          label: 'Whitespace and uppercase names',
          input: {
            'names': ['  ada ', 'GRACE'],
          },
          expected: ['Ada', 'Grace'],
        ),
        PracticalTestCase(
          label: 'Empty names',
          input: {'names': []},
          expected: [],
        ),
        PracticalTestCase(
          label: 'Single lowercase name',
          input: {
            'names': ['lin'],
          },
          expected: ['Lin'],
        ),
      ],
    ),
    PracticalSkillTask(
      id: 'status-counts',
      title: 'Count records by status',
      instructions: 'The counter starts each new status at one too high. Fix the off-by-one error.',
      kind: PracticalTaskKind.python,
      starterCode: '''
def count_by_status(records):
    counts = {}
    for record in records:
        status = record["status"]
        counts[status] = counts.get(status, 1) + 1
    return counts
''',
      entryPoint: 'count_by_status',
      pythonCases: [
        PracticalTestCase(
          label: 'Mixed statuses',
          input: {
            'records': [
              {'status': 'open'},
              {'status': 'closed'},
              {'status': 'open'},
            ],
          },
          expected: {'open': 2, 'closed': 1},
        ),
        PracticalTestCase(
          label: 'Empty records',
          input: {'records': []},
          expected: {},
        ),
        PracticalTestCase(
          label: 'Single record',
          input: {
            'records': [
              {'status': 'new'},
            ],
          },
          expected: {'new': 1},
        ),
      ],
    ),
  ],
};

const javascriptBugFixTask = PracticalSkillTask(
  id: 'active-job-filter',
  title: 'Fix the active-job filter',
  instructions: 'The filter assigns true instead of checking the active flag, so inactive jobs are included. Fix the comparison.',
  kind: PracticalTaskKind.javascript,
  starterCode: '''
function solve(input) {
  return input.jobs.filter((job) => (job.active = true));
}
''',
  javascriptCases: [
    PracticalTestCase(
      label: 'Active and inactive jobs',
      input: {
        'jobs': [
          {'id': 1, 'active': true},
          {'id': 2, 'active': false},
        ],
      },
      expected: [
        {'id': 1, 'active': true},
      ],
    ),
    PracticalTestCase(
      label: 'Empty job list',
      input: {'jobs': []},
      expected: [],
    ),
    PracticalTestCase(
      label: 'All jobs inactive',
      input: {
        'jobs': [
          {'id': 3, 'active': false},
        ],
      },
      expected: [],
    ),
  ],
);
