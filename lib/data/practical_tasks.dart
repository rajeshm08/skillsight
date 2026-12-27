enum PracticalTaskKind { htmlCss, sql, python }

class PracticalTestCase {
  const PracticalTestCase({
    required this.input,
    required this.expected,
  });

  final Map<String, dynamic> input;
  final dynamic expected;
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
  final List<String> expectedColumns;
  final List<List<dynamic>> expectedRows;
  final List<HtmlCssCheck> htmlChecks;
}

const practicalTaskSets = <String, List<PracticalSkillTask>>{
  'HTML & CSS': [
    PracticalSkillTask(
      id: 'profile-card',
      title: 'Build a semantic profile card',
      instructions:
          'Use semantic markup for the heading and style the card with Flexbox.',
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
      title: 'Style a role filter',
      instructions:
          'Keep the role label connected to its control and arrange the filter with CSS Grid.',
      kind: PracticalTaskKind.htmlCss,
      starterCode: '''
<section class="filters">
  <label for="role">Role</label>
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
      starterCode: '-- Write a SELECT query for the active employees.',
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
      title: 'Calculate customer totals',
      instructions:
          'Join customers to their orders and return each customer total in name order.',
      kind: PracticalTaskKind.sql,
      starterCode: '-- Join customers and orders, then group by customer.',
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
      instructions:
          'Write normalize_names(names) to trim whitespace and title-case each name.',
      kind: PracticalTaskKind.python,
      starterCode: '''
def normalize_names(names):
    # Return a new list of cleaned names.
    return []
''',
      entryPoint: 'normalize_names',
      pythonCases: [
        PracticalTestCase(
          input: {
            'names': ['  ada ', 'GRACE'],
          },
          expected: ['Ada', 'Grace'],
        ),
        PracticalTestCase(input: {'names': []}, expected: []),
        PracticalTestCase(
          input: {'names': ['lin']},
          expected: ['Lin'],
        ),
      ],
    ),
    PracticalSkillTask(
      id: 'status-counts',
      title: 'Count records by status',
      instructions:
          'Write count_by_status(records) and return a map containing each status count.',
      kind: PracticalTaskKind.python,
      starterCode: '''
def count_by_status(records):
    # Count the status value in every record.
    return {}
''',
      entryPoint: 'count_by_status',
      pythonCases: [
        PracticalTestCase(
          input: {
            'records': [
              {'status': 'open'},
              {'status': 'closed'},
              {'status': 'open'},
            ],
          },
          expected: {'open': 2, 'closed': 1},
        ),
        PracticalTestCase(input: {'records': []}, expected: {}),
        PracticalTestCase(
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
