# SkillSight AI

**Don’t just claim a skill. Show how you did it.**

SkillSight AI is a web app that helps students discover, prove and improve their skills, and helps recruiters find them through evidence instead of marks or resume claims.

**Live demo:** https://skillsight-eta.vercel.app/

Built for the college hackathon problem *“The Skill Nobody Sees – Discovering Hidden Student Potential”*.

## The problem

Students build real ability through projects, competitions and self-learning, but marks and resumes rarely show it. Students without experience find it hard to prove what they can do.

## What it does

```mermaid
flowchart LR
  A[Profile] --> B[Discover strength] --> C[Skill test] --> D[Proof Card] --> E[Jobs and projects] --> F[HR review]
  E -- missing skill --> G[Study guide] --> C
```

### For students
- **Skill tests:** JavaScript, HTML & CSS, Python, Flutter/Dart and SQL.
- **Explain-Back:** AI asks about your code. Answer in Tamil, English or Tanglish.
- **Proof Card:** score, code-attempt replay and plain-language insights.
- **Proctoring:** camera and tab monitoring. The test ends at the third warning.
- **Discover My Strength:** short puzzles that suggest where to start.
- **Project Viva:** explain code from your own GitHub repository (“Explained” at 70+).
- **Extra practice:** Reverse Viva (find the bug), hints and “What Changed?” follow-ups.
- **Growth:** Skill Map, Study Guide with practice, and a score timeline.
- **Resume Builder:** turn your profile, verified skills and projects into a downloadable PDF resume.
- **Share:** Proof Card and Skill Passport links with QR codes, which you can revoke.

### For HR
- Search students who turned on profile visibility.
- See why a student matches, with proof and replay.
- Batch Insights with CSV export.
- Post projects and company challenges, then review submissions.

## Scoring

| Test | Formula |
|---|---|
| JavaScript | 40% MCQ + 40% coding test cases + 20% explanation |
| HTML & CSS, Python, SQL, Flutter/Dart (with practical tasks) | 50% MCQ + 50% practical |

A score of 40 or more verifies a skill. 70 or more is **Strong**, 40–69 is **Improving**. If AI is unavailable, the JavaScript test can continue with 50% MCQ + 50% code, marked “not scored” for explanation.

## Tech stack

| Layer | Tools |
|---|---|
| Frontend | Flutter Web (Dart) |
| Backend | Firebase Authentication, Cloud Firestore, App Check |
| AI | Gemini through Firebase AI Logic (`gemini-3.5-flash-lite`) |
| In-browser engines | Web Workers, sql.js, Pyodide, MediaPipe |
| Resume | PDF generated in the app |
| Hosting | Vercel |

## Project structure

```text
lib/
  main.dart          app start, App Check, public links
  auth_gate.dart     role-based routing
  screens/           student, hr and shared screens
  services/          AI, code runner, data access
  widgets/  theme/  models/
assets/data/jobs.json   demo job listings
test/  integration_test/  tool/
firestore.rules         security rules
```

## Getting started

**You need:** Flutter SDK, Chrome, and a Firebase project with Email/Password Auth, Firestore, AI Logic and App Check.

```bash
git clone https://github.com/rajeshm08/skillsight.git
cd skillsight
flutter pub get
flutterfire configure   # only for your own Firebase project
```

For local debug runs, create a debug token in **Firebase → App Check → Manage debug tokens**, then:

```bash
flutter run -d chrome --web-port=5000 --dart-define=APPCHECK_TOKEN=<your-token>
```

Never commit a debug token.

For release builds, set your reCAPTCHA Enterprise site key in `lib/main.dart`, allow your domain on that key, then run `flutter build web`.

Publish the security rules:

```bash
firebase deploy --only firestore:rules --project <your-project-id>
```

**HR account:** register normally, then set `role` to `hr` on that user’s document in Firestore.

## Testing

```bash
flutter analyze
flutter test
npm install && npm run test:rules   # needs Node.js and Java
```

To run against local emulators, start the Auth (9099) and Firestore (8080) emulators and add `--dart-define=SKILLSIGHT_USE_FIREBASE_EMULATORS=true`.

## Known limitations

- This is a hackathon prototype.
- Job listings are **demo data**.
- Tests are scored in the browser, so a technical user could tamper with scores.
- Camera monitoring reduces cheating but cannot prevent it.
- “Explained” shows that a student can explain code, not that they own it.
- GitHub import uses the public API, which is rate limited.

## Future scope

Server-side grading, live job feeds, verified internships, project ownership checks and voice answers.



## AI tools used

| Tool | Purpose |
|---|---|
| Claude | Idea analysis, build prompts, documentation |
| GitHub Copilot | Code generation, fixes and tests |
| Gemini | In-app questions, scoring and study plans |